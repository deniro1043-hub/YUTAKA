import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// 矢絣（やがすり）の帯。見出しの下や区切りに使う。
class YagasuriBand extends StatelessWidget {
  const YagasuriBand({super.key, this.height = 18});

  final double height;

  @override
  Widget build(BuildContext context) => SizedBox(
    height: height,
    width: double.infinity,
    child: const CustomPaint(painter: YagasuriPainter()),
  );
}

class YagasuriPainter extends CustomPainter {
  const YagasuriPainter();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Taisho.kinari);
    final w = size.height * 0.75; // 1本の矢羽の幅
    final h = size.height;
    final colors = [Taisho.ebicha, Taisho.kin];
    var i = 0;
    for (double x = 0; x < size.width; x += w, i++) {
      final paint = Paint()..color = colors[i % 2];
      // 矢羽（V字を縦に重ねた形）
      final path = Path()
        ..moveTo(x, 0)
        ..lineTo(x + w / 2, h * 0.35)
        ..lineTo(x + w, 0)
        ..lineTo(x + w, h * 0.65)
        ..lineTo(x + w / 2, h)
        ..lineTo(x, h * 0.65)
        ..close();
      canvas.drawPath(path, paint);
    }
  }

  @override
  bool shouldRepaint(YagasuriPainter oldDelegate) => false;
}

/// 麻の葉の地模様。画面の背景に薄く敷く。
class AsanohaBackground extends StatelessWidget {
  const AsanohaBackground({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(painter: const AsanohaPainter(), child: child);
}

class AsanohaPainter extends CustomPainter {
  const AsanohaPainter({this.color = const Color(0x147A2E2A)});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = Taisho.kinari);
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.1;
    const r = 28.0; // 六角形の半径
    final dx = r * math.sqrt(3);
    const dy = r * 1.5;
    var row = 0;
    for (double y = -r; y < size.height + r; y += dy, row++) {
      final offset = row.isOdd ? dx / 2 : 0.0;
      for (double x = -dx + offset; x < size.width + dx; x += dx) {
        _hexStar(canvas, Offset(x, y), r, paint);
      }
    }
  }

  /// 六角形の中心から各頂点・各辺の中点へ線を引いた「麻の葉」1つ分。
  void _hexStar(Canvas canvas, Offset c, double r, Paint paint) {
    final verts = [
      for (var k = 0; k < 6; k++)
        c + Offset.fromDirection(math.pi / 6 + k * math.pi / 3, r),
    ];
    final path = Path()..addPolygon(verts, true);
    for (var k = 0; k < 6; k++) {
      final a = verts[k];
      final b = verts[(k + 1) % 6];
      final mid = Offset.lerp(a, b, 0.5)!;
      final inner = Offset.lerp(c, mid, 0.5)!;
      path
        ..moveTo(c.dx, c.dy)
        ..lineTo(a.dx, a.dy)
        ..moveTo(a.dx, a.dy)
        ..lineTo(inner.dx, inner.dy)
        ..lineTo(b.dx, b.dy);
    }
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(AsanohaPainter oldDelegate) => oldDelegate.color != color;
}
