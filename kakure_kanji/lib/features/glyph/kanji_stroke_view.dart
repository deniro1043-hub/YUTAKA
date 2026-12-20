import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'kanji_glyph.dart';
import 'stroke_hit_tester.dart';

/// 漢字を AnimCJK の画データから1画ずつ描画するウィジェット。
///
/// 仕様書 6.3: ゲーム内の漢字は Text ではなく必ずこのウィジェットで描く。
/// 仕様書 6.4: 未選択の画を先に、選択中の画を最後（最前面）に描く。
/// 発見演出で光らせる画（[highlightStrokeIds]）は、さらにその上に描く。
class KanjiStrokeView extends StatelessWidget {
  const KanjiStrokeView({
    super.key,
    required this.glyph,
    this.selectedStrokeIds = const {},
    this.highlightStrokeIds = const {},
    this.highlightColor = kHighlightGold,
    this.onStrokeTap,
    this.strokeColor = kStrokeSumi,
    this.selectedColor = kSelectedShu,
    this.showGrid = false,
    this.gridColor = const Color(0x2E7A2E2A),
    this.gold = false,
  });

  final KanjiGlyph glyph;
  final Set<int> selectedStrokeIds;

  /// 発見演出などで一時的に光らせる画。
  final Set<int> highlightStrokeIds;
  final Color highlightColor;

  /// null のときはタップに反応しない（一覧表示などに使う）。
  final ValueChanged<int>? onStrokeTap;
  final Color strokeColor;
  final Color selectedColor;
  final bool showGrid;
  final Color gridColor;

  /// true のとき字全体を金色のグラデーションで描く（クリアの演出）。
  final bool gold;

  @override
  Widget build(BuildContext context) {
    return AspectRatio(
      aspectRatio: 1,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = constraints.biggest;
          final paint = CustomPaint(
            size: size,
            painter: KanjiStrokePainter(
              glyph: glyph,
              selectedStrokeIds: selectedStrokeIds,
              highlightStrokeIds: highlightStrokeIds,
              highlightColor: highlightColor,
              strokeColor: strokeColor,
              selectedColor: selectedColor,
              showGrid: showGrid,
              gridColor: gridColor,
              gold: gold,
            ),
          );
          final onTap = onStrokeTap;
          if (onTap == null) return paint;
          return GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTapUp: (details) {
              final point = toGlyphSpace(details.localPosition, size);
              final id = hitTestStroke(glyph, point);
              if (id != null) onTap(id);
            },
            child: paint,
          );
        },
      ),
    );
  }
}

/// 字の色（墨）・選んだ画（朱）・正解の画（金）。大正ロマンの配色に合わせる。
const kStrokeSumi = Color(0xFF2A2320);
const kSelectedShu = Color(0xFFD1502F);
const kHighlightGold = Color(0xFFC9A24A);

/// ウィジェット座標を字形座標（0〜1024）に変換する。
Offset toGlyphSpace(Offset local, Size size) {
  final scale = math.min(size.width, size.height) / kGlyphSize;
  final origin = Offset(
    (size.width - kGlyphSize * scale) / 2,
    (size.height - kGlyphSize * scale) / 2,
  );
  return (local - origin) / scale;
}

class KanjiStrokePainter extends CustomPainter {
  KanjiStrokePainter({
    required this.glyph,
    required this.selectedStrokeIds,
    this.highlightStrokeIds = const {},
    this.highlightColor = kHighlightGold,
    required this.strokeColor,
    required this.selectedColor,
    required this.showGrid,
    required this.gridColor,
    this.gold = false,
  });

  final KanjiGlyph glyph;
  final Set<int> selectedStrokeIds;
  final Set<int> highlightStrokeIds;
  final Color highlightColor;
  final Color strokeColor;
  final Color selectedColor;
  final bool showGrid;
  final Color gridColor;
  final bool gold;

  int _layer(int id) => highlightStrokeIds.contains(id)
      ? 2
      : selectedStrokeIds.contains(id)
      ? 1
      : 0;

  /// その画を塗る色。選択を解除した画は、選択前と同じ [strokeColor] に戻る
  /// （グレーなどの「解除済み」色は使わない）。
  Color colorFor(int id) => switch (_layer(id)) {
    2 => highlightColor,
    1 => selectedColor,
    _ => strokeColor,
  };

  /// 描画順（未選択 → 選択 → 発見演出）。テストで仕様 6.4 を確認するため公開している。
  List<int> get paintOrder => [
    for (final layer in const [0, 1, 2])
      for (final s in glyph.strokes)
        if (_layer(s.id) == layer) s.id,
  ];

  @override
  void paint(Canvas canvas, Size size) {
    final scale = math.min(size.width, size.height) / kGlyphSize;
    canvas.save();
    canvas.translate(
      (size.width - kGlyphSize * scale) / 2,
      (size.height - kGlyphSize * scale) / 2,
    );
    canvas.scale(scale);

    if (showGrid) _paintGrid(canvas, scale);

    if (gold) {
      // クリアの演出：字全体を金色に（光の輪をうしろに敷く）
      final all = Path();
      for (final s in glyph.strokes) {
        all.addPath(s.outline, Offset.zero);
      }
      canvas.drawPath(
        all,
        Paint()
          ..color = const Color(0x99FFE08A)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 28),
      );
      canvas.drawPath(
        all,
        Paint()
          ..shader = const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFFFFF1B0), Color(0xFFD8AD3F), Color(0xFF8A6416)],
            stops: [0, 0.45, 1],
          ).createShader(const Rect.fromLTWH(0, 0, kGlyphSize, kGlyphSize)),
      );
      canvas.restore();
      return;
    }

    final paint = Paint();
    for (final id in paintOrder) {
      final outline = glyph.strokeById(id).outline;
      if (_layer(id) == 2) {
        // 正解の画は光の輪をうしろに敷いて光らせる
        canvas.drawPath(
          outline,
          Paint()
            ..color = const Color(0xAAFFE08A)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 22),
        );
      }
      paint.color = colorFor(id);
      canvas.drawPath(outline, paint);
    }
    canvas.restore();
  }

  void _paintGrid(Canvas canvas, double scale) {
    final paint = Paint()
      ..color = gridColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.5 / scale;
    const s = kGlyphSize;
    canvas.drawRect(const Rect.fromLTWH(0, 0, s, s), paint);
    canvas.drawLine(const Offset(s / 2, 0), const Offset(s / 2, s), paint);
    canvas.drawLine(const Offset(0, s / 2), const Offset(s, s / 2), paint);
  }

  @override
  bool shouldRepaint(KanjiStrokePainter old) =>
      old.glyph != glyph ||
      !_setEquals(old.selectedStrokeIds, selectedStrokeIds) ||
      !_setEquals(old.highlightStrokeIds, highlightStrokeIds) ||
      old.highlightColor != highlightColor ||
      old.strokeColor != strokeColor ||
      old.selectedColor != selectedColor ||
      old.showGrid != showGrid ||
      old.gridColor != gridColor ||
      old.gold != gold;
}

bool _setEquals(Set<int> a, Set<int> b) =>
    a.length == b.length && a.containsAll(b);
