import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../decor/patterns.dart';
import '../effects/particles.dart';
import '../glyph/glyph_repository.dart';
import '../glyph/kanji_glyph.dart';
import '../glyph/kanji_stroke_view.dart';
import '../judge/part_judge.dart';
import '../judge/puzzle_data.dart';
import '../judge/puzzle_repository.dart';
import '../mascot/mascot.dart';
import '../mascot/mascot_widgets.dart';
import '../progress/progress_provider.dart';
import '../sound/sound_effects.dart';
import 'found_parts.dart';
import 'stroke_selection.dart';

/// 発見演出の長さ。
const kDiscoveryDuration = Duration(milliseconds: 1400);

/// クリアの演出（字が金色に光って大きくなり、紙吹雪が舞う）を見せてから結果を出すまでの時間。
const kClearCelebration = Duration(milliseconds: 1600);

/// 問題画面（画の選択 → 部品判定 → 発見演出 → 発見リスト → 全部見つけたらクリア）。
class PuzzleScreen extends ConsumerWidget {
  const PuzzleScreen({super.key, required this.character});

  final String character;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glyph = ref.watch(glyphProvider(character));
    final catalog = ref.watch(puzzleCatalogProvider);

    Widget body;
    if (glyph.hasError || catalog.hasError) {
      body = Center(
        child: Text('データを読み込めませんでした\n${glyph.error ?? catalog.error}'),
      );
    } else if (!glyph.hasValue || !catalog.hasValue) {
      body = const Center(child: CircularProgressIndicator());
    } else {
      final puzzle = catalog.value!.puzzleFor(character);
      body = puzzle == null
          ? const Center(child: Text('この字の問題データはまだありません'))
          : _PuzzleBody(
              glyph: glyph.value!,
              puzzle: puzzle,
              judge: catalog.value!.judgeFor(puzzle),
              nextKanji: catalog.value!.nextStage(puzzle),
            );
    }
    return Scaffold(
      appBar: AppBar(title: const Text('もんだい')),
      body: body,
    );
  }
}

class _PuzzleBody extends ConsumerStatefulWidget {
  const _PuzzleBody({
    required this.glyph,
    required this.puzzle,
    required this.judge,
    required this.nextKanji,
  });

  final KanjiGlyph glyph;
  final PuzzleData puzzle;
  final PartJudge judge;

  /// 同じ学年の次のステージ（なければ null）。
  final String? nextKanji;

  @override
  ConsumerState<_PuzzleBody> createState() => _PuzzleBodyState();
}

