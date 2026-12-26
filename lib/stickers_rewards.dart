import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';
import 'models.dart';

const List<DaskayThemePreset> daskayBuiltInThemes = [
  DaskayThemePreset(name: 'Midnight Silk', bg: Color(0xFF0A0912), enBubble: Color(0xFF161426), ruBubble: Color(0xFF231D3D), accent: Color(0xFF9B6BFF), text: Colors.white),
  DaskayThemePreset(name: 'Graphite Pulse', bg: Color(0xFF0E1314), enBubble: Color(0xFF172224), ruBubble: Color(0xFF1C2E2B), accent: Color(0xFF34D399), text: Colors.white),
  DaskayThemePreset(name: 'Pure Pearl (Светлая)', isLight: true, bg: Color(0xFFF3F5FA), enBubble: Color(0xFFFFFFFF), ruBubble: Color(0xFFE6ECFF), accent: Color(0xFF5B6CFF), text: Color(0xFF11131C)),
  DaskayThemePreset(name: 'Cyberpunk Magenta', bg: Color(0xFF120814), enBubble: Color(0xFF221126), ruBubble: Color(0xFF331438), accent: Color(0xFFF43F5E), text: Colors.white),
  DaskayThemePreset(name: 'Deep Ocean', bg: Color(0xFF07111A), enBubble: Color(0xFF102233), ruBubble: Color(0xFF153147), accent: Color(0xFF38BDF8), text: Colors.white),
  DaskayThemePreset(name: 'Emerald Night', bg: Color(0xFF07140F), enBubble: Color(0xFF10261D), ruBubble: Color(0xFF15382A), accent: Color(0xFF10B981), text: Colors.white),
  DaskayThemePreset(name: 'Crimson Velvet', bg: Color(0xFF14080B), enBubble: Color(0xFF261015), ruBubble: Color(0xFF3B151E), accent: Color(0xFFFB7185), text: Colors.white),
  DaskayThemePreset(name: 'Solar Amber', bg: Color(0xFF141008), enBubble: Color(0xFF261E10), ruBubble: Color(0xFF382B14), accent: Color(0xFFFBBF24), text: Colors.white),
];

const List<String> daskaySurfaceMaterialNames = [
  'Жидкое стекло', 'Матовый сатин', 'Кибер-неон', 'Глянцевый акрил', 'Мягкий неоморфизм', 'Чистый минимализм',
];

const List<String> daskayWallpaperNames = [
  'Шёлковый дым', 'Северное сияние', 'Кибер-сетка', 'Звёздная пыль',
  'Мятный пульс', 'Лунные волны', 'Космо-орбита', 'Чистое полотно',
];

const List<String> daskayAvatarPatternNames = [
  'Лунный серп', 'Октаэдр', 'Звуковой пульс', 'Звёздная орбита',
  'Шёлковая волна', 'Кристалл', 'Крылья Серафима', 'Северный свет',
];

const List<String> daskayFrameNames = [
  'Без обводки', 'Тонкий неон', 'Двойная орбита', 'Световой нимб', 'Кристальный контур', 'Celestial Aura ✦',
];

const List<Color> daskayAvatarTints = [
  Color(0xFF9B6BFF), Color(0xFF34D399), Color(0xFF38BDF8), Color(0xFFF472B6),
  Color(0xFFFBBF24), Color(0xFF818CF8), Color(0xFFFB7185), Color(0xFFE2E8F0),
];

const List<String> daskayCircleShapeNames = ['Круг', 'Мягкий квадрат', 'Ромб', 'Сердце', 'Звезда'];
const List<String> daskayCircleFilterNames = ['Оригинал', 'Неон', 'Холод', 'Тёплый', 'Монохром'];

