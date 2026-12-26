import 'dart:io';
import 'dart:math';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';

// Универсальная стеклянная капсула Liquid Glass, адаптивная под любой цвет акцента
class DaskayGlassBox extends StatelessWidget {
  final Widget child;
  final Color accent;
  final double radius;
  final EdgeInsetsGeometry? padding;
  final EdgeInsetsGeometry? margin;
  final bool glow;
  final Color? fillOverride;

  const DaskayGlassBox({
    super.key,
    required this.child,
    required this.accent,
    this.radius = 22,
    this.padding,
    this.margin,
    this.glow = false,
    this.fillOverride,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: margin,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(radius),
        boxShadow: glow
            ? [
                BoxShadow(
                  color: accent.withValues(alpha: 0.35),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ]
            : [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.25),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 14, sigmaY: 14),
          child: Container(
            padding: padding,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(radius),
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [
                  (fillOverride ?? accent).withValues(alpha: glow ? 0.26 : 0.14),
                  const Color(0xFF14131F).withValues(alpha: 0.68),
                ],
              ),
              border: Border.all(
                color: glow ? accent.withValues(alpha: 0.85) : Colors.white.withValues(alpha: 0.14),
                width: glow ? 1.5 : 1.0,
              ),
            ),
            child: child,
          ),
        ),
      ),
    );
  }
}

// 5 встроенных живых фонов (0: Silk Smoke, 1: Aurora, 2: Cyber Grid, 3: Starlight, 4: Clean Glass)
class DaskayLivingBackgroundPainter extends CustomPainter {
  final int styleIndex;
  final Color accent;
  final double phase;

  DaskayLivingBackgroundPainter({
    required this.styleIndex,
    required this.accent,
    this.phase = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (styleIndex == 4) return;

    if (styleIndex == 0) {
      // Silk Smoke — дымчатые шёлковые волны и искры как на концептах
      for (int layer = 0; layer < 3; layer++) {
        final path = Path();
        final yBase = size.height * (0.22 + layer * 0.28);
        path.moveTo(0, yBase);
        for (double x = 0; x <= size.width; x += 24) {
          final wave = sin((x * 0.008) + phase * 2 * pi + layer * 1.4) * (46 + layer * 14);
          path.lineTo(x, yBase + wave);
        }
        path.lineTo(size.width, size.height);
        path.lineTo(0, size.height);
        path.close();

        final paint = Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              accent.withValues(alpha: 0.16 - layer * 0.03),
              Colors.transparent,
            ],
          ).createShader(Rect.fromLTWH(0, yBase - 60, size.width, size.height * 0.5));
        canvas.drawPath(path, paint);

        final stroke = Paint()
          ..color = accent.withValues(alpha: 0.22 - layer * 0.05)
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.6;
        final linePath = Path()..moveTo(0, yBase);
        for (double x = 0; x <= size.width; x += 24) {
          final wave = sin((x * 0.008) + phase * 2 * pi + layer * 1.4) * (46 + layer * 14);
          linePath.lineTo(x, yBase + wave);
        }
        canvas.drawPath(linePath, stroke);
      }

      final rnd = Random(99);
      final starPaint = Paint()..color = Colors.white.withValues(alpha: 0.35);
      for (int i = 0; i < 28; i++) {
        final sx = rnd.nextDouble() * size.width;
        final sy = rnd.nextDouble() * size.height;
        final r = 1.0 + (i % 3) * 0.8;
        canvas.drawCircle(Offset(sx, sy), r, starPaint);
      }
    } else if (styleIndex == 1) {
      // Aurora — северное сияние
      final rect = Rect.fromLTWH(0, 0, size.width, size.height * 0.65);
      final paint = Paint()
        ..shader = RadialGradient(
          center: Alignment(sin(phase * 2 * pi) * 0.4, -0.5),
          radius: 1.1,
          colors: [
            accent.withValues(alpha: 0.28),
            accent.withValues(alpha: 0.06),
            Colors.transparent,
          ],
        ).createShader(rect);
      canvas.drawRect(rect, paint);
    } else if (styleIndex == 2) {
      // Cyber Grid — неоновая сетка
      final p = Paint()
        ..color = accent.withValues(alpha: 0.11)
        ..strokeWidth = 1.0;
      const step = 44.0;
      for (double x = 0; x < size.width; x += step) {
        canvas.drawLine(Offset(x, 0), Offset(x, size.height), p);
      }
      for (double y = 0; y < size.height; y += step) {
        canvas.drawLine(Offset(0, y), Offset(size.width, y), p);
      }
    } else if (styleIndex == 3) {
      // Starlight — мерцающие звёзды
      final rnd = Random(77);
      for (int i = 0; i < 70; i++) {
        final twinkle = 0.15 + 0.35 * sin(phase * 2 * pi + i);
        final fill = Paint()..color = (i % 4 == 0 ? accent : Colors.white).withValues(alpha: twinkle.clamp(0.05, 0.6));
        canvas.drawCircle(
          Offset(rnd.nextDouble() * size.width, rnd.nextDouble() * size.height),
          1.0 + rnd.nextDouble() * 2.0,
          fill,
        );
      }
    }
  }

  @override
  bool shouldRepaint(covariant DaskayLivingBackgroundPainter old) =>
      old.styleIndex != styleIndex || old.accent != accent || old.phase != phase;
}

