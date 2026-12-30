import 'dart:convert';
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
  final double breathingPhase;
  final Offset gyroOffset;
  final EdgeInsetsGeometry padding;
  final EdgeInsetsGeometry? margin;
  final bool glow;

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
    this.breathingPhase = 0.0,
    this.gyroOffset = Offset.zero,
    this.padding = const EdgeInsets.all(14),
    this.margin,
    this.glow = false,
  });

  @override
  Widget build(BuildContext context) {
    final pulse = 0.5 + 0.5 * sin(breathingPhase * 2 * pi);
    final effectiveBlur = surfaceMaterial == 2
        ? 4.0
        : (surfaceMaterial == 3 ? 28.0 : blurSigma);

    final dynamicAlpha = (glassOpacity + pulse * 0.015).clamp(0.02, 0.85);
    final baseFill = isLight
        ? Colors.white.withValues(alpha: surfaceMaterial == 2 ? 0.38 : (0.58 + dynamicAlpha * 0.5).clamp(0.35, 0.88))
        : (surfaceMaterial == 1
            ? const Color(0xFF0A0C12).withValues(alpha: (0.72 + dynamicAlpha * 0.4).clamp(0.45, 0.92))
            : Colors.white.withValues(alpha: dynamicAlpha));

    final topRimColor = isLight
        ? Colors.white.withValues(alpha: ((0.85 + pulse * 0.12) * rimStrength).clamp(0.05, 1.0))
        : Colors.white.withValues(alpha: ((0.46 + pulse * 0.16) * rimStrength).clamp(0.05, 0.95));

    final bottomRimColor = isLight
        ? accent.withValues(alpha: ((0.28 + pulse * 0.1) * rimStrength).clamp(0.03, 0.7))
        : accent.withValues(alpha: ((0.24 + pulse * 0.14) * rimStrength).clamp(0.03, 0.75));

    final effectiveGlow = glow ? max(glowStrength, 0.36) : glowStrength;

    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: [
          if (shadowStrength > 0.02)
            BoxShadow(
              color: Colors.black.withValues(alpha: ((isLight ? 0.08 : 0.36) * shadowStrength).clamp(0.0, 0.75)),
              blurRadius: 20 * shadowStrength,
              offset: Offset(gyroOffset.dx * 3, 8 * shadowStrength + gyroOffset.dy * 3),
            ),
          if (effectiveGlow > 0.02)
            BoxShadow(
              color: accent.withValues(alpha: (effectiveGlow * (0.85 + pulse * 0.25)).clamp(0.0, 0.65)),
              blurRadius: 18 + pulse * 6,
              spreadRadius: glow ? 1.2 : 0.2,
            ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ui.ImageFilter.blur(sigmaX: effectiveBlur, sigmaY: effectiveBlur),
          child: CustomPaint(
            painter: _OpticalGlassRimPainter(
              radius: radius,
              borderWidth: borderWidth,
              topRim: topRimColor,
              bottomRim: bottomRimColor,
              isLight: isLight,
              gyroOffset: gyroOffset,
              pulse: pulse,
            ),
            child: Container(
              padding: padding,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(radius),
                gradient: LinearGradient(
                  begin: Alignment(-1.0 + gyroOffset.dx * 0.4, -1.0 + gyroOffset.dy * 0.4),
                  end: Alignment(1.0 + gyroOffset.dx * 0.4, 1.0 + gyroOffset.dy * 0.4),
                  colors: [
                    baseFill,
                    isLight
                        ? const Color(0xFFF1F5F9).withValues(alpha: 0.46)
                        : Colors.white.withValues(alpha: (dynamicAlpha * 0.28).clamp(0.01, 0.2)),
                  ],
                ),
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}

class _OpticalGlassRimPainter extends CustomPainter {
  final double radius;
  final double borderWidth;
  final Color topRim;
  final Color bottomRim;
  final bool isLight;
  final Offset gyroOffset;
  final double pulse;

  _OpticalGlassRimPainter({
    required this.radius,
    required this.borderWidth,
    required this.topRim,
    required this.bottomRim,
    required this.isLight,
    required this.gyroOffset,
    required this.pulse,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (borderWidth <= 0.02) return;
    final rect = Offset.zero & size;
    final rrect = RRect.fromRectAndRadius(rect.deflate(borderWidth * 0.5), Radius.circular(radius));

    final rimPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = borderWidth
      ..shader = LinearGradient(
        begin: Alignment(-1.0 + gyroOffset.dx * 0.6, -1.0 + gyroOffset.dy * 0.6),
        end: Alignment(1.0 + gyroOffset.dx * 0.6, 1.0 + gyroOffset.dy * 0.6),
        colors: [topRim, Colors.white.withValues(alpha: 0.05 + pulse * 0.05), bottomRim],
        stops: const [0.0, 0.52, 1.0],
      ).createShader(rect);

    canvas.drawRRect(rrect, rimPaint);

    final innerGlow = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 0.8
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          Colors.white.withValues(alpha: isLight ? 0.55 : (0.18 + pulse * 0.1)),
          Colors.transparent,
        ],
        stops: const [0.0, 0.36],
      ).createShader(rect);

    canvas.drawRRect(
      RRect.fromRectAndRadius(rect.deflate(borderWidth + 0.8), Radius.circular(max(0, radius - 1))),
      innerGlow,
    );
  }

  @override
  bool shouldRepaint(covariant _OpticalGlassRimPainter old) =>
      old.radius != radius ||
      old.borderWidth != borderWidth ||
      old.topRim != topRim ||
      old.bottomRim != bottomRim ||
      old.gyroOffset != gyroOffset ||
      old.pulse != pulse;
}
class DaskayButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final Color accent;
  final bool primary;
  final bool isLight;
  final double radius;
  final EdgeInsetsGeometry padding;

  const DaskayButton({
    super.key,
    required this.child,
    required this.onTap,
    required this.accent,
    this.primary = true,
    this.isLight = false,
    this.radius = 18,
    this.padding = const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
  });

  @override
  State<DaskayButton> createState() => _DaskayButtonState();
}

class _DaskayButtonState extends State<DaskayButton> with SingleTickerProviderStateMixin {
  late final AnimationController _fillCtrl;
  Offset _tapOrigin = const Offset(0.5, 0.5);

  @override
  void initState() {
    super.initState();
    _fillCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 280),
      reverseDuration: const Duration(milliseconds: 340),
    );
  }

  @override
  void dispose() {
    _fillCtrl.dispose();
    super.dispose();
  }

  void _handleTapDown(TapDownDetails d, BoxConstraints box) {
    HapticFeedback.selectionClick();
    if (box.maxWidth > 0 && box.maxHeight > 0) {
      _tapOrigin = Offset(
        (d.localPosition.dx / box.maxWidth).clamp(0.0, 1.0),
        (d.localPosition.dy / box.maxHeight).clamp(0.0, 1.0),
      );
    }
    _fillCtrl.forward();
  }

  void _handleTapEnd() {
    _fillCtrl.reverse();
  }

  @override
  Widget build(BuildContext context) {
    final textColor = widget.primary
        ? Colors.white
        : (widget.isLight ? const Color(0xFF0F172A) : Colors.white);

    return LayoutBuilder(
      builder: (ctx, constraints) => GestureDetector(
        onTapDown: (d) => _handleTapDown(d, constraints),
        onTapUp: (_) {
          _handleTapEnd();
          widget.onTap();
        },
        onTapCancel: _handleTapEnd,
        child: AnimatedBuilder(
          animation: _fillCtrl,
          builder: (_, child) {
            final t = Curves.easeOutCubic.transform(_fillCtrl.value);
            final scale = 1.0 - t * 0.045;
            return Transform.scale(
              scale: scale,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(widget.radius),
                child: BackdropFilter(
                  filter: ui.ImageFilter.blur(sigmaX: 12, sigmaY: 12),
                  child: Container(
                    padding: widget.padding,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(widget.radius),
                      gradient: RadialGradient(
                        center: Alignment(_tapOrigin.dx * 2 - 1, _tapOrigin.dy * 2 - 1),
                        radius: 0.25 + t * 1.45,
                        colors: [
                          widget.accent.withValues(alpha: widget.primary ? (0.72 + t * 0.28) : (0.12 + t * 0.68)),
                          widget.primary
                              ? widget.accent.withValues(alpha: 0.42 + t * 0.35)
                              : widget.accent.withValues(alpha: 0.14 + t * 0.28),
                        ],
                      ),
                      border: Border.all(
                        color: Colors.white.withValues(alpha: widget.primary ? (0.48 + t * 0.35) : (0.30 + t * 0.45)),
                        width: 1.15,
                      ),
                      boxShadow: [
                        if (widget.primary || t > 0.05)
                          BoxShadow(
                            color: widget.accent.withValues(alpha: (widget.primary ? 0.26 : 0.0) + t * 0.32),
                            blurRadius: 14 + t * 8,
                          ),
                      ],
                    ),
                    child: DefaultTextStyle.merge(
                      style: TextStyle(color: textColor, fontWeight: FontWeight.w600),
                      child: IconTheme(data: IconThemeData(color: textColor, size: 18), child: child!),
                    ),
                  ),
                ),
              ),
            );
          },
          child: widget.child,
        ),
      ),
    );
  }
}

