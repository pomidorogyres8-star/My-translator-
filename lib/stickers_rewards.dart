import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class DaskayGlassBox extends StatelessWidget {
  final Widget child;
  final Color accent;
  final bool isLight;
  final int surfaceMaterial; // 0: Liquid Glass 3D, 1: Cyber Neon, 2: Carbon Matte, 3: Chrome Gloss, 4: Soft 3D, 5: Minimal Wire
  final double radius;
  final double borderWidth;
  final double glassOpacity;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final bool glow;

  const DaskayGlassBox({
    super.key,
    required this.child,
    required this.accent,
    required this.isLight,
    this.surfaceMaterial = 0,
    this.radius = 22.0,
    this.borderWidth = 1.15,
    this.glassOpacity = 0.08,
    this.padding = const EdgeInsets.all(14),
    this.margin,
    this.glow = false,
  });

  @override
  Widget build(BuildContext context) {
    final baseDark = isLight ? const Color(0xFFFFFFFF) : const Color(0xFF0E0E1A);
    final fillOpacity = surfaceMaterial == 5
        ? 0.03
        : (surfaceMaterial == 2 ? 0.88 : (isLight ? 0.86 : 0.72));

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: isLight ? 0.08 : 0.48),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
          if (glow || surfaceMaterial == 1)
            BoxShadow(
              color: accent.withValues(alpha: surfaceMaterial == 1 ? 0.34 : 0.22),
              blurRadius: surfaceMaterial == 1 ? 22 : 14,
              spreadRadius: surfaceMaterial == 1 ? 1 : 0,
            ),
        ],
      ),
      child: CustomPaint(
        painter: _LiquidGlass3DPainter(
          radius: radius,
          accent: accent,
          isLight: isLight,
          material: surfaceMaterial,
          borderWidth: borderWidth,
          baseColor: baseDark.withValues(alpha: fillOpacity),
        ),
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}

class _LiquidGlass3DPainter extends CustomPainter {
  final double radius;
  final Color accent;
  final bool isLight;
  final int material;
  final double borderWidth;
  final Color baseColor;

  _LiquidGlass3DPainter({
    required this.radius,
    required this.accent,
    required this.isLight,
    required this.material,
    required this.borderWidth,
    required this.baseColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect, Radius.circular(radius));

    canvas.drawRRect(rrect, Paint()..color = baseColor);

    if (material == 0 || material == 3 || material == 4) {
      final lensGrad = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: [
          (isLight ? Colors.white : Colors.white).withValues(alpha: material == 3 ? 0.26 : 0.16),
          accent.withValues(alpha: 0.06),
          Colors.transparent,
        ],
        stops: const [0.0, 0.42, 1.0],
      );
      canvas.drawRRect(rrect, Paint()..shader = lensGrad.createShader(rect));

      final topHighlightRect = Rect.fromLTWH(2, 1.5, size.width - 4, size.height * 0.35);
      final topHighlight = RRect.fromRectAndRadius(topHighlightRect, Radius.circular(radius));
      final specGrad = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: isLight ? 0.55 : 0.18),
          Colors.white.withValues(alpha: 0.0),
        ],
      );
      canvas.drawRRect(topHighlight, Paint()..shader = specGrad.createShader(topHighlightRect));
    }

    final strokeGrad = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: material == 1
          ? [accent, accent.withValues(alpha: 0.55), accent]
          : [
              Colors.white.withValues(alpha: isLight ? 0.9 : 0.52),
              accent.withValues(alpha: 0.42),
              Colors.white.withValues(alpha: 0.06),
            ],
    );
    canvas.drawRRect(
      rrect.deflate(borderWidth * 0.5),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = material == 1 ? borderWidth + 0.5 : borderWidth
        ..shader = strokeGrad.createShader(rect),
    );
  }

  @override
  bool shouldRepaint(covariant _LiquidGlass3DPainter old) =>
      old.material != material || old.accent != accent || old.isLight != isLight || old.radius != radius;
}

class DaskayButton extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final Color accent;
  final bool primary;
  final EdgeInsetsGeometry padding;
  final double radius;

  const DaskayButton({
    super.key,
    required this.child,
    required this.onTap,
    required this.accent,
    this.primary = true,
    this.padding = const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
    this.radius = 18,
  });

  @override
  State<DaskayButton> createState() => _DaskayButtonState();
}

