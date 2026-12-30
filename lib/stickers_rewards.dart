import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

class DaskayGlassBox extends StatelessWidget {
  final Widget child;
  final Color accent;
  final bool isLight;
  final int surfaceMaterial;
  final double radius;
  final double blurSigma;
  final double glassOpacity;
  final double borderWidth;
  final double rimStrength;
  final double glowStrength;
  final double shadowStrength;
  final Offset gyroOffset;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final bool glow;
  final bool useRealBlur;

  const DaskayGlassBox({
    super.key,
    required this.child,
    required this.accent,
    this.isLight = false,
    this.surfaceMaterial = 0,
    this.radius = 22,
    this.blurSigma = 18.0,
    this.glassOpacity = 0.085,
    this.borderWidth = 1.25,
    this.rimStrength = 1.0,
    this.glowStrength = 0.25,
    this.shadowStrength = 1.0,
    this.gyroOffset = Offset.zero,
    this.padding = const EdgeInsets.all(14),
    this.margin,
    this.glow = false,
    this.useRealBlur = true,
  });

  @override
  Widget build(BuildContext context) {
    final effectiveBlur = surfaceMaterial == 2 ? 4.0 : (surfaceMaterial == 3 ? 26.0 : blurSigma);
    final alpha = glassOpacity.clamp(0.03, 0.85);

    final baseFill = isLight
        ? Colors.white.withValues(alpha: (0.68 + alpha * 0.32).clamp(0.50, 0.92))
        : (surfaceMaterial == 1
            ? const Color(0xFF0A0D16).withValues(alpha: (0.78 + alpha * 0.3).clamp(0.58, 0.94))
            : const Color(0xFF101422).withValues(alpha: useRealBlur ? (0.30 + alpha * 0.75).clamp(0.20, 0.78) : (0.64 + alpha * 0.52).clamp(0.46, 0.90)));

    final effectiveGlow = glow ? max(glowStrength, 0.36) : glowStrength;

    Widget coreBox = CustomPaint(
      painter: _LiquidLens3LayerPainter(
        radius: radius,
        borderWidth: borderWidth,
        rimStrength: rimStrength,
        accent: accent,
        isLight: isLight,
        gyroOffset: gyroOffset,
      ),
      child: Container(
        padding: padding,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(radius),
          gradient: LinearGradient(
            begin: Alignment(-1.0 + gyroOffset.dx * 0.85, -1.0 + gyroOffset.dy * 0.85),
            end: Alignment(1.0 + gyroOffset.dx * 0.85, 1.0 + gyroOffset.dy * 0.85),
            colors: [
              Colors.white.withValues(alpha: isLight ? 0.60 : (0.16 + alpha * 0.35).clamp(0.08, 0.36)),
              baseFill,
              accent.withValues(alpha: isLight ? 0.08 : (0.10 + alpha * 0.25).clamp(0.04, 0.26)),
            ],
            stops: const [0.0, 0.48, 1.0],
          ),
        ),
        child: child,
      ),
    );

    if (useRealBlur && effectiveBlur > 0.5) {
      coreBox = BackdropFilter(
        filter: ui.ImageFilter.blur(sigmaX: effectiveBlur, sigmaY: effectiveBlur),
        child: coreBox,
      );
    }

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          if (shadowStrength > 0.02)
            BoxShadow(
              color: Colors.black.withValues(alpha: ((isLight ? 0.09 : 0.42) * shadowStrength).clamp(0.0, 0.78)),
              blurRadius: 18 * shadowStrength,
              offset: Offset(gyroOffset.dx * 4, 7 * shadowStrength + gyroOffset.dy * 4),
            ),
          if (effectiveGlow > 0.02)
            BoxShadow(
              color: accent.withValues(alpha: (effectiveGlow * 0.85).clamp(0.0, 0.60)),
              blurRadius: 18,
              spreadRadius: glow ? 1.0 : 0.1,
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: coreBox,
      ),
    );
  }
}

class _LiquidLens3LayerPainter extends CustomPainter {
  final double radius;
  final double borderWidth;
  final double rimStrength;
  final Color accent;
  final bool isLight;
  final Offset gyroOffset;