const List<DaskayBadge> daskayAllBadges = [
  DaskayBadge(id: 'first_word', titleRu: 'Первая искра', titleEn: 'First Spark', hintRu: 'Сделай первые пять шагов в диалоге между языками…', hintEn: 'Take your first five steps across two languages…', tier: 'Common', color: Color(0xFF94A3B8), glyphType: 0),
  DaskayBadge(id: 'live_voice_10', titleRu: 'Живой голос', titleEn: 'Living Voice', hintRu: 'Пусть твой голос впервые прозвучит в эфире Daskay…', hintEn: 'Let your voice echo through Daskay for the first time…', tier: 'Rare', color: Color(0xFF38BDF8), glyphType: 1),
  DaskayBadge(id: 'night_listener', titleRu: 'Полуночный ритм', titleEn: 'Midnight Rhythm', hintRu: 'Открой капсулу звука, когда мир затихает…', hintEn: 'Awaken the sound capsule when the world goes quiet…', tier: 'Rare', color: Color(0xFF818CF8), glyphType: 2),
  DaskayBadge(id: 'secret_vibe', titleRu: 'Тайный код ночи', titleEn: 'Secret Night Code', hintRu: 'Тот, кто найдёт скрытую мелодию в глубине плеера…', hintEn: 'The one who uncovers a hidden melody inside the player…', tier: 'Epic', color: Color(0xFFC084FC), glyphType: 3),
  DaskayBadge(id: 'word_master_70', titleRu: 'Хранитель смыслов', titleEn: 'Keeper of Words', hintRu: 'Семьдесят мостов, построенных между двумя мирами слов…', hintEn: 'Seventy bridges built between two worlds of words…', tier: 'Epic', color: Color(0xFF34D399), glyphType: 4),
  DaskayBadge(id: 'celestial_architect', titleRu: 'ELITE • Небесный силуэт', titleEn: 'ELITE • Celestial', hintRu: 'Триста сказанных слов откроют сияние чистого жемчуга…', hintEn: 'Three hundred spoken words unlock pure pearl radiance…', tier: 'Elite', color: Color(0xFFF8FAFC), glyphType: 5),
  DaskayBadge(id: 'origin_creator', titleRu: 'ORIGIN ❖ Создатель', titleEn: 'ORIGIN ❖ Architect', hintRu: 'Артефакт истока. Принадлежит лишь создателю вселенной Daskay…', hintEn: 'Artifact of origin. Belongs solely to the creator of Daskay…', tier: 'Origin', color: Color(0xFFA78BFA), glyphType: 6),
];

class DaskayLiquidSwitch extends StatelessWidget {
  final bool value;
  final Color accent;
  final ValueChanged<bool> onChanged;

  const DaskayLiquidSwitch({super.key, required this.value, required this.accent, required this.onChanged});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        onChanged(!value);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutBack,
        width: 54,
        height: 30,
        padding: const EdgeInsets.all(3),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: value
              ? LinearGradient(colors: [accent.withValues(alpha: 0.75), accent])
              : LinearGradient(colors: [Colors.white.withValues(alpha: 0.08), Colors.white.withValues(alpha: 0.14)]),
          border: Border.all(color: value ? Colors.white.withValues(alpha: 0.65) : Colors.white24, width: 1.1),
          boxShadow: value ? [BoxShadow(color: accent.withValues(alpha: 0.45), blurRadius: 12)] : [],
        ),
        child: AnimatedAlign(
          duration: const Duration(milliseconds: 240),
          curve: Curves.easeOutBack,
          alignment: value ? Alignment.centerRight : Alignment.centerLeft,
          child: Container(
            width: 22,
            height: 22,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.25), blurRadius: 4, offset: const Offset(0, 2))],
            ),
            child: Center(
              child: Text(value ? '✦' : '○', style: TextStyle(color: value ? accent : Colors.black45, fontSize: 10, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
      ),
    );
  }
}
class DaskayGlassBox extends StatelessWidget {
  final Widget child;
  final Color accent;
  final bool glow;
  final bool isLight;
  final int surfaceMaterial; // 0=LiquidGlass, 1=Matte, 2=CyberNeon, 3=Glossy, 4=Neomorph, 5=Minimal
  final double radius;
  final double borderWidth;
  final double glassOpacity;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;