class _PuzzleBodyState extends ConsumerState<_PuzzleBody>
    with SingleTickerProviderStateMixin {
  late final AnimationController _discovery = AnimationController(
    vsync: this,
    duration: kDiscoveryDuration,
  );
  PartFound? _lastFound;
  String? _message;
  Timer? _messageTimer;
  final _fx = ParticleController();

  /// クリアの演出中（字を金色にして大きくする）。
  bool _celebrating = false;

  String get _character => widget.puzzle.kanji;
  SoundEffects get _se => ref.read(soundEffectsProvider);

  void _toggleStroke(int id) {
    final selection = ref.read(strokeSelectionProvider(_character).notifier);
    final wasSelected = ref
        .read(strokeSelectionProvider(_character))
        .contains(id);
    selection.toggle(id);
    _se.play(wasSelected ? Se.deselect : Se.select);
  }

  /// 画の集まりの中心（0〜1 の相対位置）。光の粒を出す場所。
  Offset _centerOf(Iterable<int> strokeIds) {
    var sum = Offset.zero;
    var n = 0;
    for (final id in strokeIds) {
      for (final p in widget.glyph.strokeById(id).medianPoints) {
        sum += p;
        n++;
      }
    }
    return n == 0 ? const Offset(0.5, 0.5) : sum / (n * kGlyphSize);
  }

  @override
  void dispose() {
    _discovery.dispose();
    _messageTimer?.cancel();
    super.dispose();
  }

  void _showMessage(String message) {
    _messageTimer?.cancel();
    setState(() => _message = message);
    _messageTimer = Timer(const Duration(seconds: 2), () {
      if (mounted) setState(() => _message = null);
    });
  }

  /// 部品を全部見つけたらクリア（2026-11-27 決定）。記録して結果を表示する。
  Future<void> _onCleared() async {
    setState(() => _celebrating = true);
    _se.play(Se.clear);
    _se.clearBuzz();
    _fx.confetti();
    final before = ref.read(mascotProvider);
    final firstTime = await ref
        .read(progressProvider.notifier)
        .markCleared(_character);
    final after = ref.read(mascotProvider);
    // クリアで亀が成長したら、結果画面で見せる（仕様 22.3）
    final grew =
        before != null &&
        after != null &&
        after.gender != null &&
        after.stage > before.stage;
    await Future<void>.delayed(kClearCelebration);
    if (!mounted) return;
    if (firstTime) _se.play(Se.register);
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (context) => ResultDialog(
        character: _character,
        firstTime: firstTime,
        nextKanji: widget.nextKanji,
        grade: widget.puzzle.grade,
        grownGender: grew ? after.gender : null,
        grownStage: grew ? after.stage : null,
      ),
    );
    if (mounted) setState(() => _celebrating = false);
  }

  void _check() {
    final selection = ref.read(strokeSelectionProvider(_character).notifier);
    final found = ref.read(foundPartsProvider(_character));
    final result = widget.judge.judge(
      ref.read(strokeSelectionProvider(_character)),
      found: found.toSet(),
    );
    switch (result) {
      case PartFound():
        ref.read(foundPartsProvider(_character).notifier).add(result.part.name);
        selection.clear();
        setState(() {
          _lastFound = result;
          _message = null;
        });
        _se.play(Se.correct);
        _se.lightBuzz();
        _fx.sparkle(_centerOf(result.strokeIds));
        final cleared = found.length + 1 >= widget.judge.totalParts;
        _discovery.forward(from: 0).whenComplete(() {
          if (cleared && mounted) _onCleared();
        });
      case PartAlreadyFound():
        selection.clear();
        _se.play(Se.already);
        _showMessage('それは もう みつけたよ');
      case NoMatch():
        _se.play(Se.wrong);
        _showMessage('ちがうみたい。もういちど えらんでみよう');
    }
  }

  @override
  Widget build(BuildContext context) {
    final selected = ref.watch(strokeSelectionProvider(_character));
    final found = ref.watch(foundPartsProvider(_character));
    final total = widget.judge.totalParts;
    final ids = selected.toList()..sort();

    return AsanohaBackground(
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              Text(
                'みつけた かず: ${found.length} / $total',
                key: const ValueKey('progress-label'),
                style: const TextStyle(
                  fontFamily: Taisho.mincho,
                  fontWeight: FontWeight.w800,
                  fontSize: 18,
                  color: Taisho.ebicha,
                ),
              ),
              const SizedBox(height: 8),
              Expanded(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 520),
                    child: AnimatedBuilder(
                      animation: _discovery,
                      builder: (context, _) {
                        final active = _discovery.isAnimating;
                        return Stack(
                          alignment: Alignment.center,
                          children: [
                            _Board(
                              child: AnimatedScale(
                                scale: _celebrating ? 1.08 : 1,
                                duration: const Duration(milliseconds: 500),
                                curve: Curves.easeOutBack,
                                child: KanjiStrokeView(
                                  key: const ValueKey('puzzle-kanji'),
                                  glyph: widget.glyph,
                                  selectedStrokeIds: selected,
                                  highlightStrokeIds:
                                      active && _lastFound != null
                                      ? _lastFound!.strokeIds.toSet()
                                      : const {},
                                  onStrokeTap: _toggleStroke,
                                  showGrid: true,
                                  gold: _celebrating,
                                ),
                              ),
                            ),
                            Positioned.fill(
                              child: ParticleLayer(controller: _fx),
                            ),
                            if (active && _lastFound != null)
                              IgnorePointer(
                                child: _DiscoveryBadge(
                                  part: _lastFound!.part.name,
                                  progress: _discovery.value,
                                ),
                              ),
                          ],
                        );
                      },
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                height: 24,
                child: Text(
                  _message ??
                      (ids.isEmpty
                          ? '画をタップして えらんでね（${widget.glyph.strokeCount}画）'
                          : 'えらんだ画: ${ids.join(', ')}'),
                  key: const ValueKey('status-label'),
                ),
              ),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  OutlinedButton(
                    onPressed: ids.isEmpty
                        ? null
                        : ref
                              .read(
                                strokeSelectionProvider(_character).notifier,
                              )
                              .clear,
                    child: const Text('えらびなおす'),
                  ),
                  const SizedBox(width: 12),
                  FilledButton(
                    key: const ValueKey('check-button'),
                    onPressed: ids.isEmpty ? null : _check,
                    child: const Text('けってい'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              _FoundList(
                found: found,
                total: total,
                allSelected: selected.length == widget.glyph.strokeCount,
                onSelectAll: () {
                  ref
                      .read(strokeSelectionProvider(_character).notifier)
                      .toggleAll([for (final s in widget.glyph.strokes) s.id]);
                  _se.play(Se.select);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 字を載せる台紙（生成りの紙に海老茶の枠と金の内枠）。
class _Board extends StatelessWidget {
  const _Board({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(6),
    decoration: BoxDecoration(
      color: Taisho.paper,
      borderRadius: BorderRadius.circular(6),
      border: Border.all(color: Taisho.ebicha, width: 2),
      boxShadow: const [
        BoxShadow(
          blurRadius: 10,
          offset: Offset(0, 4),
          color: Color(0x22000000),
        ),
      ],
    ),
    child: DecoratedBox(
      decoration: BoxDecoration(
        border: Border.all(color: Taisho.kin, width: 1.2),
      ),
      child: child,
    ),
  );
}

/// 発見したときに、見つけた部品漢字をポップアップ表示する。
class _DiscoveryBadge extends ConsumerWidget {
  const _DiscoveryBadge({required this.part, required this.progress});

  final String part;

  /// 0〜1 のアニメーション進行度。
  final double progress;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glyph = ref.watch(glyphProvider(part)).value;
    final scale = Curves.elasticOut.transform((progress * 2).clamp(0.0, 1.0));
    final opacity = progress < 0.8 ? 1.0 : (1 - progress) / 0.2;
    return Opacity(
      opacity: opacity.clamp(0.0, 1.0),
      child: Transform.scale(
        scale: 0.3 + 0.7 * scale,
        child: Container(
          key: const ValueKey('discovery-badge'),
          width: 180,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: Taisho.kon,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: Taisho.kin, width: 3),
            boxShadow: const [
              BoxShadow(blurRadius: 18, color: Color(0x55000000)),
            ],
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'みつけた！',
                style: TextStyle(
                  fontFamily: Taisho.mincho,
                  fontSize: 24,
                  fontWeight: FontWeight.w800,
                  color: Taisho.kinLight,
                  letterSpacing: 2,
                ),
              ),
              const SizedBox(height: 8),
              SizedBox(
                width: 110,
                child: glyph == null
                    ? const SizedBox(height: 110)
                    : KanjiStrokeView(glyph: glyph, gold: true),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// 発見リスト（見つけた部品漢字と、残りの数の「？」）。
/// 発見リスト。真ん中に「全画を選択／全画を解除」ボタンを置く（2026-12-01 ユーザー指示）。
class _FoundList extends ConsumerWidget {
  const _FoundList({
    required this.found,
    required this.total,
    required this.allSelected,
    required this.onSelectAll,
  });

  final List<String> found;
  final int total;

  /// 全部の画が選ばれているか（ボタンの文字が「全画を解除」になる）。
  final bool allSelected;
  final VoidCallback onSelectAll;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return LayoutBuilder(
      builder: (context, constraints) =>
          _build(context, ref, constraints.maxWidth),
    );
  }

  /// ボタンの幅（目安）と、枠どうしの間隔。
  static const _buttonWidth = 92.0;
  static const _spacing = 8.0;

  Widget _build(BuildContext context, WidgetRef ref, double maxWidth) {
    final scheme = Theme.of(context).colorScheme;
    // 枠とボタンが1列に収まるよう、枠の大きさを画面幅に合わせて縮める（36〜52）。
    final slotSize = total == 0
        ? 52.0
        : ((maxWidth - _buttonWidth - _spacing * total) / total).clamp(
            36.0,
            52.0,
          );
    final slots = <Widget>[
      for (final part in found)
        _slot(
          scheme,
          slotSize,
          key: ValueKey('found-${part.runes.first}'),
          child: switch (ref.watch(glyphProvider(part))) {
            AsyncData(:final value) => KanjiStrokeView(glyph: value),
            _ => const SizedBox.shrink(),
          },
        ),
      for (var i = found.length; i < total; i++)
        _slot(
          scheme,
          slotSize,
          child: Center(
            child: Text(
              '？',
              style: TextStyle(fontSize: 22, color: scheme.outline),
            ),
          ),
        ),
    ];
    final button = SizedBox(
      height: slotSize,
      width: _buttonWidth,
      child: FilledButton(
        key: const ValueKey('select-all'),
        onPressed: onSelectAll,
        style: FilledButton.styleFrom(
          backgroundColor: Taisho.kon,
          foregroundColor: Taisho.kinLight,
          padding: EdgeInsets.zero,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
            side: const BorderSide(color: Taisho.kin, width: 2),
          ),
        ),
        child: FittedBox(child: Text(allSelected ? '全画を解除' : '全画を選択')),
      ),
    );
    return Wrap(
      spacing: _spacing,
      runSpacing: _spacing,
      alignment: WrapAlignment.center,
      children: [...slots]..insert(slots.length ~/ 2, button),
    );
  }

  Widget _slot(
    ColorScheme scheme,
    double size, {
    Key? key,
    required Widget child,
  }) => Container(
    key: key,
    width: size,
    height: size,
    padding: EdgeInsets.all(size * 0.12),
    decoration: BoxDecoration(
      color: Taisho.paper,
      border: Border.all(
        color: key == null ? scheme.outlineVariant : Taisho.kin,
        width: 2,
      ),
      borderRadius: BorderRadius.circular(10),
    ),
    child: child,
  );
}

/// クリア時の結果表示（仕様 24 / 25: ResultDialog）。
class ResultDialog extends ConsumerWidget {
  const ResultDialog({
    super.key,
    required this.character,
    required this.firstTime,
    required this.nextKanji,
    required this.grade,
    this.grownGender,
    this.grownStage,
  });

  final String character;
  final bool firstTime;
  final String? nextKanji;
  final int grade;

  /// このクリアで亀が成長したときの、オス・メスと新しい段階。
  final Gender? grownGender;
  final int? grownStage;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final glyph = ref.watch(glyphProvider(character)).value;
    final next = nextKanji;
    // AlertDialog は中身の幅を測ろうとして字形描画（LayoutBuilder）と相性が悪いため、
    // 大きさを固定した Dialog で作る。
    return Dialog(
      key: const ValueKey('result-dialog'),
      child: SizedBox(
        width: 300,
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'クリア！',
                style: const TextStyle(
                  fontFamily: Taisho.mincho,
                  fontWeight: FontWeight.w800,
                  fontSize: 30,
                  color: Taisho.ebicha,
                  letterSpacing: 4,
                ),
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: 120,
                height: 120,
                child: glyph == null
                    ? null
                    : KanjiStrokeView(glyph: glyph, gold: true),
              ),
              const SizedBox(height: 12),
              Text(firstTime ? 'ずかんに とうろく したよ！' : 'もういちど クリアしたよ！'),
              if (grownGender != null && grownStage != null) ...[
                const SizedBox(height: 16),
                MascotGrowthBanner(gender: grownGender!, stage: grownStage!),
              ],
              const SizedBox(height: 20),
              if (next != null) ...[
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    key: const ValueKey('next-stage'),
                    onPressed: () {
                      Navigator.of(context).pop();
                      context.go('/grades/$grade/${next.runes.first}');
                    },
                    child: const Text('つぎの もじ'),
                  ),
                ),
                const SizedBox(height: 8),
              ],
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  onPressed: () {
                    Navigator.of(context).pop();
                    context.go('/grades/$grade');
                  },
                  child: const Text('ステージに もどる'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