const List<String> daskayAvatarTintNames = [
  'Оригинал',
  'Неон-Акцент',
  'Ледяной Циан',
  'Серафим',
  'Золотой Нимб',
  'Изумруд',
  'Розовый Дым',
  'Полночь',
];

ColorFilter? getDaskayAvatarFilter(int tintIndex, [Color accent = const Color(0xFF9B6BFF)]) {
  switch (tintIndex) {
    case 1:
      return ColorFilter.mode(accent.withValues(alpha: 0.34), BlendMode.color);
    case 2:
      return ColorFilter.mode(Colors.cyanAccent.withValues(alpha: 0.32), BlendMode.color);
    case 3:
      return const ColorFilter.matrix([
        1.15, 0.05, 0.05, 0, 15,
        0.05, 1.15, 0.05, 0, 15,
        0.05, 0.05, 1.2, 0, 22,
        0, 0, 0, 1, 0,
      ]);
    case 4:
      return ColorFilter.mode(Colors.amberAccent.withValues(alpha: 0.30), BlendMode.color);
    case 5:
      return ColorFilter.mode(Colors.tealAccent.withValues(alpha: 0.32), BlendMode.color);
    case 6:
      return ColorFilter.mode(Colors.pinkAccent.withValues(alpha: 0.30), BlendMode.color);
    case 7:
      return const ColorFilter.matrix([
        0.4, 0.3, 0.3, 0, -10,
        0.2, 0.4, 0.4, 0, -5,
        0.2, 0.2, 0.7, 0, 15,
        0, 0, 0, 1, 0,
      ]);
    default:
      return null;
  }
}
const List<String> daskayFrameNames = [
  'Классика',
  'Двойной неон',
  'Пульсар',
  'Кристалл',
  'Крылья Серафима',
  'Celestial Aura (ELITE)',
];

// Аватарка Daskay с поддержкой GIF/фото, векторным резервом и 6 кастомными рамками
class DaskayMascotAvatar extends StatefulWidget {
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
    this.radius = 22,
    this.accent = const Color(0xFF9B6BFF),
    this.ghostMode = false,
  });

  @override
  State<DaskayMascotAvatar> createState() => _DaskayMascotAvatarState();
}