  const DaskayGlassBox({
    super.key,
    required this.child,
    this.accent = const Color(0xFF9B6BFF),
    this.glow = false,
    this.isLight = false,
    this.surfaceMaterial = 0,
    this.radius = 22.0,
    this.borderWidth = 1.1,
    this.glassOpacity = 0.08,
    this.padding,
    this.margin,
  });

  @override
  Widget build(BuildContext context) {
    final baseBg = isLight ? Colors.white : const Color(0xFF141322);
    final op = glassOpacity.clamp(0.03, 0.45);
    Gradient? grad;
    Color borderCol = accent.withValues(alpha: glow ? 0.55 : 0.24);
    double bw = borderWidth;
    List<BoxShadow> shadows = [];

    if (surfaceMaterial == 1) {
      grad = LinearGradient(colors: [baseBg.withValues(alpha: isLight ? 0.92 : 0.85), baseBg.withValues(alpha: isLight ? 0.88 : 0.78)]);
      borderCol = (isLight ? Colors.black12 : Colors.white12);
    } else if (surfaceMaterial == 2) {
      grad = LinearGradient(colors: [const Color(0xFF0A0A12).withValues(alpha: 0.92), accent.withValues(alpha: 0.14)]);
      borderCol = accent.withValues(alpha: 0.85);
      bw = borderWidth + 0.5;
      shadows = [BoxShadow(color: accent.withValues(alpha: 0.28), blurRadius: 16)];
    } else if (surfaceMaterial == 3) {
      grad = LinearGradient(begin: Alignment.topCenter, end: Alignment.bottomCenter, colors: [Colors.white.withValues(alpha: isLight ? 0.95 : 0.18), accent.withValues(alpha: 0.08)]);
    } else if (surfaceMaterial == 4) {
      grad = LinearGradient(begin: Alignment.topLeft, end: Alignment.bottomRight, colors: [baseBg.withValues(alpha: 0.95), Color.lerp(baseBg, accent, 0.12)!]);
      shadows = [BoxShadow(color: Colors.black.withValues(alpha: 0.35), offset: const Offset(4, 4), blurRadius: 10)];
    } else if (surfaceMaterial == 5) {
      grad = LinearGradient(colors: [baseBg.withValues(alpha: 0.35), baseBg.withValues(alpha: 0.35)]);
      borderCol = (isLight ? Colors.black12 : Colors.white12);
    } else {
      grad = LinearGradient(
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
        colors: isLight
            ? [Colors.white.withValues(alpha: 0.86), accent.withValues(alpha: 0.08)]
            : [Colors.white.withValues(alpha: op + 0.03), accent.withValues(alpha: op)],
      );
      if (glow) shadows = [BoxShadow(color: accent.withValues(alpha: 0.22), blurRadius: 14)];
    }

    return Container(
      margin: margin,
      padding: padding ?? const EdgeInsets.all(12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        gradient: grad,
        border: Border.all(color: borderCol, width: bw),
        boxShadow: shadows,
      ),
      child: child,
    );
  }
}

class DaskaySeamlessProfileBanner extends StatefulWidget {
  final String? mediaPath;
  final Color bgColor;
  final Color accent;
  const DaskaySeamlessProfileBanner({super.key, this.mediaPath, required this.bgColor, required this.accent});
  @override
  State<DaskaySeamlessProfileBanner> createState() => _DaskaySeamlessProfileBannerState();
}