class DaskayLiveSymbol extends StatefulWidget {
  final String symbolType;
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
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 1900))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) => Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          CustomPaint(
            size: Size(widget.size, widget.size),
            painter: _PureWhiteSymbolPainter(type: widget.symbolType, phase: _ctrl.value),
          ),
          if (widget.badgeCount != null) ...[
            const SizedBox(width: 3),
            Text(
              widget.badgeCount!,
              style: TextStyle(
                color: Colors.white,
                fontSize: widget.size * 0.72,
                fontWeight: FontWeight.bold,
                shadows: const [Shadow(color: Colors.white54, blurRadius: 6)],
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _PureWhiteSymbolPainter extends CustomPainter {
  final String type;
  final double phase;

  _PureWhiteSymbolPainter({required this.type, required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final c = Offset(w / 2, h / 2);
    final whitePaint = Paint()
      ..color = Colors.white
      ..style = PaintingStyle.fill;
    final glowPaint = Paint()
      ..color = Colors.white.withValues(alpha: 0.32 + phase * 0.2)
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4);

    if (type == 'flame') {
      final sway = sin(phase * pi) * w * 0.08;
      final path = Path()
        ..moveTo(w * 0.5, h * 0.08)
        ..quadraticBezierTo(w * 0.90 + sway, h * 0.44, w * 0.75, h * 0.86)
        ..quadraticBezierTo(w * 0.5, h * 0.98, w * 0.25, h * 0.86)
        ..quadraticBezierTo(w * 0.10 - sway, h * 0.44, w * 0.5, h * 0.08);
      canvas.drawPath(path, glowPaint);
      canvas.drawPath(path, whitePaint);
    } else if (type == 'sun') {
      final r = w * (0.24 + phase * 0.02);
      canvas.drawCircle(c, r + 2, glowPaint);
      canvas.drawCircle(c, r, whitePaint);
      final ray = Paint()
        ..color = Colors.white
        ..strokeWidth = 1.5
        ..strokeCap = StrokeCap.round;
      for (int i = 0; i < 8; i++) {
        final a = i * pi / 4 + phase * 0.25;
        canvas.drawLine(
          Offset(c.dx + cos(a) * w * 0.34, c.dy + sin(a) * h * 0.34),
          Offset(c.dx + cos(a) * w * 0.46, c.dy + sin(a) * h * 0.46),
          ray,
        );
      }
    } else if (type == 'moon') {
      final p = Path()
        ..addOval(Rect.fromCircle(center: c, radius: w * 0.38));
      final cut = Path()
        ..addOval(Rect.fromCircle(center: Offset(c.dx + w * 0.16, c.dy - h * 0.12), radius: w * 0.32));
      final crescent = Path.combine(PathOperation.difference, p, cut);
      canvas.drawPath(crescent, glowPaint);
      canvas.drawPath(crescent, whitePaint);
    } else if (type == 'heart') {
      final sc = 0.92 + phase * 0.12;
      canvas.save();
      canvas.translate(c.dx, c.dy);
      canvas.scale(sc);
      canvas.translate(-c.dx, -c.dy);
      final p = Path()
        ..moveTo(w * 0.5, h * 0.86)
        ..cubicTo(w * 0.1, h * 0.6, w * 0.1, h * 0.22, w * 0.5, h * 0.38)
        ..cubicTo(w * 0.9, h * 0.22, w * 0.9, h * 0.6, w * 0.5, h * 0.86);
      canvas.drawPath(p, glowPaint);
      canvas.drawPath(p, whitePaint);
      canvas.restore();
    } else {
      final r1 = w * 0.45;
      final r2 = w * (0.14 + phase * 0.04);
      final path = Path();
      for (int i = 0; i < 8; i++) {
        final r = i.isEven ? r1 : r2;
        final a = i * pi / 4 - pi / 2;
        final pt = Offset(c.dx + cos(a) * r, c.dy + sin(a) * r);
        if (i == 0) {
          path.moveTo(pt.dx, pt.dy);
        } else {
          path.lineTo(pt.dx, pt.dy);
        }
      }
      path.close();
      canvas.drawPath(path, glowPaint);
      canvas.drawPath(path, whitePaint);
    }
  }

  @override
  bool shouldRepaint(covariant _PureWhiteSymbolPainter old) => old.type != type || old.phase != phase;
}

class LiquidGlassShatterPainter extends CustomPainter {
  final double progress;
  final Color accent;

  LiquidGlassShatterPainter({required this.progress, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0 || progress >= 1.0) return;
    final fade = (1.0 - progress).clamp(0.0, 1.0);
    final rnd = Random(77);

    final flash = Paint()
      ..color = Colors.white.withValues(alpha: (1.0 - (progress * 3.5).clamp(0.0, 1.0)) * 0.32);
    canvas.drawRect(Offset.zero & size, flash);

    for (int i = 0; i < 34; i++) {
      final ox = rnd.nextDouble() * size.width;
      final oy = rnd.nextDouble() * size.height * 0.82;
      final vx = (ox - size.width * 0.5) * 0.65 * progress + (rnd.nextDouble() - 0.5) * 70 * progress;
      final vy = 320 * progress * progress - (rnd.nextDouble() * 90) * progress;
      final rot = progress * (rnd.nextDouble() - 0.5) * 5.2;
      final sz = 16.0 + rnd.nextDouble() * 34.0;

      canvas.save();
      canvas.translate(ox + vx, oy + vy);
      canvas.rotate(rot);

class LiquidGlassShatterPainter extends CustomPainter {
  final double progress;
  final Color accent;

  LiquidGlassShatterPainter({required this.progress, required this.accent});

  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0.0 || progress >= 1.0) return;
    final fade = (1.0 - progress).clamp(0.0, 1.0);
    final rnd = Random(77);

    final flash = Paint()
      ..color = Colors.white.withValues(alpha: (1.0 - (progress * 3.5).clamp(0.0, 1.0)) * 0.32);
    canvas.drawRect(Offset.zero & size, flash);

    for (int i = 0; i < 34; i++) {
      final ox = rnd.nextDouble() * size.width;
      final oy = rnd.nextDouble() * size.height * 0.82;
      final vx = (ox - size.width * 0.5) * 0.65 * progress + (rnd.nextDouble() - 0.5) * 70 * progress;
      final vy = 320 * progress * progress - (rnd.nextDouble() * 90) * progress;
      final rot = progress * (rnd.nextDouble() - 0.5) * 5.2;
      final sz = 16.0 + rnd.nextDouble() * 34.0;

      canvas.save();
      canvas.translate(ox + vx, oy + vy);
      canvas.rotate(rot);

      final shard = Path()
        ..moveTo(-sz * 0.5, -sz * 0.35)
        ..lineTo(sz * 0.55, -sz * 0.15)
        ..lineTo(sz * 0.15, sz * 0.52)
        ..lineTo(-sz * 0.42, sz * 0.25)
        ..close();

      final bodyPaint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            Colors.white.withValues(alpha: fade * 0.42),
            accent.withValues(alpha: fade * 0.28),
            Colors.white.withValues(alpha: fade * 0.10),
          ],
        ).createShader(Rect.fromCircle(center: Offset.zero, radius: sz));

      final edgePaint = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.35
        ..color = Colors.white.withValues(alpha: fade * 0.88);

      canvas.drawPath(shard, bodyPaint);
      canvas.drawPath(shard, edgePaint);
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(covariant LiquidGlassShatterPainter old) => old.progress != progress;
}
class DaskayStickerPackLoader {
  static Future<Map<String, List<String>>> loadPacks() async {
    try {
      final manifestStr = await rootBundle.loadString('AssetManifest.json');
      final Map<String, dynamic> manifest = jsonDecode(manifestStr);
      final all = manifest.keys
          .where((k) => k.startsWith('assets/stickers/') &&
              (k.toLowerCase().endsWith('.png') || k.toLowerCase().endsWith('.webp') || k.toLowerCase().endsWith('.jpg')))
          .toList()
        ..sort();

      final p1 = all.where((k) => k.contains('sheet1_')).toList();
      final p2 = all.where((k) => k.contains('sheet3_')).toList();
      final p3 = all.where((k) => k.contains('sheet4_')).toList();
      final p4 = all.where((k) => k.contains('sheet5_')).toList();
      final p5 = all.where((k) => !k.contains('sheet1_') && !k.contains('sheet3_') && !k.contains('sheet4_') && !k.contains('sheet5_')).toList();

      return {
        'Пак 1': p1.isNotEmpty ? p1 : all.take(16).toList(),
        'Пак 2': p2,
        'Пак 3': p3,
        'Пак 4': p4,
        'Пак 5': p5,
      };
    } catch (_) {
      return {'Пак 1': []};
    }
  }
}

class DaskayStickerArt extends StatelessWidget {
  final String stickerId;
  final double size;

  const DaskayStickerArt({super.key, required this.stickerId, this.size = 116});

  @override
  Widget build(BuildContext context) {
    if (stickerId.startsWith('assets/')) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.asset(stickerId, width: size, height: size, fit: BoxFit.contain),
      );
    }
    if (File(stickerId).existsSync()) {
      return ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: Image.file(File(stickerId), width: size, height: size, fit: BoxFit.cover),
      );
    }
    return DaskayLiveSymbol(symbolType: 'star', color: Colors.white, size: size * 0.45);
  }
}

void openStickerStudioSheet({
  required BuildContext context,
  required Color accent,
  required bool isRu,
  required List<String> customStickerPaths,
  required ValueChanged<String> onAddCustomSticker,
  required void Function(String payload, bool isLive) onSelectItem,
  int animDurationMs = 360,
}) {
  int selectedTab = 0;
  final liveSymbols = ['flame', 'star', 'heart', 'crystal', 'sun', 'moon'];

  showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Stickers',
    barrierColor: Colors.black54,
    transitionDuration: Duration(milliseconds: animDurationMs),
    transitionBuilder: (_, anim, __, child) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutQuart);
      return FadeTransition(
        opacity: curved,
        child: SlideTransition(
          position: Tween<Offset>(begin: const Offset(0, 0.22), end: Offset.zero).animate(curved),
          child: child,
        ),
      );
    },
    pageBuilder: (ctx, _, __) => Align(
      alignment: Alignment.bottomCenter,
      child: Material(
        color: Colors.transparent,
        child: FutureBuilder<Map<String, List<String>>>(
          future: DaskayStickerPackLoader.loadPacks(),
          builder: (ctx, snap) {
            final packs = snap.data ?? {'Пак 1': <String>[]};
            final packNames = [...packs.keys.where((k) => packs[k]!.isNotEmpty), isRu ? 'Свои' : 'Custom'];

            return StatefulBuilder(
              builder: (ctx, setLocal) {
                final isCustomTab = selectedTab >= packNames.length - 1;
                final currentList = isCustomTab
                    ? customStickerPaths
                    : (packs[packNames[selectedTab]] ?? <String>[]);

                return Container(
                  height: MediaQuery.of(ctx).size.height * 0.56,
                  margin: const EdgeInsets.fromLTRB(10, 0, 10, 12),
                  child: DaskayGlassBox(
                    accent: accent,
                    radius: 28,
                    blurSigma: 24,
                    padding: const EdgeInsets.fromLTRB(16, 14, 16, 16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(isRu ? 'Стикеры Daskay' : 'Daskay Stickers',
                                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                            DaskayButton(
                              accent: accent,
                              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                              onTap: () async {
                                final f = await ImagePicker().pickImage(source: ImageSource.gallery);
                                if (f == null) return;
                                final dir = await getApplicationDocumentsDirectory();
                                final saved = await File(f.path).copy('${dir.path}/stk_${DateTime.now().millisecondsSinceEpoch}.png');
                                onAddCustomSticker(saved.path);
                                setLocal(() => selectedTab = packNames.length - 1);
                              },
                              child: Text(isRu ? '+ Из галереи' : '+ Gallery', style: const TextStyle(fontSize: 11)),
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 34,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: packNames.length,
                            itemBuilder: (_, i) => Padding(
                              padding: const EdgeInsets.only(right: 6),
                              child: DaskayButton(
                                accent: accent,
                                primary: selectedTab == i,
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                                onTap: () => setLocal(() => selectedTab = i),
                                child: Text(packNames[i], style: const TextStyle(fontSize: 11)),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 10),
                        SizedBox(
                          height: 44,
                          child: ListView(
                            scrollDirection: Axis.horizontal,
                            children: liveSymbols.map((sym) => GestureDetector(
                              onTap: () {
                                Navigator.pop(ctx);
                                onSelectItem(sym, true);
                              },
                              child: Container(
                                width: 44,
                                height: 44,
                                margin: const EdgeInsets.only(right: 8),
                                decoration: BoxDecoration(
                                  color: Colors.white.withValues(alpha: 0.07),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: Colors.white.withValues(alpha: 0.2)),
                                ),
                                child: Center(child: DaskayLiveSymbol(symbolType: sym, size: 22)),
                              ),
                            )).toList(),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Expanded(
                          child: currentList.isEmpty
                              ? Center(
                                  child: Text(
                                    isRu ? 'Добавьте свои стикеры из галереи' : 'Add stickers from gallery',
                                    style: const TextStyle(color: Colors.white54, fontSize: 12),
                                  ),
                                )
                              : GridView.builder(
                                  gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                                    crossAxisCount: 4,
                                    mainAxisSpacing: 10,
                                    crossAxisSpacing: 10,
                                  ),
                                  itemCount: currentList.length,
                                  itemBuilder: (_, i) {
                                    final item = currentList[i];
                                    return GestureDetector(
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        onSelectItem(item, false);
                                      },
                                      child: Container(
                                        padding: const EdgeInsets.all(6),
                                        decoration: BoxDecoration(
                                          color: Colors.white.withValues(alpha: 0.05),
                                          borderRadius: BorderRadius.circular(16),
                                          border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
                                        ),
                                        child: DaskayStickerArt(stickerId: item, size: 64),
                                      ),
                                    );
                                  },
                                ),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    ),
  );
}

class RewardsTab extends StatelessWidget {
  final Color topColor;
  final bool isLight;
  final int surfaceMaterial;
  final int totalMessages;
  final int totalWords;
  final int totalCalls;
  final bool isRu;
  final List<String> unlockedBadges;
  final String activeBadge;
  final ValueChanged<String> onSelectActiveBadge;

  const RewardsTab({
    super.key,
    required this.topColor,
    required this.isLight,
    required this.surfaceMaterial,
    required this.totalMessages,
    required this.totalWords,
    required this.totalCalls,
    required this.isRu,
    required this.unlockedBadges,
    required this.activeBadge,
    required this.onSelectActiveBadge,
  });

  @override
  Widget build(BuildContext context) {
    final txt = isLight ? const Color(0xFF0F172A) : Colors.white;
    final items = [
      ('first_word', isRu ? 'Первое слово' : 'First Word', 'star', totalMessages >= 1),
      ('polyglot', isRu ? 'Полиглот 50' : 'Polyglot 50', 'crystal', totalWords >= 50),
      ('voice_soul', isRu ? 'Живой эфир' : 'Live Voice', 'sun', totalCalls >= 1),
      ('streak_pro', isRu ? 'Огонь общения' : 'Chat Flame', 'flame', totalMessages >= 15),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 10, 18, 110),
      children: [
        DaskayGlassBox(
          accent: topColor,
          isLight: isLight,
          surfaceMaterial: surfaceMaterial,
          radius: 26,
          padding: const EdgeInsets.all(20),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _statCol('$totalMessages', isRu ? 'Сообщений' : 'Messages', txt, topColor),
              _statCol('$totalWords', isRu ? 'Слов' : 'Words', txt, topColor),
              _statCol('$totalCalls', isRu ? 'Звонков' : 'Calls', txt, topColor),
            ],
          ),
        ),
        const SizedBox(height: 16),
        ...items.map((it) {
          final unlocked = it.$4 || unlockedBadges.contains(it.$1);
          final selected = activeBadge == it.$1;
          return GestureDetector(
            onTap: unlocked ? () => onSelectActiveBadge(it.$1) : null,
            child: DaskayGlassBox(
              accent: topColor,
              isLight: isLight,
              surfaceMaterial: surfaceMaterial,
              glow: selected,
              radius: 22,
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 15),
              child: Row(
                children: [
                  DaskayLiveSymbol(symbolType: it.$3, size: 22),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      it.$2,
                      style: TextStyle(
                        color: unlocked ? txt : txt.withValues(alpha: 0.4),
                        fontWeight: FontWeight.w600,
                        fontSize: 15,
                      ),
                    ),
                  ),
                  if (selected)
                    Text(isRu ? 'Активен' : 'Active', style: TextStyle(color: topColor, fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _statCol(String val, String label, Color txt, Color accent) {
    return Column(
      children: [
        Text(val, style: TextStyle(color: accent, fontSize: 22, fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text(label, style: TextStyle(color: txt.withValues(alpha: 0.65), fontSize: 12)),
      ],
    );
  }
}
