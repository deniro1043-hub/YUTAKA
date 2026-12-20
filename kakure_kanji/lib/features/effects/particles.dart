import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';

/// 光の粒・紙吹雪を描く重ね合わせ用のウィジェット。
///
/// [ParticleController] の [ParticleController.sparkle] / [ParticleController.confetti]
/// を呼ぶと、その場で粒が舞う。タップは下のウィジェットに通す。
class ParticleLayer extends StatefulWidget {
  const ParticleLayer({super.key, required this.controller});

  final ParticleController controller;

  @override
  State<ParticleLayer> createState() => _ParticleLayerState();
}

class ParticleController {
  _ParticleLayerState? _state;

  /// [center]（0〜1 の相対位置）から金色の光の粒を放つ。
  void sparkle(Offset center) => _state?._sparkle(center);

  /// 上から紙吹雪と花びらを降らせる。
  void confetti() => _state?._confetti();

  /// 舞っている粒の数（テスト用）。
  int get activeCount => _state?._parts.length ?? 0;
}

class _Particle {
  _Particle({
    required this.pos,
    required this.vel,
    required this.color,
    required this.size,
    required this.life,
    required this.kind,
    this.rot = 0,
    this.spin = 0,
  }) : maxLife = life;

  Offset pos; // 0〜1 の相対位置
  Offset vel; // 1フレームあたりの移動量（相対）
  final Color color;
  final double size; // 論理ピクセル
  double life;
  final double maxLife;
  final _Kind kind;
  double rot;
  final double spin;
}

enum _Kind { star, paper, petal }

class _ParticleLayerState extends State<ParticleLayer>
    with SingleTickerProviderStateMixin {
  final _parts = <_Particle>[];
  final _rnd = math.Random();
  late final AnimationController _ticker = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 1),
  )..addListener(_step);

  @override
  void initState() {
    super.initState();
    widget.controller._state = this;
  }

  @override
  void didUpdateWidget(ParticleLayer oldWidget) {
    super.didUpdateWidget(oldWidget);
    oldWidget.controller._state = null;
    widget.controller._state = this;
  }

  @override
  void dispose() {
    widget.controller._state = null;
    _ticker.dispose();
    super.dispose();
  }

  bool get _reduceMotion =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  void _sparkle(Offset c) {
    if (_reduceMotion) return;
    const colors = [
      Color(0xFFFFF3B0),
      Taisho.kinLight,
      Colors.white,
      Taisho.kin,
    ];
    for (var i = 0; i < 40; i++) {
      final a = _rnd.nextDouble() * math.pi * 2;
      final s = 0.004 + _rnd.nextDouble() * 0.012;
      _parts.add(
        _Particle(
          pos: c,
          vel: Offset(math.cos(a) * s, math.sin(a) * s),
          color: colors[i % colors.length],
          size: 2 + _rnd.nextDouble() * 3,
          life: 40 + _rnd.nextDouble() * 25,
          kind: _Kind.star,
        ),
      );
    }
    _start();
  }

  void _confetti() {
    if (_reduceMotion) return;
    const colors = [
      Taisho.sakura,
      Taisho.kin,
      Taisho.ebicha,
      Taisho.kon,
      Taisho.paper,
      Taisho.shu,
    ];
    for (var i = 0; i < 130; i++) {
      _parts.add(
        _Particle(
          pos: Offset(_rnd.nextDouble(), -_rnd.nextDouble() * 0.6),
          vel: Offset(
            (_rnd.nextDouble() - 0.5) * 0.004,
            0.004 + _rnd.nextDouble() * 0.006,
          ),
          color: colors[i % colors.length],
          size: 5 + _rnd.nextDouble() * 5,
          life: 220,
          kind: i % 3 == 0 ? _Kind.petal : _Kind.paper,
          rot: _rnd.nextDouble() * 6,
          spin: (_rnd.nextDouble() - 0.5) * 0.3,
        ),
      );
    }
    _start();
  }

  void _start() {
    if (!_ticker.isAnimating) _ticker.repeat();
    setState(() {});
  }

  void _step() {
    for (final p in _parts) {
      p.life -= 1;
      if (p.kind == _Kind.star) {
        p.vel = p.vel * 0.95;
      } else {
        p.rot += p.spin;
        p.vel = Offset(p.vel.dx + math.sin(p.pos.dy * 12) * 0.0002, p.vel.dy);
      }
      p.pos += p.vel;
    }
    _parts.removeWhere((p) => p.life <= 0 || p.pos.dy > 1.2);
    if (_parts.isEmpty) _ticker.stop();
    setState(() {});
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: CustomPaint(
      size: Size.infinite,
      painter: _ParticlePainter(List.of(_parts)),
    ),
  );
}

class _ParticlePainter extends CustomPainter {
  _ParticlePainter(this.parts);

  final List<_Particle> parts;

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in parts) {
      final alpha = (p.life / 40).clamp(0.0, 1.0);
      final paint = Paint()..color = p.color.withValues(alpha: alpha);
      final at = Offset(p.pos.dx * size.width, p.pos.dy * size.height);
      switch (p.kind) {
        case _Kind.star:
          canvas.drawCircle(at, p.size, paint);
          canvas.drawCircle(
            at,
            p.size * 2.2,
            Paint()..color = p.color.withValues(alpha: alpha * 0.25),
          );
        case _Kind.paper:
          canvas
            ..save()
            ..translate(at.dx, at.dy)
            ..rotate(p.rot)
            ..drawRect(
              Rect.fromCenter(
                center: Offset.zero,
                width: p.size,
                height: p.size * 0.66,
              ),
              paint,
            )
            ..restore();
        case _Kind.petal:
          canvas
            ..save()
            ..translate(at.dx, at.dy)
            ..rotate(p.rot)
            ..drawOval(
              Rect.fromCenter(
                center: Offset.zero,
                width: p.size * 1.6,
                height: p.size * 0.9,
              ),
              paint,
            )
            ..restore();
      }
    }
  }

  @override
  bool shouldRepaint(_ParticlePainter oldDelegate) => true;
}