class _DaskaySeamlessProfileBannerState extends State<DaskaySeamlessProfileBanner> {
  VideoPlayerController? _vc;
  bool get _isVideo {
    final p = (widget.mediaPath ?? '').toLowerCase();
    return p.endsWith('.mp4') || p.endsWith('.mov') || p.endsWith('.webm') || p.endsWith('.mkv');
  }
  @override
  void initState() {
    super.initState();
    _initMedia();
  }
  @override
  void didUpdateWidget(covariant DaskaySeamlessProfileBanner old) {
    super.didUpdateWidget(old);
    if (old.mediaPath != widget.mediaPath) _initMedia();
  }
  Future<void> _initMedia() async {
    await _vc?.dispose();
    _vc = null;
    if (widget.mediaPath != null && _isVideo && File(widget.mediaPath!).existsSync()) {
      final c = VideoPlayerController.file(File(widget.mediaPath!));
      await c.initialize();
      await c.setLooping(true);
      await c.setVolume(0);
      await c.play();
      if (mounted) setState(() => _vc = c);
    } else if (mounted) {
      setState(() {});
    }
  }
  @override
  void dispose() {
    _vc?.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    Widget content;
    if (_vc != null && _vc!.value.isInitialized) {
      content = FittedBox(fit: BoxFit.cover, child: SizedBox(width: _vc!.value.size.width, height: _vc!.value.size.height, child: VideoPlayer(_vc!)));
    } else if (widget.mediaPath != null && File(widget.mediaPath!).existsSync()) {
      content = Image.file(File(widget.mediaPath!), fit: BoxFit.cover);
    } else {
      content = Container(
        decoration: BoxDecoration(
          gradient: RadialGradient(center: const Alignment(0, -0.3), radius: 1.1, colors: [widget.accent.withValues(alpha: 0.42), widget.bgColor]),
        ),
      );
    }
    return ShaderMask(
      shaderCallback: (rect) => const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        stops: [0.0, 0.55, 1.0],
        colors: [Colors.white, Colors.white, Colors.transparent],
      ).createShader(rect),
      blendMode: BlendMode.dstIn,
      child: SizedBox(height: 185, width: double.infinity, child: content),
    );
  }
}

class _PatternAvatarPainter extends CustomPainter {
  final int patternIndex;
  final Color tint;
  _PatternAvatarPainter(this.patternIndex, this.tint);
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width * 0.48;
    canvas.drawCircle(c, r, Paint()..shader = RadialGradient(colors: [tint.withValues(alpha: 0.35), const Color(0xFF0E0D1A)]).createShader(Rect.fromCircle(center: c, radius: r)));
    final p = Paint()..color = Colors.white.withValues(alpha: 0.9)..style = PaintingStyle.stroke..strokeWidth = 1.6;
    final fill = Paint()..color = tint.withValues(alpha: 0.75);
    switch (patternIndex % 8) {
      case 0:
        canvas.drawArc(Rect.fromCircle(center: c, radius: r * 0.45), 0.6, 4.4, false, p..strokeWidth = 2.4);
        canvas.drawCircle(Offset(c.dx + r * 0.22, c.dy - r * 0.15), 2.5, Paint()..color = Colors.white);
        break;
      case 1:
        for (int i = 0; i < 4; i++) {
          final a = i * pi / 2;
          canvas.drawLine(Offset(c.dx + cos(a) * r * 0.5, c.dy + sin(a) * r * 0.5), Offset(c.dx + cos(a + pi / 2) * r * 0.5, c.dy + sin(a + pi / 2) * r * 0.5), p);
        }
        break;
      case 2:
        for (int i = -2; i <= 2; i++) {
          final h = (3 - i.abs()) * r * 0.18;
          canvas.drawLine(Offset(c.dx + i * r * 0.18, c.dy - h), Offset(c.dx + i * r * 0.18, c.dy + h), p..strokeWidth = 2.2);
        }
        break;
      case 3:
        canvas.drawCircle(c, r * 0.22, fill);
        canvas.drawOval(Rect.fromCenter(center: c, width: r * 1.15, height: r * 0.42), p);
        break;
      case 4:
        final path = Path();
        for (double x = -r * 0.55; x <= r * 0.55; x += 3) {
          final y = sin(x * 0.22) * r * 0.18;
          if (x == -r * 0.55) { path.moveTo(c.dx + x, c.dy + y); } else { path.lineTo(c.dx + x, c.dy + y); }
        }
        canvas.drawPath(path, p);
        break;
      default:
        canvas.drawCircle(c, r * 0.36, p);
        canvas.drawCircle(c, r * 0.15, fill);
    }
  }
  @override
  bool shouldRepaint(covariant _PatternAvatarPainter old) => old.patternIndex != patternIndex || old.tint != tint;
}
class DaskayMascotAvatar extends StatelessWidget {
  final String? filePath;
  final int presetIndex;
  final int tintIndex;
  final int frameStyle;
  final double radius;
  final Color accent;
  final bool ghostMode;

