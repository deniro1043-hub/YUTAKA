import 'package:flutter_test/flutter_test.dart';
import 'package:kakure_kanji/features/mascot/mascot.dart';

void main() {
  const totals80 = {1: 80, 2: 160, 3: 200, 4: 202, 5: 193, 6: 191};

  test('最初はたまご（1段階）', () {
    expect(mascotStage(cleared: const {}, totals: totals80), 1);
  });

  test('1年生を25%・50%・75%・100%クリアするごとに1段階ずつ成長する', () {
    expect(mascotStage(cleared: const {1: 19}, totals: totals80), 1);
    expect(mascotStage(cleared: const {1: 20}, totals: totals80), 2);
    expect(mascotStage(cleared: const {1: 40}, totals: totals80), 3);
    expect(mascotStage(cleared: const {1: 60}, totals: totals80), 4);
    expect(mascotStage(cleared: const {1: 80}, totals: totals80), 5);
  });

  test('前の学年が100%になるまで、次の学年では成長しない', () {
    expect(mascotStage(cleared: const {1: 79, 2: 160}, totals: totals80), 4);
    expect(mascotStage(cleared: const {1: 80, 2: 40}, totals: totals80), 6);
  });

  test('全学年100%で25段階（おとな）', () {
    expect(mascotStage(cleared: totals80, totals: totals80), 25);
    expect(clearsToNextStage(cleared: totals80, totals: totals80), isNull);
  });

  test('試し用の基準（1年生15字）：4字で25%、8字で50%', () {
    const t = {1: 15};
    expect(mascotStage(cleared: const {1: 3}, totals: t), 1);
    expect(mascotStage(cleared: const {1: 4}, totals: t), 2);
    expect(mascotStage(cleared: const {1: 8}, totals: t), 3);
    expect(mascotStage(cleared: const {1: 15}, totals: t), 5);
    expect(clearsToNextStage(cleared: const {1: 0}, totals: t), 4);
    expect(clearsToNextStage(cleared: const {1: 5}, totals: t), 3);
  });

  test('画像：ない段階は前の画像、オスの画像がなければメスの画像', () {
    expect(mascotImageAsset(Gender.female, 3), 'assets/mascot/female_03.webp');
    expect(mascotImageAsset(Gender.female, 9), 'assets/mascot/female_05.webp');
    expect(mascotImageAsset(Gender.male, 2), 'assets/mascot/female_02.webp');
  });

  test('段階の呼び名', () {
    expect(stageSeasonLabel(1), '1ねんせい・はる');
    expect(stageSeasonLabel(6), '2ねんせい・なつ');
    expect(stageSeasonLabel(25), 'そつぎょう');
    expect(stageFormLabel(1), 'たまご');
    expect(stageFormLabel(25), 'おとな');
  });
}