class _DaskayButtonState extends State<DaskayButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        if (widget.onTap != null) {
          HapticFeedback.selectionClick();
          setState(() => _pressed = true);
        }
      },
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: Container(
          padding: widget.padding,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(widget.radius),
            gradient: widget.primary
                ? LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      widget.accent,
                      Color.lerp(widget.accent, const Color(0xFF0A0912), 0.35)!,
                    ],
                  )
                : LinearGradient(
                    colors: [
                      Colors.white.withValues(alpha: 0.12),
                      Colors.white.withValues(alpha: 0.04),
                    ],
                  ),
            border: Border.all(
              color: widget.primary ? Colors.white.withValues(alpha: 0.38) : widget.accent.withValues(alpha: 0.42),
              width: 1.1,
            ),
            boxShadow: widget.primary
                ? [BoxShadow(color: widget.accent.withValues(alpha: 0.36), blurRadius: 14, offset: const Offset(0, 5))]
                : [],
          ),
          child: DefaultTextStyle(
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600, fontSize: 13),
            child: widget.child,
          ),
        ),
      ),
    );
  }
}

class DaskayLiveSymbol extends StatefulWidget {
  final String symbolType; // 'flame', 'heart', 'star', 'crystal'
  final Color color;
  final double size;
  final String? badgeCount;

  const DaskayLiveSymbol({
    super.key,
    required this.symbolType,
    this.color = Colors.white,
    this.size = 18,
    this.badgeCount,
  });

  @override
  State<DaskayLiveSymbol> createState() => _DaskayLiveSymbolState();
}

class _DaskayLiveSymbolState extends State<DaskayLiveSymbol> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1600))..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        AnimatedBuilder(
          animation: _ctrl,
          builder: (ctx, _) => CustomPaint(
            size: Size(widget.size, widget.size),
            painter: _LiveSymbolPainter(type: widget.symbolType, color: widget.color, t: _ctrl.value),
          ),
        ),
        if (widget.badgeCount != null) ...[
          const SizedBox(width: 3),
          Text(widget.badgeCount!, style: TextStyle(color: widget.color, fontSize: 11, fontWeight: FontWeight.bold)),
        ],
      ],
    );
  }
}

class _LiveSymbolPainter extends CustomPainter {
  final String type;
  final Color color;
  final double t;
  _LiveSymbolPainter({required this.type, required this.color, required this.t});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.44;
    final p = Paint()..color = color..style = PaintingStyle.fill;

    if (type == 'flame') {
      final sway = sin(t * 2 * pi) * r * 0.16;
      final stretch = 1.0 + 0.1 * cos(t * 4 * pi);
      final path = Path()
        ..moveTo(c.dx, size.height * 0.92)
        ..cubicTo(size.width * 0.14, size.height * 0.78, size.width * 0.2, size.height * 0.36, c.dx + sway, size.height * (0.08 / stretch))
        ..cubicTo(size.width * 0.82, size.height * 0.36, size.width * 0.86, size.height * 0.78, c.dx, size.height * 0.92);
      canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.32)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
      canvas.drawPath(path, p);
      final sparkY = size.height * (0.28 - (t * 0.24));
      canvas.drawCircle(Offset(c.dx + sway * 1.4, sparkY), 1.3, Paint()..color = color.withValues(alpha: 1.0 - t));
    } else if (type == 'heart') {
      final beat = 1.0 + 0.16 * pow(sin(t * 2 * pi).abs(), 6);
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.scale(beat);
      final hp = Path()
        ..moveTo(0, r * 0.75)
        ..cubicTo(-r * 1.1, r * 0.1, -r * 0.9, -r * 0.85, 0, -r * 0.3)
        ..cubicTo(r * 0.9, -r * 0.85, r * 1.1, r * 0.1, 0, r * 0.75);
      canvas.drawPath(hp, p);
      canvas.restore();
    } else {
      final pulse = 0.85 + 0.25 * sin(t * 2 * pi);
      canvas.drawCircle(c, r * pulse * 1.25, Paint()..color = color.withValues(alpha: 0.24)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
      final sp = Path();
      for (int i = 0; i < 8; i++) {
        final ang = i * pi / 4;
        final rad = i.isEven ? r * pulse : r * 0.34;
        final pt = Offset(c.dx + cos(ang) * rad, c.dy + sin(ang) * rad);
        if (i == 0) sp.moveTo(pt.dx, pt.dy); else sp.lineTo(pt.dx, pt.dy);
      }
      sp.close();
      canvas.drawPath(sp, p);
    }
  }

  @override
  bool shouldRepaint(covariant _LiveSymbolPainter old) => old.t != t || old.color != color;
}
const List<String> daskayAvatarPatternNames = [
  'Геометрия', 'Орбита', 'Кристалл', 'Волна', 'Звезда', 'Гексагон', 'Призма', 'Космос',
];