  const DaskayMascotAvatar({
    super.key,
    this.filePath,
    this.presetIndex = 0,
    this.tintIndex = 0,
    this.frameStyle = 0,
    this.radius = 24,
    this.accent = const Color(0xFF9B6BFF),
    this.ghostMode = false,
  });

  @override
  Widget build(BuildContext context) {
    final tint = daskayAvatarTints[tintIndex % daskayAvatarTints.length];
    final hasFile = !ghostMode && filePath != null && File(filePath!).existsSync();
    BoxDecoration frameDec;
    switch (frameStyle % 6) {
      case 1:
        frameDec = BoxDecoration(shape: BoxShape.circle, border: Border.all(color: accent, width: 2.2));
        break;
      case 2:
        frameDec = BoxDecoration(shape: BoxShape.circle, border: Border.all(color: Colors.white70, width: 1.5), boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.6), blurRadius: 10, spreadRadius: 1)]);
        break;
      case 3:
        frameDec = BoxDecoration(shape: BoxShape.circle, gradient: SweepGradient(colors: [accent, Colors.white, accent]));
        break;
      case 4:
        frameDec = BoxDecoration(borderRadius: BorderRadius.circular(radius * 0.65), border: Border.all(color: accent, width: 2.4), boxShadow: [BoxShadow(color: accent.withValues(alpha: 0.45), blurRadius: 12)]);
        break;
      case 5:
        frameDec = BoxDecoration(shape: BoxShape.circle, gradient: LinearGradient(colors: [Colors.white, accent, Colors.white]), boxShadow: [BoxShadow(color: Colors.white.withValues(alpha: 0.65), blurRadius: 16)]);
        break;
      default:
        frameDec = const BoxDecoration(shape: BoxShape.circle);
    }

    return Container(
      padding: EdgeInsets.all(frameStyle == 0 ? 0 : 3.0),
      decoration: frameDec,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(frameStyle == 4 ? radius * 0.55 : radius),
        child: SizedBox(
          width: radius * 2,
          height: radius * 2,
          child: ghostMode
              ? Container(color: const Color(0xFF1A1B26), child: Icon(Icons.visibility_off_rounded, color: Colors.white70, size: radius))
              : (hasFile
                  ? Image.file(File(filePath!), fit: BoxFit.cover)
                  : CustomPaint(painter: _PatternAvatarPainter(presetIndex, tint))),
        ),
      ),
    );
  }
}

