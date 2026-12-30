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

class DaskayStickerPackInfo {
  final String id;
  final String title;
  final String riddle;
  final int targetCount;
  final bool isFreeBase;
  final List<String> assetPaths;

  const DaskayStickerPackInfo({
    required this.id,
    required this.title,
    required this.riddle,
    required this.targetCount,
    this.isFreeBase = false,
    required this.assetPaths,
  });
}

class DaskayStickersManager {
  static List<String> _allAssets = [];
  static bool _loaded = false;

  static Future<void> ensureLoaded() async {
    if (_loaded) return;
    _loaded = true;
    try {
      final manifest = await AssetManifest.loadFromAssetBundle(rootBundle);
      final found = manifest
          .listAssets()
          .where((k) => k.startsWith('assets/stickers/') && (k.endsWith('.png') || k.endsWith('.webp')))
          .toList()
        ..sort();
      if (found.isNotEmpty) {
        _allAssets = found;
        return;
      }
    } catch (_) {}

    final List<String> fallback = [];
    for (final sheet in ['sheet1', 'sheet3', 'sheet4', 'sheet5']) {
      for (int i = 1; i <= 16; i++) {
        final numStr = i.toString().padLeft(2, '0');
        fallback.add('assets/stickers/${sheet}_character$numStr.png');
      }
    }
    _allAssets = fallback;
  }

  static List<DaskayStickerPackInfo> getPacks() {
    List<String> byPrefix(String p) => _allAssets.where((e) => e.contains(p)).toList();
    final s1 = byPrefix('sheet1');
    final s3 = byPrefix('sheet3');
    final s4 = byPrefix('sheet4');
    final s5 = byPrefix('sheet5');

    return [
      DaskayStickerPackInfo(
        id: 'pack_base',
        title: 'Daskay Origin (Базовый)',
        riddle: 'Открыт каждому путнику с первого шага в Daskay',
        targetCount: 1,
        isFreeBase: true,
        assetPaths: s1.isNotEmpty ? s1 : _allAssets.take(16).toList(),
      ),
      DaskayStickerPackInfo(
        id: 'pack_night',
        title: 'Тень Ночного Эфира',
        riddle: 'Когда город засыпает, оживает голос — проведи 3 разговора или эфира за гранью тишины',
        targetCount: 3,
        assetPaths: s3.isNotEmpty ? s3 : _allAssets.skip(16).take(16).toList(),
      ),
      DaskayStickerPackInfo(
        id: 'pack_bridge',
        title: 'Хранитель Двух Миров',
        riddle: 'Собери 50 мостов между языками, не прерывая живую нить общения',
        targetCount: 50,
        assetPaths: s4.isNotEmpty ? s4 : _allAssets.skip(32).take(16).toList(),
      ),
      DaskayStickerPackInfo(
        id: 'pack_wave',
        title: 'Резонанс Ночной Волны',
        riddle: 'Поймай 12 ритмов в Музыкальном хабе и закрепи 10 мудрых фраз в Книге Словаря',
        targetCount: 22,
        assetPaths: s5.isNotEmpty ? s5 : _allAssets.skip(48).take(16).toList(),
      ),
    ];
  }

  static Future<String?> pickAndSaveCustomSticker() async {
    final picker = ImagePicker();
    final XFile? file = await picker.pickImage(source: ImageSource.gallery, maxWidth: 512, maxHeight: 512);
    if (file == null) return null;
    final dir = await getApplicationDocumentsDirectory();
    final customDir = Directory('${dir.path}/custom_stickers');
    if (!await customDir.exists()) await customDir.create(recursive: true);
    final dest = '${customDir.path}/stk_${DateTime.now().millisecondsSinceEpoch}.png';
    await File(file.path).copy(dest);
    return dest;
  }
}

class DaskayStickerPickerSheet extends StatefulWidget {
  final Color accent;
  final bool isLight;
  final List<String> savedStickers;
  final Set<String> unlockedPackIds;
  final ValueChanged<String> onSelectSticker;
  final ValueChanged<String> onAddCustomSticker;