  _LiquidLens3LayerPainter({
    required this.radius,
    required this.borderWidth,
    required this.rimStrength,
    required this.accent,
    required this.isLight,
    required this.gyroOffset,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    canvas.save();
    canvas.clipRRect(rrect);

    // Слой 1: Внутренний мениск (объёмная толщина капли)
    final meniscusPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 6.5
      ..shader = LinearGradient(
        begin: Alignment(-1.0 + gyroOffset.dx * 0.6, -1.0 + gyroOffset.dy * 0.6),
        end: Alignment(1.0 + gyroOffset.dx * 0.6, 1.0 + gyroOffset.dy * 0.6),
        colors: [
          Colors.white.withValues(alpha: (isLight ? 0.48 : 0.20) * rimStrength.clamp(0.2, 1.6)),
          Colors.transparent,
          Colors.black.withValues(alpha: (isLight ? 0.08 : 0.36) * rimStrength.clamp(0.2, 1.6)),
        ],
        stops: const [0.0, 0.5, 1.0],
      ).createShader(rect);
    canvas.drawRRect(rrect.deflate(2.5), meniscusPaint);

    // Слой 2: Яркий скользящий блик от наклона телефона (Specular Flare)
    final flareCenter = Offset(
      size.width * (0.5 + gyroOffset.dx * 0.55),
      size.height * (0.28 + gyroOffset.dy * 0.45),
    );
    final flarePaint = Paint()
      ..shader = RadialGradient(
        center: Alignment(
          (flareCenter.dx / max(1.0, size.width)) * 2 - 1,
          (flareCenter.dy / max(1.0, size.height)) * 2 - 1,
        ),
        radius: 0.95,
        colors: [
          Colors.white.withValues(alpha: (isLight ? 0.68 : 0.28) * rimStrength.clamp(0.25, 1.6)),
          accent.withValues(alpha: 0.08 * rimStrength.clamp(0.2, 1.5)),
          Colors.transparent,
        ],
        stops: const [0.0, 0.45, 1.0],
      ).createShader(rect);
    canvas.drawRect(rect, flarePaint);
    canvas.restore();

    // Слой 3: Хроматическая фаска преломления по контуру
    if (borderWidth <= 0.02) return;
    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth
      ..shader = SweepGradient(
        center: Alignment(gyroOffset.dx * 0.85, gyroOffset.dy * 0.85),
        colors: [
          Colors.white.withValues(alpha: (0.86 * rimStrength).clamp(0.05, 0.98)),
          const Color(0xFF7CE8FF).withValues(alpha: (0.48 * rimStrength).clamp(0.03, 0.88)),
          accent.withValues(alpha: (0.60 * rimStrength).clamp(0.05, 0.92)),
          const Color(0xFFF4A6C1).withValues(alpha: (0.44 * rimStrength).clamp(0.03, 0.85)),
          Colors.white.withValues(alpha: (0.86 * rimStrength).clamp(0.05, 0.98)),
        ],
      ).createShader(rect);
    canvas.drawRRect(RRect.fromRectAndRadius(rect.deflate(borderWidth * 0.5), Radius.circular(radius)), rimPaint);
  }

  @override
  bool shouldRepaint(covariant _LiquidLens3LayerPainter old) =>
      old.radius != radius ||
      old.borderWidth != borderWidth ||
      old.rimStrength != rimStrength ||
      old.accent != accent ||
      old.gyroOffset != gyroOffset;
}
class DaskayGlassButton extends StatelessWidget {
  final Widget child;
  final VoidCallback onTap;
  final Color accent;
  final bool isLight;
  final double radius;
  final EdgeInsetsGeometry padding;
  final bool filled;

  const DaskayGlassButton({
    super.key,
    required this.child,
    required this.onTap,
    required this.accent,
    this.isLight = false,
    this.radius = 18,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
    this.filled = false,
  });

  @override
  Widget build(BuildContext context) {
    final bg = filled
        ? accent.withValues(alpha: isLight ? 0.24 : 0.28)
        : (isLight ? Colors.black.withValues(alpha: 0.05) : Colors.white.withValues(alpha: 0.08));
    final border = filled ? accent.withValues(alpha: 0.72) : accent.withValues(alpha: 0.30);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(radius),
        child: Ink(
          padding: padding,
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(radius),
            border: Border.all(color: border, width: 1.1),
          ),
          child: child,
        ),
      ),
    );
  }
}