class _DaskayMascotAvatarState extends State<DaskayMascotAvatar> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 5))..repeat();
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Widget _vectorFallback(double size, Color ringCol) {
    final idx = widget.presetIndex % 6;
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: RadialGradient(
          colors: [
            ringCol.withValues(alpha: 0.55),
            const Color(0xFF11101D),
          ],
        ),
      ),
      child: Center(
        child: CustomPaint(
          size: Size(size * 0.62, size * 0.62),
          painter: _AvatarGlyphPainter(index: idx, color: widget.ghostMode ? Colors.white70 : Colors.white),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final size = widget.radius * 2;
    final isEliteFrame = widget.frameStyle == 5;
    final ringCol = widget.ghostMode
        ? const Color(0xFF94A3B8)
        : (isEliteFrame ? Colors.white : widget.accent);

    const presets = [
      'assets/stickers/pack_hoodie.png',
      'assets/stickers/pack_miku.png',
      'assets/stickers/pack_rock.png',
      'assets/stickers/pack_angel.png',
      'assets/stickers/avatar_moon.png',
      'assets/stickers/avatar_dark.png',
    ];

    Widget inner;
    if (widget.ghostMode) {
      inner = _vectorFallback(size, ringCol);
    } else if (widget.filePath != null && File(widget.filePath!).existsSync()) {
      inner = Image.file(
        File(widget.filePath!),
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _vectorFallback(size, ringCol),
      );
    } else {
      inner = Image.asset(
        presets[widget.presetIndex % presets.length],
        width: size,
        height: size,
        fit: BoxFit.cover,
        errorBuilder: (_, __, ___) => _vectorFallback(size, ringCol),
      );
    }

    final filter = widget.ghostMode ? null : getDaskayAvatarFilter(widget.tintIndex, widget.accent);
    if (filter != null) {
      inner = ColorFiltered(colorFilter: filter, child: inner);
    }

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, __) {
        final pulse = 0.5 + 0.5 * sin(_ctrl.value * 2 * pi);
        return SizedBox(
          width: size + (widget.frameStyle >= 4 ? 18 : 8),
          height: size + 8,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (widget.frameStyle == 4 || widget.frameStyle == 5)
                CustomPaint(
                  size: Size(size + 18, size + 8),
                  painter: _SeraphWingsPainter(
                    color: isEliteFrame ? Colors.white : ringCol,
                    pulse: pulse,
                  ),
                ),
              Container(
                width: size + 5,
                height: size + 5,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: ringCol.withValues(alpha: isEliteFrame ? 0.95 : (0.65 + pulse * 0.3)),
                    width: isEliteFrame ? 2.4 : 1.8,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: ringCol.withValues(alpha: isEliteFrame ? (0.55 + pulse * 0.35) : 0.35),
                      blurRadius: isEliteFrame ? (14 + pulse * 8) : 10,
                      spreadRadius: isEliteFrame ? 2 : 0,
                    ),
                  ],
                ),
                child: ClipOval(child: inner),
              ),
              if (widget.frameStyle == 1 || widget.frameStyle == 5)
                Transform.rotate(
                  angle: _ctrl.value * 2 * pi,
                  child: Container(
                    width: size + 7,
                    height: size + 7,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: (isEliteFrame ? Colors.white : ringCol).withValues(alpha: 0.45),
                        width: 1.2,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _AvatarGlyphPainter extends CustomPainter {
  final int index;
  final Color color;

  _AvatarGlyphPainter({required this.index, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0
      ..strokeCap = StrokeCap.round;

    final cx = size.width / 2;
    final cy = size.height / 2;
    if (index == 0 || index == 4) {
      // Полумесяц и звезда
      final path = Path()
        ..addArc(Rect.fromCircle(center: Offset(cx, cy), radius: size.width * 0.34), 0.6, 4.5);
      canvas.drawPath(path, p);
      canvas.drawCircle(Offset(cx + size.width * 0.16, cy - size.height * 0.14), 2.2, Paint()..color = color);
    } else if (index == 1 || index == 2) {
      // Звуковая волна Пульс
      final bars = [0.35, 0.75, 1.0, 0.65, 0.4];
      for (int i = 0; i < bars.length; i++) {
        final x = cx + (i - 2) * (size.width * 0.16);
        final h = size.height * 0.48 * bars[i];
        canvas.drawLine(Offset(x, cy - h / 2), Offset(x, cy + h / 2), p);
      }
    } else {
      // Четырёхлучевая искра Daskay ✦
      final r1 = size.width * 0.4;
      final r2 = size.width * 0.12;
      final path = Path()
        ..moveTo(cx, cy - r1)
        ..lineTo(cx + r2, cy - r2)
        ..lineTo(cx + r1, cy)
        ..lineTo(cx + r2, cy + r2)
        ..lineTo(cx, cy + r1)
        ..lineTo(cx - r2, cy + r2)
        ..lineTo(cx - r1, cy)
        ..lineTo(cx - r2, cy - r2)
        ..close();
      canvas.drawPath(path, p);
    }
  }

  @override
  bool shouldRepaint(covariant _AvatarGlyphPainter old) => old.index != index || old.color != color;
}

class _SeraphWingsPainter extends CustomPainter {
  final Color color;
  final double pulse;

  _SeraphWingsPainter({required this.color, required this.pulse});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color.withValues(alpha: 0.75 + pulse * 0.25)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6
      ..strokeCap = StrokeCap.round;

    final cy = size.height * 0.5;
    for (final dir in [-1.0, 1.0]) {
      final startX = size.width * 0.5 + dir * (size.width * 0.34);
      final wing = Path()
        ..moveTo(startX, cy)
        ..quadraticBezierTo(startX + dir * 10, cy - 12 - pulse * 2, startX + dir * 14, cy - 4)
        ..quadraticBezierTo(startX + dir * 8, cy + 4, startX, cy + 5);
      canvas.drawPath(wing, p);
    }
  }

  @override
  bool shouldRepaint(covariant _SeraphWingsPainter old) => old.color != color || old.pulse != pulse;
}

// Переделанный ИИ-ассистент Alter Daskay (кибер-инверсия ангелочка + вращающийся нимб + парение)
class AlterDaskayAvatar extends StatefulWidget {
  final double size;
  final Color accent;

  const AlterDaskayAvatar({super.key, this.size = 44, this.accent = const Color(0xFF9B6BFF)});

  @override
  State<AlterDaskayAvatar> createState() => _AlterDaskayAvatarState();
}

class _AlterDaskayAvatarState extends State<AlterDaskayAvatar> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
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
      builder: (_, __) {
        final floatY = sin(_ctrl.value * 2 * pi) * 3.0;
        return Transform.translate(
          offset: Offset(0, floatY),
          child: SizedBox(
            width: widget.size + 10,
            height: widget.size + 14,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Positioned(
                  top: 1,
                  child: Container(
                    width: widget.size * 0.65,
                    height: 6,
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: Colors.cyanAccent, width: 1.8),
                      boxShadow: [BoxShadow(color: Colors.cyanAccent.withValues(alpha: 0.7), blurRadius: 8)],
                    ),
                  ),
                ),
                Positioned(
                  bottom: 0,
                  child: Container(
                    width: widget.size,
                    height: widget.size,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      border: Border.all(color: widget.accent, width: 1.8),
                      boxShadow: [BoxShadow(color: widget.accent.withValues(alpha: 0.5), blurRadius: 12)],
                    ),
                    child: ClipOval(
                      child: ColorFiltered(
                        colorFilter: const ColorFilter.matrix([
                          -0.6, 0.2, 0.8, 0, 40,
                          0.2, -0.5, 0.9, 0, 50,
                          0.8, 0.7, -0.3, 0, 80,
                          0, 0, 0, 1, 0,
                        ]),
                        child: Image.asset(
                          'assets/stickers/pack_angel.png',
                          fit: BoxFit.cover,
                          errorBuilder: (_, __, ___) => Container(
                            color: const Color(0xFF141326),
                            child: const Center(
                              child: Text('✦', style: TextStyle(color: Colors.cyanAccent, fontSize: 22, fontWeight: FontWeight.bold)),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
enum DaskayRarity { common, rare, epic, elite, mythic }

class DaskayBadgeItem {
  final String id;
  final String titleRu;
  final String titleEn;
  final String taskRu;
  final String taskEn;
  final DaskayRarity rarity;
  final int target;

  const DaskayBadgeItem({
    required this.id,
    required this.titleRu,
    required this.titleEn,
    required this.taskRu,
    required this.taskEn,
    required this.rarity,
    required this.target,
  });
}

const List<DaskayBadgeItem> daskayAllBadges = [
  DaskayBadgeItem(
    id: 'first_word',
    titleRu: 'Первое слово',
    titleEn: 'First Word',
    taskRu: 'Переведи 5 фраз в чате',
    taskEn: 'Translate 5 phrases in chat',
    rarity: DaskayRarity.common,
    target: 5,
  ),
  DaskayBadgeItem(
    id: 'night_listener',
    titleRu: 'Ночной слушатель',
    titleEn: 'Night Listener',
    taskRu: 'Запусти трек в Daskay Chill',
    taskEn: 'Play a track in Daskay Chill',
    rarity: DaskayRarity.common,
    target: 1,
  ),
  DaskayBadgeItem(
    id: 'bedrott_vibe',
    titleRu: 'Вайб Андеграунда',
    titleEn: 'Underground Vibe',
    taskRu: 'Найди и послушай трек Bedrott или nightshade',
    taskEn: 'Search and play Bedrott or nightshade',
    rarity: DaskayRarity.rare,
    target: 1,
  ),
  DaskayBadgeItem(
    id: 'live_voice_10',
    titleRu: 'Голос без границ',
    titleEn: 'Borderless Voice',
    taskRu: 'Используй голосовой перевод 10 раз',
    taskEn: 'Use voice translation 10 times',
    rarity: DaskayRarity.rare,
    target: 10,
  ),
  DaskayBadgeItem(
    id: 'word_master_70',
    titleRu: 'Мастер 70 слов',
    titleEn: '70 Words Master',
    taskRu: 'Переведи 70 слов в Daskay',
    taskEn: 'Translate 70 words in Daskay',
    rarity: DaskayRarity.epic,
    target: 70,
  ),
  DaskayBadgeItem(
    id: 'party_host',
    titleRu: 'Душа Пати',
    titleEn: 'Party Host',
    taskRu: 'Проведи голосовой или видеозвонок в комнате',
    taskEn: 'Host a voice or video call in a room',
    rarity: DaskayRarity.epic,
    target: 1,
  ),
  DaskayBadgeItem(
    id: 'celestial_architect',
    titleRu: 'Архитектор Света',
    titleEn: 'Celestial Architect',
    taskRu: 'Переведи 300 слов (открывает сияющую рамку и тему Pure Pearl)',
    taskEn: 'Translate 300 words (unlocks Celestial Aura & Pure Pearl theme)',
    rarity: DaskayRarity.elite,
    target: 300,
  ),
  DaskayBadgeItem(
    id: 'supporter',
    titleRu: 'Supporter ✦',
    titleEn: 'Supporter ✦',
    taskRu: 'Поддержи канал @DaskayGlobal или поделись приложением',
    taskEn: 'Boost @DaskayGlobal or share Daskay with a friend',
    rarity: DaskayRarity.mythic,
    target: 1,
  ),
  DaskayBadgeItem(
    id: 'founder',
    titleRu: 'Founder ✦',
    titleEn: 'Founder ✦',
    taskRu: 'Эксклюзивный знак создателя Daskay Global',
    taskEn: 'Exclusive creator badge of Daskay Global',
    rarity: DaskayRarity.mythic,
    target: 1,
  ),
];

Color getBadgeRarityColor(DaskayRarity r, Color accent) {
  switch (r) {
    case DaskayRarity.common:
      return const Color(0xFF94A3B8);
    case DaskayRarity.rare:
      return const Color(0xFF38BDF8);
    case DaskayRarity.epic:
      return const Color(0xFFC084FC);
    case DaskayRarity.elite:
      return Colors.white; // Сияющий белый ELITE
    case DaskayRarity.mythic:
      return accent;
  }
}

String getBadgeRarityLabel(DaskayRarity r) {
  switch (r) {
    case DaskayRarity.common:
      return 'COMMON';
    case DaskayRarity.rare:
      return 'RARE';
    case DaskayRarity.epic:
      return 'EPIC';
    case DaskayRarity.elite:
      return 'ELITE ✦';
    case DaskayRarity.mythic:
      return 'MYTHIC ✦';
  }
}

class DaskayBadgePill extends StatelessWidget {
  final DaskayBadgeItem badge;
  final bool unlocked;
  final int currentProgress;
  final Color accent;
  final bool isRu;
  final VoidCallback? onTap;

  const DaskayBadgePill({
    super.key,
    required this.badge,
    required this.unlocked,
    required this.currentProgress,
    required this.accent,
    required this.isRu,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final col = getBadgeRarityColor(badge.rarity, accent);
    final isElite = badge.rarity == DaskayRarity.elite;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(18),
          gradient: LinearGradient(
            colors: unlocked
                ? [col.withValues(alpha: isElite ? 0.35 : 0.25), const Color(0xFF14131F).withValues(alpha: 0.85)]
                : [Colors.white.withValues(alpha: 0.04), const Color(0xFF111019).withValues(alpha: 0.8)],
          ),
          border: Border.all(
            color: unlocked ? col.withValues(alpha: isElite ? 0.95 : 0.75) : Colors.white12,
            width: isElite && unlocked ? 1.6 : 1.0,
          ),
          boxShadow: (unlocked && isElite)
              ? [BoxShadow(color: Colors.white.withValues(alpha: 0.45), blurRadius: 14, spreadRadius: 1)]
              : [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              unlocked ? Icons.auto_awesome : Icons.lock_outline,
              size: 16,
              color: unlocked ? col : Colors.white38,
            ),
            const SizedBox(width: 6),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  isRu ? badge.titleRu : badge.titleEn,
                  style: TextStyle(
                    color: unlocked ? Colors.white : Colors.white54,
                    fontWeight: FontWeight.bold,
                    fontSize: 12,
                  ),
                ),
                Text(
                  unlocked ? getBadgeRarityLabel(badge.rarity) : '${currentProgress.clamp(0, badge.target)} / ${badge.target}',
                  style: TextStyle(color: unlocked ? col : Colors.white38, fontSize: 9, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class DaskayStickerItem {
  final String id;
  final String packId;
  final String assetPath;
  final int frameIndex;
  final String titleRu;
  final String titleEn;
  final bool isPremium;

  const DaskayStickerItem({
    required this.id,
    required this.packId,
    required this.assetPath,
    required this.frameIndex,
    required this.titleRu,
    required this.titleEn,
    this.isPremium = false,
  });

  String get encodedExtra => '$assetPath|$frameIndex';
}

const List<DaskayStickerItem> daskayStickers = [
  DaskayStickerItem(id: 'ang_0', packId: 'angel', assetPath: 'assets/stickers/pack_angel.png', frameIndex: 0, titleRu: 'Держу кулачки', titleEn: 'Praying'),
  DaskayStickerItem(id: 'ang_1', packId: 'angel', assetPath: 'assets/stickers/pack_angel.png', frameIndex: 1, titleRu: 'Восторг', titleEn: 'Hyped'),
  DaskayStickerItem(id: 'ang_2', packId: 'angel', assetPath: 'assets/stickers/pack_angel.png', frameIndex: 2, titleRu: 'Хи-хи', titleEn: 'Giggle'),
  DaskayStickerItem(id: 'ang_3', packId: 'angel', assetPath: 'assets/stickers/pack_angel.png', frameIndex: 3, titleRu: 'Спать пора', titleEn: 'Sleepy'),
  DaskayStickerItem(id: 'hod_0', packId: 'hoodie', assetPath: 'assets/stickers/pack_hoodie.png', frameIndex: 0, titleRu: 'Удивление', titleEn: 'Shocked'),
  DaskayStickerItem(id: 'hod_1', packId: 'hoodie', assetPath: 'assets/stickers/pack_hoodie.png', frameIndex: 1, titleRu: 'Подозрительно', titleEn: 'Sus'),
  DaskayStickerItem(id: 'hod_2', packId: 'hoodie', assetPath: 'assets/stickers/pack_hoodie.png', frameIndex: 2, titleRu: 'На чилле', titleEn: 'Vibing'),
  DaskayStickerItem(id: 'mik_0', packId: 'miku', assetPath: 'assets/stickers/pack_miku.png', frameIndex: 0, titleRu: 'Обнимаю', titleEn: 'Hug'),
  DaskayStickerItem(id: 'mik_1', packId: 'miku', assetPath: 'assets/stickers/pack_miku.png', frameIndex: 1, titleRu: 'Круто!', titleEn: 'Awesome!'),
  DaskayStickerItem(id: 'rck_0', packId: 'rock', assetPath: 'assets/stickers/pack_rock.png', frameIndex: 0, titleRu: 'Рок-вайб', titleEn: 'Rock On', isPremium: true),
  DaskayStickerItem(id: 'rck_1', packId: 'rock', assetPath: 'assets/stickers/pack_rock.png', frameIndex: 1, titleRu: 'Supporter ✦', titleEn: 'Supporter ✦', isPremium: true),
];

class AnimatedDaskaySprite extends StatefulWidget {
  final String assetPath;
  final int frameIndex;
  final double size;

  const AnimatedDaskaySprite({super.key, required this.assetPath, required this.frameIndex, this.size = 110});

  factory AnimatedDaskaySprite.fromExtra(String? extra, {double size = 110}) {
    if (extra == null || !extra.contains('|')) {
      return AnimatedDaskaySprite(assetPath: 'assets/stickers/pack_angel.png', frameIndex: 0, size: size);
    }
    final p = extra.split('|');
    return AnimatedDaskaySprite(assetPath: p[0], frameIndex: int.tryParse(p[1]) ?? 0, size: size);
  }

  @override
  State<AnimatedDaskaySprite> createState() => _AnimatedDaskaySpriteState();
}

class _AnimatedDaskaySpriteState extends State<AnimatedDaskaySprite> with SingleTickerProviderStateMixin {
  late AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(milliseconds: 2200))..repeat(reverse: true);
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final row = widget.frameIndex ~/ 3;
    final col = widget.frameIndex % 3;
    final alignX = col == 0 ? -1.0 : (col == 1 ? 0.0 : 1.0);
    final alignY = row == 0 ? -1.0 : (row == 1 ? 0.0 : 1.0);

    return AnimatedBuilder(
      animation: _ctrl,
      builder: (_, child) {
        final dy = sin(_ctrl.value * pi) * 4.0;
        return Transform.translate(offset: Offset(0, -dy), child: child);
      },
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: SizedBox(
          width: widget.size,
          height: widget.size,
          child: FittedBox(
            fit: BoxFit.cover,
            alignment: Alignment(alignX, alignY),
            child: SizedBox(
              width: widget.size * 2.8,
              height: widget.size * 2.8,
              child: Image.asset(
                widget.assetPath,
                errorBuilder: (_, __, ___) => Container(
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: const Color(0xFF1A172B),
                    border: Border.all(color: Colors.purpleAccent.withValues(alpha: 0.6), width: 2),
                  ),
                  child: const Center(
                    child: Text('✦', style: TextStyle(color: Colors.white, fontSize: 64)),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class DaskayStickerCard extends StatelessWidget {
  final DaskayStickerItem item;
  final bool unlocked;
  final bool isRu;
  final double size;

  const DaskayStickerCard({
    super.key,
    required this.item,
    required this.unlocked,
    required this.isRu,
    this.size = 86,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Stack(
          alignment: Alignment.center,
          children: [
            Opacity(
              opacity: unlocked ? 1.0 : 0.35,
              child: AnimatedDaskaySprite(assetPath: item.assetPath, frameIndex: item.frameIndex, size: size),
            ),
            if (!unlocked)
              Container(
                padding: const EdgeInsets.all(6),
                decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
                child: const Icon(Icons.lock, color: Colors.white, size: 18),
              ),
          ],
        ),
        const SizedBox(height: 4),
        Text(
          isRu ? item.titleRu : item.titleEn,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: const TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class RewardsTab extends StatelessWidget {
  final Color topColor;
  final double cornerRadius;
  final int totalMessages;
  final int totalWords;
  final int totalCalls;
  final int totalFavorites;
  final bool isRu;
  final bool isSupporter;
  final bool isFounder;
  final List<String> ownedPacks;
  final List<String> unlockedBadges;
  final String activeBadge;
  final Function(String) onClaimPack;
  final Function(String) onSelectActiveBadge;
  final VoidCallback onUnlockSupporter;

  const RewardsTab({
    super.key,
    required this.topColor,
    required this.cornerRadius,
    required this.totalMessages,
    required this.totalWords,
    required this.totalCalls,
    required this.totalFavorites,
    required this.isRu,
    required this.isSupporter,
    required this.isFounder,
    required this.ownedPacks,
    required this.unlockedBadges,
    required this.activeBadge,
    required this.onClaimPack,
    required this.onSelectActiveBadge,
    required this.onUnlockSupporter,
  });

  int _progressFor(DaskayBadgeItem b) {
    switch (b.id) {
      case 'first_word':
      case 'live_voice_10':
        return totalMessages;
      case 'word_master_70':
      case 'celestial_architect':
        return totalWords;
      case 'party_host':
        return totalCalls;
      case 'supporter':
        return isSupporter ? 1 : 0;
      case 'founder':
        return isFounder ? 1 : 0;
      default:
        return unlockedBadges.contains(b.id) ? b.target : 0;
    }
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
      children: [
        // Карточка сообщества @DaskayGlobal с наградами за буст и распространение
        DaskayGlassBox(
          accent: topColor,
          glow: true,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.bolt_rounded, color: topColor, size: 22),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isRu ? 'Амбассадор Daskay Global' : 'Daskay Global Supporter',
                      style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                    ),
                  ),
                  if (isSupporter)
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: topColor, borderRadius: BorderRadius.circular(10)),
                      child: const Text('ACTIVE ✦', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                isRu
                    ? 'Поддержи развитие сообщества @DaskayGlobal или поделись приложением с другом — и получи мифический бейдж Supporter ✦ и стикерпак!'
                    : 'Boost @DaskayGlobal or share Daskay with a friend to unlock the Mythic Supporter ✦ badge and sticker pack!',
                style: const TextStyle(color: Colors.white70, fontSize: 12),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      style: FilledButton.styleFrom(backgroundColor: topColor),
                      onPressed: () async {
                        onUnlockSupporter();
                        await launchUrl(Uri.parse('https://t.me'), mode: LaunchMode.externalApplication);
                      },
                      icon: const Icon(Icons.rocket_launch_rounded, size: 16),
                      label: Text(isRu ? 'Boost Канала' : 'Boost Channel', style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: OutlinedButton.icon(
                      style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: BorderSide(color: topColor)),
                      onPressed: () {
                        onUnlockSupporter();
                        Share.share(isRu
                            ? 'Попробуй Daskay Global — мессенджер-переводчик нового поколения: https://t.me'
                            : 'Try Daskay Global — next-gen voice translator & messenger: https://t.me');
                      },
                      icon: const Icon(Icons.share_rounded, size: 16),
                      label: Text(isRu ? 'Поделиться' : 'Share App', style: const TextStyle(fontSize: 12)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(
          isRu ? 'Бейджики и задания (нажми чтобы закрепить)' : 'Badges & Quests (tap to equip)',
          style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: daskayAllBadges.map((b) {
            final prog = _progressFor(b);
            final unlocked = unlockedBadges.contains(b.id) || prog >= b.target;
            return DaskayBadgePill(
              badge: b,
              unlocked: unlocked,
              currentProgress: prog,
              accent: topColor,
              isRu: isRu,
              onTap: () {
                if (unlocked) {
                  onSelectActiveBadge(b.id);
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      duration: const Duration(seconds: 1),
                      content: Text(isRu ? 'Бейджик «${b.titleRu}» закреплён!' : 'Badge "${b.titleEn}" equipped!'),
                    ),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      duration: const Duration(seconds: 2),
                      content: Text(isRu ? 'Задание: ${b.taskRu}' : 'Quest: ${b.taskEn}'),
                    ),
                  );
                }
              },
            );
          }).toList(),
        ),
        const SizedBox(height: 18),
        Text(isRu ? 'Стикерпаки Daskay' : 'Daskay Sticker Packs', style: const TextStyle(color: Colors.white, fontSize: 15, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        DaskayGlassBox(
          accent: topColor,
          padding: const EdgeInsets.all(14),
          child: Wrap(
            spacing: 12,
            runSpacing: 12,
            alignment: WrapAlignment.center,
            children: daskayStickers.map((st) {
              final unlocked = !st.isPremium || isSupporter || totalMessages >= 15;
              return DaskayStickerCard(item: st, unlocked: unlocked, isRu: isRu, size: 78);
            }).toList(),
          ),
        ),
      ],
    );
  }
}
