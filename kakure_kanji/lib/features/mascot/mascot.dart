import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../judge/puzzle_repository.dart';
import '../progress/progress_provider.dart';

/// 亀のマスコット（仕様 22章）。
///
/// 1年生の春の「たまご」（1段階）から始まり、各学年の配当漢字を
/// 25%・50%・75%・100% クリアするごとに1段階成長する。全25段階。

/// 全段階の数（たまご1＋6学年×4回）。
const kMascotStageCount = 25;

/// 試し用：成長の基準を「その学年で今遊べる字数」にする（2027-01-02 ユーザー指示）。
/// 判定データが全部そろったら false にして、仕様どおり配当漢字の数（1年80字など）に戻す。
const kTrialUsePlayableCount = true;

/// 画像がある段階（オス・メスごと）。画像が増えたらここに足す。
/// ない段階は、それより前で一番近い画像を使う。オスの画像がなければメスの画像を使う。
const kMascotImages = <Gender, List<int>>{
  Gender.female: [1, 2, 3, 4, 5],
  Gender.male: [],
};

enum Gender {
  male('オス'),
  female('メス');

  const Gender(this.label);
  final String label;

  static Gender? parse(String? s) => switch (s) {
    'male' => Gender.male,
    'female' => Gender.female,
    _ => null,
  };
}

const _seasons = ['はる', 'なつ', 'あき', 'ふゆ'];

/// 段階の呼び名（例：「1ねんせい・はる」「そつぎょう」）。
String stageSeasonLabel(int stage) {
  if (stage >= kMascotStageCount) return 'そつぎょう';
  final i = stage - 1; // 0始まり
  return '${i ~/ 4 + 1}ねんせい・${_seasons[i % 4]}';
}

/// 段階の姿の名前（仕様 22.2 の表に合わせた目安）。
String stageFormLabel(int stage) => switch (stage) {
  1 => 'たまご',
  2 => 'たまごから かおを のぞかせた',
  <= 4 => 'うまれたての あかちゃん',
  <= 8 => 'あかちゃん',
  <= 12 => 'ちいさな こども',
  <= 16 => 'こども',
  <= 20 => 'すこし おおきい こども',
  <= 24 => 'おにいさん・おねえさん',
  _ => 'おとな',
};

/// クリア状況から段階を出す。
///
/// [cleared] 学年 → その学年でクリアした字の数
/// [totals] 学年 → 成長の基準にする字の数（0 の学年は数えない）
/// 学年は1年から順に進む（前の学年を100%にするまで次の学年では成長しない）。
int mascotStage({
  required Map<int, int> cleared,
  required Map<int, int> totals,
}) {
  var stage = 1;
  for (var grade = 1; grade <= 6; grade++) {
    final total = totals[grade] ?? 0;
    if (total <= 0) break;
    final done = (cleared[grade] ?? 0).clamp(0, total);
    final steps = (done * 4) ~/ total; // 25%ごとに1
    stage += steps;
    if (steps < 4) break;
  }
  return stage.clamp(1, kMascotStageCount);
}

/// 次の成長まであと何字クリアすればよいか。最後の段階なら null。
int? clearsToNextStage({
  required Map<int, int> cleared,
  required Map<int, int> totals,
}) {
  for (var grade = 1; grade <= 6; grade++) {
    final total = totals[grade] ?? 0;
    if (total <= 0) return null;
    final done = (cleared[grade] ?? 0).clamp(0, total);
    if (done >= total) continue;
    final steps = (done * 4) ~/ total;
    final need = ((steps + 1) * total + 3) ~/ 4; // 次の25%に届く字数（切り上げ）
    return need - done;
  }
  return null;
}

/// 段階の画像のアセット名。
String mascotImageAsset(Gender gender, int stage) {
  var g = gender;
  var list = kMascotImages[g]!;
  if (list.isEmpty) {
    g = Gender.female; // オスの画像ができるまではメスの画像で代用
    list = kMascotImages[g]!;
  }
  final usable = list.where((s) => s <= stage).toList();
  final n = usable.isEmpty ? list.first : usable.last;
  return 'assets/mascot/${g.name}_${n.toString().padLeft(2, '0')}.webp';
}

/// 亀の状態（オス・メスと段階）。
class MascotState {
  const MascotState({
    required this.gender,
    required this.stage,
    required this.clearsToNext,
  });

  /// まだ選んでいなければ null。
  final Gender? gender;
  final int stage;
  final int? clearsToNext;
}

/// 選んだオス・メス。
class GenderNotifier extends AsyncNotifier<Gender?> {
  @override
  Future<Gender?> build() async {
    final store = await ref.watch(progressStoreProvider.future);
    return Gender.parse(await store.loadGender());
  }

  Future<void> choose(Gender gender) async {
    final store = await ref.read(progressStoreProvider.future);
    await store.saveGender(gender.name);
    state = AsyncData(gender);
  }
}

final genderProvider = AsyncNotifierProvider<GenderNotifier, Gender?>(
  GenderNotifier.new,
);

/// 成長の基準にする字の数（学年 → 字数）。
Map<int, int> mascotTotals(PuzzleCatalog catalog) => {
  for (var g = 1; g <= 6; g++)
    g: kTrialUsePlayableCount
        ? catalog.stagesFor(g).length
        : (catalog.grade(g)?.kanji.length ?? 0),
};

/// 学年ごとのクリア数。
Map<int, int> clearedByGrade(PuzzleCatalog catalog, Set<String> cleared) => {
  for (var g = 1; g <= 6; g++)
    g:
        (kTrialUsePlayableCount
                ? catalog.stagesFor(g).map((p) => p.kanji)
                : (catalog.grade(g)?.kanji ?? const <String>[]))
            .where(cleared.contains)
            .length,
};

final mascotProvider = Provider<MascotState?>((ref) {
  final catalog = ref.watch(puzzleCatalogProvider).value;
  final progress = ref.watch(progressProvider).value;
  final gender = ref.watch(genderProvider);
  if (catalog == null || progress == null || gender.isLoading) return null;
  final cleared = clearedByGrade(catalog, progress.keys.toSet());
  final totals = mascotTotals(catalog);
  return MascotState(
    gender: gender.value,
    stage: mascotStage(cleared: cleared, totals: totals),
    clearsToNext: clearsToNextStage(cleared: cleared, totals: totals),
  );
});