class DaskayCinemaIntro extends StatefulWidget {
  final int styleIndex;
  final double speedMultiplier;
  final Color accent;
  final VoidCallback onFinished;

  const DaskayCinemaIntro({
    super.key,
    required this.styleIndex,
    required this.speedMultiplier,
    required this.accent,
    required this.onFinished,
  });

  @override
  State<DaskayCinemaIntro> createState() => _DaskayCinemaIntroState();
}

class _DaskayCinemaIntroState extends State<DaskayCinemaIntro> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    final baseMs = 2500;
    final durMs = (baseMs / widget.speedMultiplier.clamp(0.5, 2.0)).round();
    _ctrl = AnimationController(vsync: this, duration: Duration(milliseconds: durMs))
      ..addStatusListener((s) {
        if (s == AnimationStatus.completed) {
          widget.onFinished();
        }
      })
      ..forward();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: AnimatedBuilder(
        animation: _ctrl,
        builder: (context, _) {
          final t = _ctrl.value;
          final fadeOut = t > 0.80 ? (1.0 - (t - 0.80) / 0.20).clamp(0.0, 1.0) : 1.0;
          return IgnorePointer(
            child: Opacity(
              opacity: fadeOut,
              child: CustomPaint(
                size: Size.infinite,
                painter: _CinemaIntroPainter(
                  t: t,
                  styleIndex: widget.styleIndex,
                  accent: widget.accent,
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

class _CinemaIntroPainter extends CustomPainter {
  final double t;
  final int styleIndex;
  final Color accent;

  _CinemaIntroPainter({required this.t, required this.styleIndex, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final bgAlpha = t < 0.72 ? 0.96 : (0.96 * (1.0 - (t - 0.72) / 0.28)).clamp(0.0, 0.96);
    canvas.drawRect(Offset.zero & size, Paint()..color = const Color(0xFF04050C).withValues(alpha: bgAlpha));

    final c = Offset(size.width / 2, size.height / 2);

    if (styleIndex == 1) {
      // 02. Космическая сингулярность
      final warp = Curves.easeInOutExpo.transform((t / 0.75).clamp(0.0, 1.0));
      for (int i = 0; i < 48; i++) {
        final ang = (i / 48) * 2 * pi;
        final dist = (1.0 - warp) * size.height * 0.65 + 16;
        final len = 18 + warp * 120;
        final p1 = Offset(c.dx + cos(ang) * dist, c.dy + sin(ang) * dist);
        final p2 = Offset(c.dx + cos(ang) * (dist + len), c.dy + sin(ang) * (dist + len));
        canvas.drawLine(
          p1,
          p2,
          Paint()
            ..color = (i % 2 == 0 ? accent : const Color(0xFF7CE8FF)).withValues(alpha: 0.75)
            ..strokeWidth = 2.0
            ..strokeCap = StrokeCap.round,
        );
      }
    } else if (styleIndex == 2) {
      // 03. Зимний кристалл
      final bloom = Curves.easeOutQuart.transform((t / 0.75).clamp(0.0, 1.0));
      for (int b = 0; b < 6; b++) {
        final ang = b * pi / 3 + bloom * 0.25;
        final r = bloom * size.width * 0.42;
        final end = Offset(c.dx + cos(ang) * r, c.dy + sin(ang) * r);
        canvas.drawLine(c, end, Paint()..color = const Color(0xFFBAE6FD).withValues(alpha: 0.85)..strokeWidth = 2.4);
        final branchStart = Offset.lerp(c, end, 0.55)!;
        for (final side in [-1, 1]) {
          final bAng = ang + side * 0.65;
          final bEnd = Offset(branchStart.dx + cos(bAng) * r * 0.35, branchStart.dy + sin(bAng) * r * 0.35);
          canvas.drawLine(branchStart, bEnd, Paint()..color = Colors.white.withValues(alpha: 0.7)..strokeWidth = 1.6);
        }
      }
    } else if (styleIndex == 3) {
      // 04. Волна ртути
      for (int k = 0; k < 4; k++) {
        final localT = ((t - k * 0.12) / 0.75).clamp(0.0, 1.0);
        if (localT <= 0) continue;
        final rad = Curves.easeOutCubic.transform(localT) * size.height * 0.55;
        canvas.drawCircle(
          c,
          rad,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = (1.0 - localT) * 7.0 + 1.0
            ..color = (k % 2 == 0 ? accent : Colors.white).withValues(alpha: (1.0 - localT) * 0.85),
        );
      }
    } else {
      // 01. Гравитация жидкой капли
      final merge = Curves.easeInOutCubic.transform((t / 0.45).clamp(0.0, 1.0));
      final spread = (1.0 - merge) * size.width * 0.38;
      for (int i = 0; i < 4; i++) {
        final ang = i * pi / 2 + merge * pi * 1.5;
        final pos = Offset(c.dx + cos(ang) * spread, c.dy + sin(ang) * spread);
        canvas.drawCircle(
          pos,
          16 + merge * 10,
          Paint()
            ..shader = RadialGradient(
              colors: [Colors.white, accent, const Color(0xFF7CE8FF).withValues(alpha: 0.0)],
            ).createShader(Rect.fromCircle(center: pos, radius: 34)),
        );
      }
    }

    // Ударная волна и центральная призма во второй фазе
    if (t > 0.36) {
      final waveT = ((t - 0.36) / 0.55).clamp(0.0, 1.0);
      final shockR = Curves.easeOutQuart.transform(waveT) * size.height * 0.65;
      canvas.drawCircle(
        c,
        shockR,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = (1.0 - waveT) * 5.5
          ..color = accent.withValues(alpha: (1.0 - waveT) * 0.9),
      );

      final prismScale = Curves.elasticOut.transform(waveT.clamp(0.0, 1.0));
      final r1 = 44.0 * prismScale;
      final r2 = 16.0 * prismScale;
      final path = Path();
      for (int i = 0; i < 8; i++) {
        final rad = i.isEven ? r1 : r2;
        final a = i * pi / 4 - pi / 2 + t * 1.2;
        final pt = Offset(c.dx + cos(a) * rad, c.dy + sin(a) * rad);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            colors: [Colors.white, accent, const Color(0xFF7CE8FF)],
          ).createShader(Rect.fromCircle(center: c, radius: 50)),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _CinemaIntroPainter old) => old.t != t || old.styleIndex != styleIndex;
}

class DaskayModeTransitionOverlay extends StatelessWidget {
  final double progress;
  final bool toFullMode;
  final Color accent;

  const DaskayModeTransitionOverlay({
    super.key,
    required this.progress,
    required this.toFullMode,
    required this.accent,
  });

  @override
  Widget build(BuildContext context) {
    if (progress <= 0.001 || progress >= 0.999) return const SizedBox.shrink();
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(
          size: Size.infinite,
          painter: _ModeTransitionPainter(progress: progress, toFull: toFullMode, accent: accent),
        ),
      ),
    );
  }
}

class _ModeTransitionPainter extends CustomPainter {
  final double progress;
  final bool toFull;
  final Color accent;

  _ModeTransitionPainter({required this.progress, required this.toFull, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    final origin = Offset(size.width * 0.5, 58);
    final maxR = sqrt(size.width * size.width + size.height * size.height);
    final p = Curves.easeInOutCubic.transform(progress);
    final fade = sin(progress * pi).clamp(0.0, 1.0);

    final radius = toFull ? p * maxR : (1.0 - p) * maxR;
    canvas.drawCircle(
      origin,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 14 * fade + 2
        ..shader = SweepGradient(
          colors: [Colors.white, accent, const Color(0xFF00F5D4), const Color(0xFFF4A6C1), Colors.white],
        ).createShader(Rect.fromCircle(center: origin, radius: max(20.0, radius))),
    );

    final rnd = Random(42);
    for (int i = 0; i < 28; i++) {
      final ang = rnd.nextDouble() * 2 * pi;
      final dist = radius * (0.65 + rnd.nextDouble() * 0.45);
      final pt = Offset(origin.dx + cos(ang) * dist, origin.dy + sin(ang) * dist);
      final shardSize = (6 + rnd.nextDouble() * 10) * fade;
      canvas.drawRect(
        Rect.fromCenter(center: pt, width: shardSize, height: shardSize),
        Paint()..color = (i.isEven ? Colors.white : accent).withValues(alpha: 0.75 * fade),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _ModeTransitionPainter old) => old.progress != progress || old.toFull != toFull;
}