const List<String> daskayFrameStyleNames = [
  'Чистый', 'Неон-орбита', 'Крылья Серафима', 'Крылья Тени', 'Кристальная тиара', 'Звёздная пыль', 'Жидкий хром', 'Celestial ❖',
];

class DaskayMascotAvatar extends StatefulWidget {
  final int presetIndex;
  final int tintIndex;
  final int frameStyle;
  final double radius;
  final Color accent;
  final String? imagePath;

  const DaskayMascotAvatar({
    super.key,
    required this.presetIndex,
    required this.tintIndex,
    this.frameStyle = 0,
    this.radius = 24,
    required this.accent,
    this.imagePath,
  });

  @override
  State<DaskayMascotAvatar> createState() => _DaskayMascotAvatarState();
}

class _DaskayMascotAvatarState extends State<DaskayMascotAvatar> with SingleTickerProviderStateMixin {
  late AnimationController _wingCtrl;

  @override
  void initState() {
    super.initState();
    _wingCtrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2400))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _wingCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasWings = widget.frameStyle == 2 || widget.frameStyle == 3 || widget.frameStyle == 7;
    final boxW = hasWings ? widget.radius * 3.3 : widget.radius * 2.35;
    final boxH = widget.radius * 2.35;

    return SizedBox(
      width: boxW,
      height: boxH,
      child: AnimatedBuilder(
        animation: _wingCtrl,
        builder: (ctx, child) => CustomPaint(
          painter: _AvatarWingsAndFramePainter(
            frameStyle: widget.frameStyle,
            accent: widget.accent,
            radius: widget.radius,
            flap: _wingCtrl.value,
          ),
          child: Center(child: child),
        ),
        child: ClipOval(
          child: SizedBox(
            width: widget.radius * 2,
            height: widget.radius * 2,
            child: (widget.imagePath != null && widget.imagePath!.isNotEmpty && File(widget.imagePath!).existsSync())
                ? Image.file(File(widget.imagePath!), fit: BoxFit.cover)
                : CustomPaint(painter: _PatternAvatarPainter(widget.presetIndex, widget.tintIndex, widget.accent)),
          ),
        ),
      ),
    );
  }
}

class _AvatarWingsAndFramePainter extends CustomPainter {
  final int frameStyle;
  final Color accent;
  final double radius;
  final double flap;
  _AvatarWingsAndFramePainter({required this.frameStyle, required this.accent, required this.radius, required this.flap});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    if (frameStyle == 0) return;