class DaskayLivingBackgroundPainter extends CustomPainter {
  final int styleIndex;
  final Color accent;
  final bool isLight;
  final double phase;
  DaskayLivingBackgroundPainter({required this.styleIndex, required this.accent, this.isLight = false, required this.phase});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()..color = accent.withValues(alpha: isLight ? 0.12 : 0.18)..style = PaintingStyle.stroke..strokeWidth = 1.4;
    final glow = Paint()..shader = RadialGradient(colors: [accent.withValues(alpha: isLight ? 0.16 : 0.22), Colors.transparent]).createShader(Rect.fromCircle(center: Offset(size.width * (0.3 + 0.4 * sin(phase * 2 * pi)), size.height * 0.28), radius: size.width * 0.65));
    if (styleIndex == 7) return;
    canvas.drawRect(Offset.zero & size, glow);
    if (styleIndex == 2) {
      for (double x = 0; x < size.width; x += 48) canvas.drawLine(Offset(x, 0), Offset(x, size.height), p..color = accent.withValues(alpha: 0.06));
      for (double y = (phase * 48); y < size.height; y += 48) canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
    } else if (styleIndex == 3 || styleIndex == 6) {
      final rnd = Random(17);
      for (int i = 0; i < 26; i++) {
        final dx = rnd.nextDouble() * size.width;
        final dy = (rnd.nextDouble() * size.height + phase * 90) % size.height;
        canvas.drawCircle(Offset(dx, dy), 1.6, Paint()..color = accent.withValues(alpha: 0.35));
      }
    } else {
      final path = Path();
      for (double x = 0; x <= size.width; x += 12) {
        final y = size.height * 0.55 + sin((x / size.width * 2 * pi) + phase * 2 * pi) * 34;
        if (x == 0) path.moveTo(x, y); else path.lineTo(x, y);
      }
      canvas.drawPath(path, p);
    }
  }
  @override
  bool shouldRepaint(covariant DaskayLivingBackgroundPainter old) => old.phase != phase || old.styleIndex != styleIndex || old.accent != accent || old.isLight != isLight;
}

class LiquidGlassShatterPainter extends CustomPainter {
  final double progress;
  final Color accent;
  LiquidGlassShatterPainter({required this.progress, required this.accent});
  @override
  void paint(Canvas canvas, Size size) {
    if (progress <= 0 || progress >= 1) return;
    final alpha = (1.0 - progress).clamp(0.0, 1.0);
    final cx = size.width / 2;
    final cy = size.height / 2;
    final rnd = Random(99);
    for (int i = 0; i < 16; i++) {
      final angle = (i / 16.0) * 2 * pi;
      final dist = progress * size.width * (0.45 + rnd.nextDouble() * 0.35);
      final px = cx + cos(angle) * dist;
      final py = cy + sin(angle) * dist;
      final sz = (28 + rnd.nextDouble() * 24) * (1.0 - progress * 0.4);
      final shard = Path()
        ..moveTo(px, py - sz)
        ..lineTo(px + sz * 0.8, py + sz * 0.4)
        ..lineTo(px - sz * 0.7, py + sz * 0.6)
        ..close();
      canvas.drawPath(shard, Paint()..color = accent.withValues(alpha: 0.28 * alpha));
      canvas.drawPath(shard, Paint()..color = Colors.white.withValues(alpha: 0.55 * alpha)..style = PaintingStyle.stroke..strokeWidth = 1.2);
    }
  }
  @override
  bool shouldRepaint(covariant LiquidGlassShatterPainter old) => old.progress != progress;
}

class _WaveFillPainter extends CustomPainter {
  final double pct;
  final Color color;
  final double phase;
  _WaveFillPainter(this.pct, this.color, this.phase);
  @override
  void paint(Canvas canvas, Size size) {
    final fillY = size.height * (1.0 - pct.clamp(0.0, 1.0));
    final path = Path()..moveTo(0, size.height)..lineTo(0, fillY);
    for (double x = 0; x <= size.width; x += 6) {
      path.lineTo(x, fillY + sin((x * 0.14) + phase * 2 * pi) * 3.0);
    }
    path..lineTo(size.width, size.height)..close();
    canvas.drawPath(path, Paint()..color = color.withValues(alpha: 0.38));
  }
  @override
  bool shouldRepaint(covariant _WaveFillPainter old) => old.pct != pct || old.phase != phase || old.color != color;
}

class RewardsTab extends StatefulWidget {
  final Color topColor;
  final bool isLight;
  final int surfaceMaterial;
  final int totalMessages;
  final int totalWords;
  final int totalCalls;
  final bool isRu;
  final bool isOrigin;
  final List<String> unlockedBadges;
  final String activeBadge;
  final ValueChanged<String> onSelectActiveBadge;

  const RewardsTab({
    super.key,
    required this.topColor,
    this.isLight = false,
    this.surfaceMaterial = 0,
    required this.totalMessages,
    required this.totalWords,
    required this.totalCalls,
    required this.isRu,
    required this.isOrigin,
    required this.unlockedBadges,
    required this.activeBadge,
    required this.onSelectActiveBadge,
  });