  const DaskayStickerPickerSheet({
    super.key,
    required this.accent,
    required this.isLight,
    required this.savedStickers,
    required this.unlockedPackIds,
    required this.onSelectSticker,
    required this.onAddCustomSticker,
  });

  @override
  State<DaskayStickerPickerSheet> createState() => _DaskayStickerPickerSheetState();
}

class _DaskayStickerPickerSheetState extends State<DaskayStickerPickerSheet> {
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    DaskayStickersManager.ensureLoaded().then((_) {
      if (mounted) setState(() {});
    });
  }

  @override
  Widget build(BuildContext context) {
    final packs = DaskayStickersManager.getPacks();
    final textCol = widget.isLight ? const Color(0xFF0F172A) : Colors.white;

    return DaskayGlassBox(
      accent: widget.accent,
      isLight: widget.isLight,
      radius: 28,
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 18),
      child: SizedBox(
        height: 330,
        child: Column(
          children: [
            Container(
              width: 38,
              height: 4,
              margin: const EdgeInsets.only(bottom: 10),
              decoration: BoxDecoration(color: textCol.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(4)),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  _packChip('Мои (${widget.savedStickers.length})', 0, textCol),
                  for (int i = 0; i < packs.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: _packChip(packs[i].title.split(' ').first, i + 1, textCol),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Expanded(
              child: _tab == 0
                  ? _buildMyStickers(textCol)
                  : _buildPackGrid(packs[_tab - 1], textCol),
            ),
          ],
        ),
      ),
    );
  }

  Widget _packChip(String label, int idx, Color textCol) {
    final sel = _tab == idx;
    return GestureDetector(
      onTap: () => setState(() => _tab = idx),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration: BoxDecoration(
          color: sel ? widget.accent.withValues(alpha: 0.28) : textCol.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: sel ? widget.accent : Colors.transparent),
        ),
        child: Text(label, style: TextStyle(color: textCol, fontSize: 12.5, fontWeight: FontWeight.w600)),
      ),
    );
  }

  Widget _buildMyStickers(Color textCol) {
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
      ),
      itemCount: widget.savedStickers.length + 1,
      itemBuilder: (ctx, i) {
        if (i == 0) {
          return GestureDetector(
            onTap: () async {
              final path = await DaskayStickersManager.pickAndSaveCustomSticker();
              if (path != null) widget.onAddCustomSticker(path);
            },
            child: Container(
              decoration: BoxDecoration(
                color: widget.accent.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: widget.accent.withValues(alpha: 0.45)),
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.add_photo_alternate_rounded, color: widget.accent, size: 26),
                  const SizedBox(height: 4),
                  Text('Свой', style: TextStyle(color: textCol, fontSize: 11)),
                ],
              ),
            ),
          );
        }
        final path = widget.savedStickers[i - 1];
        return GestureDetector(
          onTap: () => widget.onSelectSticker(path),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(14),
            child: path.startsWith('assets/')
                ? Image.asset(path, fit: BoxFit.contain)
                : Image.file(File(path), fit: BoxFit.cover),
          ),
        );
      },
    );
  }

  Widget _buildPackGrid(DaskayStickerPackInfo pack, Color textCol) {
    final unlocked = pack.isFreeBase || widget.unlockedPackIds.contains(pack.id);
    if (!unlocked) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.lock_outline_rounded, color: widget.accent, size: 34),
              const SizedBox(height: 8),
              Text(pack.title, style: TextStyle(color: textCol, fontSize: 15, fontWeight: FontWeight.w700)),
              const SizedBox(height: 6),
              Text(
                pack.riddle,
                textAlign: TextAlign.center,
                style: TextStyle(color: textCol.withValues(alpha: 0.72), fontSize: 12.5),
              ),
            ],
          ),
        ),
      );
    }
    return GridView.builder(
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 4,
        mainAxisSpacing: 10,
        crossAxisSpacing: 10,
      ),
      itemCount: pack.assetPaths.length,
      itemBuilder: (ctx, i) {
        final asset = pack.assetPaths[i];
        return GestureDetector(
          onTap: () => widget.onSelectSticker(asset),
          child: Image.asset(
            asset,
            fit: BoxFit.contain,
            errorBuilder: (_, __, ___) => Icon(Icons.auto_awesome, color: widget.accent),
          ),
        );
      },
    );
  }
}