    if (frameStyle == 2 || frameStyle == 3 || frameStyle == 7) {
      final isDarkWing = frameStyle == 3;
      final mainCol = isDarkWing ? const Color(0xFF1A162B) : Colors.white;
      final edgeCol = isDarkWing ? accent : (frameStyle == 7 ? const Color(0xFFE0F2FE) : accent.withValues(alpha: 0.75));
      final lift = (flap - 0.5) * radius * 0.24;

      for (final dir in [-1.0, 1.0]) {
        for (int layer = 0; layer < 4; layer++) {
          final span = radius * (1.55 - layer * 0.16);
          final drop = radius * (layer * 0.24 - 0.35);
          final wing = Path()
            ..moveTo(c.dx + dir * radius * 0.85, c.dy + drop * 0.4)
            ..quadraticBezierTo(
              c.dx + dir * (radius + span * 0.65),
              c.dy - radius * 0.85 + lift * (1.0 - layer * 0.15) + drop * 0.3,
              c.dx + dir * (radius + span),
              c.dy - radius * 0.25 + lift + drop,
            )
            ..quadraticBezierTo(
              c.dx + dir * (radius + span * 0.55),
              c.dy + radius * 0.28 + drop,
              c.dx + dir * radius * 0.82,
              c.dy + radius * 0.25 + drop * 0.5,
            )
            ..close();
          canvas.drawPath(wing, Paint()..color = edgeCol.withValues(alpha: 0.35)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 5));
          canvas.drawPath(wing, Paint()..color = mainCol.withValues(alpha: 0.94 - layer * 0.08));
          canvas.drawPath(wing, Paint()..color = edgeCol..style = PaintingStyle.stroke..strokeWidth = 1.2);
        }
      }
    }

    final ringPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = frameStyle == 6 ? 3.2 : 2.2
      ..shader = SweepGradient(
        colors: [Colors.white, accent, Colors.white.withValues(alpha: 0.3), accent, Colors.white],
        transform: GradientRotation(flap * pi),
      ).createShader(Rect.fromCircle(center: c, radius: radius + 3));
    canvas.drawCircle(c, radius + 2.5, ringPaint);

    if (frameStyle == 4 || frameStyle == 7) {
      final crownY = c.dy - radius - 5;
      final crown = Path()
        ..moveTo(c.dx - 11, crownY + 4)
        ..lineTo(c.dx - 7, crownY - 6)
        ..lineTo(c.dx, crownY + 1)
        ..lineTo(c.dx + 7, crownY - 6)
        ..lineTo(c.dx + 11, crownY + 4)
        ..close();
      canvas.drawPath(crown, Paint()..color = Colors.white);
      canvas.drawPath(crown, Paint()..color = accent..style = PaintingStyle.stroke..strokeWidth = 1.2);
    }
  }

  @override
  bool shouldRepaint(covariant _AvatarWingsAndFramePainter old) => old.flap != flap || old.frameStyle != frameStyle || old.accent != accent;
}
class _PatternAvatarPainter extends CustomPainter {
  final int preset;
  final int tint;
  final Color accent;
  _PatternAvatarPainter(this.preset, this.tint, this.accent);

  @override
  void paint(Canvas canvas, Size size) {
    const tints = [
      Color(0xFF9B6BFF), Color(0xFF38BDF8), Color(0xFF34D399), Color(0xFFF43F5E),
      Color(0xFFFBBF24), Color(0xFFA855F7), Color(0xFF2DD4BF), Color(0xFF6366F1),
    ];
    final base = tints[tint % tints.length];
    final rect = Offset.zero & size;
    canvas.drawRect(rect, Paint()..shader = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [base, Color.lerp(base, const Color(0xFF0A0912), 0.55)!]).createShader(rect));
    final p = Paint()..color = Colors.white.withValues(alpha: 0.26)..style = PaintingStyle.stroke..strokeWidth = 1.6;
    final c = Offset(size.width / 2, size.height / 2);
    if (preset % 3 == 0) {
      canvas.drawCircle(c, size.width * 0.28, p);
      canvas.drawCircle(c, size.width * 0.14, Paint()..color = Colors.white.withValues(alpha: 0.85));
    } else if (preset % 3 == 1) {
      canvas.drawRect(Rect.fromCenter(center: c, width: size.width * 0.44, height: size.height * 0.44), p);
    } else {
      final path = Path()..moveTo(c.dx, c.dy - size.height * 0.28)..lineTo(c.dx + size.width * 0.26, c.dy)..lineTo(c.dx, c.dy + size.height * 0.28)..lineTo(c.dx - size.width * 0.26, c.dy)..close();
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant _PatternAvatarPainter old) => false;
}

class DaskayLivingBackgroundPainter extends CustomPainter {
  final int styleIndex;
  final Color accent;
  final bool isLight;
  final double phase;
  DaskayLivingBackgroundPainter({required this.styleIndex, required this.accent, required this.isLight, required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = accent.withValues(alpha: isLight ? 0.12 : 0.16)..maskFilter = const MaskFilter.blur(BlurStyle.normal, 48);
    final dx = sin(phase * 2 * pi) * size.width * 0.18;
    final dy = cos(phase * 2 * pi) * size.height * 0.12;
    canvas.drawCircle(Offset(size.width * 0.28 + dx, size.height * 0.24 + dy), size.width * 0.44, p);
    canvas.drawCircle(Offset(size.width * 0.76 - dx, size.height * 0.72 - dy), size.width * 0.48, p);
    if (styleIndex % 2 == 1) {
      final lineP = Paint()..color = accent.withValues(alpha: 0.06)..strokeWidth = 1;
      for (double x = 0; x < size.width; x += 36) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), lineP);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _DaskayLivingBackgroundPainter old) => old.phase != phase || old.accent != accent || old.styleIndex != styleIndex;
}