  @override
  State<RewardsTab> createState() => _RewardsTabState();
}

class _RewardsTabState extends State<RewardsTab> with SingleTickerProviderStateMixin {
  late AnimationController _waveCtrl;
  @override
  void initState() {
    super.initState();
    _waveCtrl = AnimationController(vsync: this, duration: const Duration(seconds: 3))..repeat();
  }
  @override
  void dispose() {
    _waveCtrl.dispose();
    super.dispose();
  }
  double _progressFor(String id) {
    if (widget.unlockedBadges.contains(id)) return 1.0;
    if (id == 'first_word') return (widget.totalMessages / 5.0).clamp(0.0, 1.0);
    if (id == 'live_voice_10') return widget.totalMessages > 0 ? 0.5 : 0.15;
    if (id == 'night_listener') return 0.35;
    if (id == 'secret_vibe') return 0.25;
    if (id == 'word_master_70') return (widget.totalWords / 70.0).clamp(0.0, 1.0);
    if (id == 'celestial_architect') return (widget.totalWords / 300.0).clamp(0.0, 1.0);
    if (id == 'origin_creator') return widget.isOrigin ? 1.0 : 0.0;
    return 0.0;
  }

  @override
  Widget build(BuildContext context) {
    final txt = widget.isLight ? const Color(0xFF11131C) : Colors.white;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(widget.isRu ? 'Артефакты и Бейджи ✦' : 'Artifacts & Badges ✦', style: TextStyle(color: txt, fontSize: 20, fontWeight: FontWeight.bold)),
            if (widget.activeBadge.isNotEmpty)
              TextButton(
                onPressed: () => widget.onSelectActiveBadge(''),
                child: Text(widget.isRu ? 'Снять бейдж' : 'Unequip', style: TextStyle(color: widget.topColor, fontSize: 12)),
              ),
          ],
        ),
        const SizedBox(height: 10),
        ...daskayAllBadges.map((b) {
          final pct = _progressFor(b.id);
          final unlocked = widget.unlockedBadges.contains(b.id) || (b.id == 'origin_creator' && widget.isOrigin) || pct >= 1.0;
          final equipped = widget.activeBadge == b.id;
          return DaskayGlassBox(
            accent: b.color,
            isLight: widget.isLight,
            surfaceMaterial: widget.surfaceMaterial,
            glow: equipped,
            margin: const EdgeInsets.only(bottom: 10),
            child: Row(
              children: [
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(shape: BoxShape.circle, color: b.color.withValues(alpha: 0.16), border: Border.all(color: b.color)),
                  child: Center(child: Text(b.id == 'origin_creator' ? '❖' : '✦', style: TextStyle(color: b.color, fontSize: 20, fontWeight: FontWeight.bold))),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(widget.isRu ? b.titleRu : b.titleEn, style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 14)),
                      const SizedBox(height: 3),
                      Text(widget.isRu ? b.hintRu : b.hintEn, style: TextStyle(color: txt.withValues(alpha: 0.65), fontSize: 11, fontStyle: FontStyle.italic)),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: unlocked ? () => widget.onSelectActiveBadge(equipped ? '' : b.id) : null,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(14),
                    child: SizedBox(
                      width: 86,
                      height: 36,
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          Container(color: b.color.withValues(alpha: 0.12)),
                          AnimatedBuilder(
                            animation: _waveCtrl,
                            builder: (_, __) => CustomPaint(painter: _WaveFillPainter(pct, b.color, _waveCtrl.value)),
                          ),
                          Center(
                            child: Text(
                              equipped ? (widget.isRu ? 'Надет' : 'Equipped') : (unlocked ? (widget.isRu ? 'Получить' : 'Claim') : '${(pct * 100).round()}%'),
                              style: TextStyle(color: txt, fontSize: 11, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        }),
      ],
    );
  }
}