class DaskayRewardsTimelineTab extends StatelessWidget {
  final Color accent;
  final bool isLight;
  final int msgCount;
  final int savedWordsCount;
  final int callsCount;
  final int tracksPlayedCount;
  final String activeBadge;
  final Set<String> favoritePackIds;
  final ValueChanged<String> onSelectBadge;
  final ValueChanged<String> onToggleFavoritePack;

class DaskayRewardsTimelineTab extends StatelessWidget {
  final Color accent;
  final bool isLight;
  final int msgCount;
  final int savedWordsCount;
  final int callsCount;
  final int tracksPlayedCount;
  final String activeBadge;
  final Set<String> favoritePackIds;
  final ValueChanged<String> onSelectBadge;
  final ValueChanged<String> onToggleFavoritePack;

  const DaskayRewardsTimelineTab({
    super.key,
    required this.accent,
    required this.isLight,
    required this.msgCount,
    required this.savedWordsCount,
    required this.callsCount,
    required this.tracksPlayedCount,
    required this.activeBadge,
    required this.favoritePackIds,
    required this.onSelectBadge,
    required this.onToggleFavoritePack,
  });

  @override
  Widget build(BuildContext context) {
    final textCol = isLight ? const Color(0xFF0F172A) : Colors.white;
    final xp = msgCount * 10 + savedWordsCount * 15 + callsCount * 30 + tracksPlayedCount * 12;

    final milestones = [
      ('✦ Первое слово', 'Начать путь в Daskay', xp >= 10),
      ('◈ Полиглот', '50 переведённых фраз', msgCount >= 50),
      ('♫ Ночной Меломан', '10 треков в Музыкальном хабе', tracksPlayedCount >= 10),
      ('❖ Голос Эфира', '5 звонков или сессий эфира', callsCount >= 5),
      ('★ Хранитель Книги', '25 слов в Словаре', savedWordsCount >= 25),
    ];

    final packs = DaskayStickersManager.getPacks().where((p) => !p.isFreeBase).toList()
      ..sort((a, b) => (favoritePackIds.contains(b.id) ? 1 : 0).compareTo(favoritePackIds.contains(a.id) ? 1 : 0));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 108, 16, 130),
      children: [
        DaskayGlassBox(
          accent: accent,
          isLight: isLight,
          useRealBlur: false,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              _statCol('$msgCount', 'Фраз', textCol),
              _statCol('$savedWordsCount', 'Слов', textCol),
              _statCol('$callsCount', 'Звонков', textCol),
              _statCol('$xp', 'XP', accent),
            ],
          ),
        ),
        const SizedBox(height: 18),
        Text('Линия прогресса', style: TextStyle(color: textCol, fontSize: 16, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        for (int i = 0; i < milestones.length; i++)
          _buildTimelineNode(milestones[i].$1, milestones[i].$2, milestones[i].$3, i == milestones.length - 1, textCol),
        const SizedBox(height: 20),
        Text('Секретные стикерпаки (зажми для цели ★)', style: TextStyle(color: textCol, fontSize: 15.5, fontWeight: FontWeight.w700)),
        const SizedBox(height: 10),
        for (final p in packs) _buildSecretPackCard(context, p, textCol),
      ],
    );
  }

  Widget _statCol(String val, String lbl, Color col) {
    return Column(
      children: [
        Text(val, style: TextStyle(color: col, fontSize: 18, fontWeight: FontWeight.w800)),
        const SizedBox(height: 2),
        Text(lbl, style: TextStyle(color: col.withValues(alpha: 0.65), fontSize: 11.5)),
      ],
    );
  }

  Widget _buildTimelineNode(String title, String sub, bool unlocked, bool isLast, Color textCol) {
    final isSelected = activeBadge == title;
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 34,
            child: Column(
              children: [
                Container(
                  width: 16,
                  height: 16,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: unlocked ? accent : textCol.withValues(alpha: 0.18),
                    boxShadow: unlocked ? [BoxShadow(color: accent.withValues(alpha: 0.7), blurRadius: 10)] : null,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 3,
                      color: unlocked ? accent.withValues(alpha: 0.75) : textCol.withValues(alpha: 0.14),
                    ),
                  ),
              ],
            ),
          ),
          Container(width: 22, height: 2, margin: const EdgeInsets.only(top: 7, right: 8), color: unlocked ? accent : textCol.withValues(alpha: 0.2)),
          Expanded(
            child: GestureDetector(
              onTap: unlocked ? () => onSelectBadge(title) : null,
              child: Container(
                margin: const EdgeInsets.only(bottom: 12),
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: BoxDecoration(
                  color: isSelected ? accent.withValues(alpha: 0.22) : textCol.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: isSelected ? accent : textCol.withValues(alpha: 0.12)),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: TextStyle(color: textCol, fontWeight: FontWeight.w700, fontSize: 14)),
                          Text(sub, style: TextStyle(color: textCol.withValues(alpha: 0.62), fontSize: 11.5)),
                        ],
                      ),
                    ),
                    if (isSelected)
                      Text('Активен', style: TextStyle(color: accent, fontSize: 11.5, fontWeight: FontWeight.w700))
                    else if (!unlocked)
                      Icon(Icons.lock_outline, size: 16, color: textCol.withValues(alpha: 0.4)),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  int _progressForPack(DaskayStickerPackInfo p) {
    if (p.id == 'pack_night') return callsCount;
    if (p.id == 'pack_bridge') return msgCount;
    return tracksPlayedCount + savedWordsCount;
  }

  Widget _buildSecretPackCard(BuildContext context, DaskayStickerPackInfo p, Color textCol) {
    final cur = _progressForPack(p).clamp(0, p.targetCount);
    final ratio = (cur / max(1, p.targetCount)).clamp(0.0, 1.0);
    final isFav = favoritePackIds.contains(p.id);

    return GestureDetector(
      onLongPress: () => onToggleFavoritePack(p.id),
      onTap: () {
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            backgroundColor: isLight ? Colors.white : const Color(0xFF111626),
            title: Text(p.title, style: TextStyle(color: textCol)),
            content: Text('${p.riddle}\n\nПрогресс: $cur / ${p.targetCount}', style: TextStyle(color: textCol.withValues(alpha: 0.85))),
            actions: [
              TextButton(onPressed: () => Navigator.pop(context), child: Text('Понятно', style: TextStyle(color: accent))),
            ],
          ),
        );
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: isFav ? accent.withValues(alpha: 0.14) : textCol.withValues(alpha: 0.05),
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: isFav ? accent : textCol.withValues(alpha: 0.12)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (isFav) Icon(Icons.star_rounded, color: accent, size: 18),
                if (isFav) const SizedBox(width: 6),
                Expanded(child: Text(p.title, style: TextStyle(color: textCol, fontWeight: FontWeight.w700, fontSize: 14))),
                Text('$cur / ${p.targetCount}', style: TextStyle(color: accent, fontWeight: FontWeight.w700, fontSize: 12)),
              ],
            ),
            const SizedBox(height: 8),
            ClipRRect(
              borderRadius: BorderRadius.circular(6),
              child: LinearProgressIndicator(
                value: ratio,
                minHeight: 6,
                backgroundColor: textCol.withValues(alpha: 0.12),
                valueColor: AlwaysStoppedAnimation(accent),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
