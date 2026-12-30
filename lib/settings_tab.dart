import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'models.dart';
import 'stickers_rewards.dart';

class DaskayColorWheelPicker extends StatefulWidget {
  final Color currentColor;
  final ValueChanged<Color> onColorChanged;

  const DaskayColorWheelPicker({
    super.key,
    required this.currentColor,
    required this.onColorChanged,
  });

  @override
  State<DaskayColorWheelPicker> createState() => _DaskayColorWheelPickerState();
}

class _DaskayColorWheelPickerState extends State<DaskayColorWheelPicker> {
  late double _hue;
  late double _sat;
  late double _val;

  @override
  void initState() {
    super.initState();
    final hsv = HSVColor.fromColor(widget.currentColor);
    _hue = hsv.hue;
    _sat = hsv.saturation;
    _val = hsv.value;
  }

  @override
  void didUpdateWidget(covariant DaskayColorWheelPicker old) {
    super.didUpdateWidget(old);
    if (old.currentColor != widget.currentColor) {
      final hsv = HSVColor.fromColor(widget.currentColor);
      _hue = hsv.hue;
      _sat = hsv.saturation;
      _val = hsv.value;
    }
  }

  void _updateFromTouch(Offset localPos, double size) {
    final center = Offset(size / 2, size / 2);
    final dx = localPos.dx - center.dx;
    final dy = localPos.dy - center.dy;
    final maxR = size / 2 - 8;
    final dist = sqrt(dx * dx + dy * dy).clamp(0.0, maxR);
    final angle = (atan2(dy, dx) * 180 / pi + 360) % 360;
    setState(() {
      _hue = angle;
      _sat = (dist / maxR).clamp(0.0, 1.0);
    });
    widget.onColorChanged(HSVColor.fromAHSV(1.0, _hue, _sat, _val).toColor());
  }

  @override
  Widget build(BuildContext context) {
    const wheelSize = 168.0;
    final maxR = wheelSize / 2 - 8;
    final rad = _hue * pi / 180;
    final cursorOffset = Offset(
      wheelSize / 2 + cos(rad) * _sat * maxR,
      wheelSize / 2 + sin(rad) * _sat * maxR,
    );
    final activeColor = HSVColor.fromAHSV(1.0, _hue, _sat, _val).toColor();

    return Column(
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            GestureDetector(
              onPanDown: (d) => _updateFromTouch(d.localPosition, wheelSize),
              onPanUpdate: (d) => _updateFromTouch(d.localPosition, wheelSize),
              child: SizedBox(
                width: wheelSize,
                height: wheelSize,
                child: CustomPaint(
                  painter: _ColorWheelPainter(cursor: cursorOffset, selectedColor: activeColor),
                ),
              ),
            ),
            Column(
              children: [
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: activeColor,
                    border: Border.all(color: Colors.white, width: 2.2),
                    boxShadow: [BoxShadow(color: activeColor.withValues(alpha: 0.55), blurRadius: 16)],
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  '#${activeColor.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}',
                  style: const TextStyle(color: Colors.white70, fontSize: 11, fontWeight: FontWeight.bold),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            const Icon(Icons.brightness_low_rounded, color: Colors.white60, size: 16),
            Expanded(
              child: Slider(
                value: _val,
                min: 0.03,
                max: 1.0,
                activeColor: activeColor,
                onChanged: (v) {
                  setState(() => _val = v);
                  widget.onColorChanged(HSVColor.fromAHSV(1.0, _hue, _sat, _val).toColor());
                },
              ),
            ),
            const Icon(Icons.brightness_high_rounded, color: Colors.white, size: 16),
          ],
        ),
      ],
    );
  }
}

class _ColorWheelPainter extends CustomPainter {
  final Offset cursor;
  final Color selectedColor;

  _ColorWheelPainter({required this.cursor, required this.selectedColor});

  @override
  void paint(Canvas canvas, Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final radius = size.width / 2 - 8;
    final rect = Rect.fromCircle(center: center, radius: radius);

    final hueColors = List.generate(36, (i) => HSVColor.fromAHSV(1, i * 10.0, 1, 1).toColor())
      ..add(const Color(0xFFFF0000));

    canvas.drawCircle(
      center,
      radius,
      Paint()..shader = SweepGradient(colors: hueColors).createShader(rect),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..shader = const RadialGradient(
          colors: [Colors.white, Color(0x00FFFFFF)],
        ).createShader(rect),
    );
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = Colors.white.withValues(alpha: 0.35),
    );

    canvas.drawCircle(
      cursor,
      11,
      Paint()
        ..color = Colors.black.withValues(alpha: 0.45)
        ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4),
    );
    canvas.drawCircle(cursor, 9.5, Paint()..color = selectedColor);
    canvas.drawCircle(
      cursor,
      9.5,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.6
        ..color = Colors.white,
    );
  }

  @override
  bool shouldRepaint(covariant _ColorWheelPainter old) =>
      old.cursor != cursor || old.selectedColor != selectedColor;
}
class SettingsTab extends StatefulWidget {
  final Color bgColor;
  final Color enBubbleColor;
  final Color ruBubbleColor;
  final Color topColor;
  final Color textColor;
  final Color transColor;
  final int wallpaperStyle;
  final String? customWallpaperPath;
  final double wallpaperDim;
  final int surfaceMaterial;
  final double cardRadius;
  final double blurSigma;
  final double glassOpacity;
  final double borderWidth;
  final double rimStrength;
  final double glowStrength;
  final double shadowStrength;
  final bool breathingEnabled;
  final bool gyroEnabled;
  final bool autoZenScroll;
  final bool liveGhostPreview;
  final int transitionStyle;
  final int customAnimDurationMs;
  final int customAnimCurve;
  final double customSlideX;
  final double customSlideY;
  final double customZoomFrom;
  final double customTiltAngle;
  final int popupDurationMs;
  final double fontSize;
  final int fontStyleIndex;
  final double letterSpacing;
  final bool isRu;
  final bool autoCircadian;
  final bool highAccuracy;
  final bool biometricLock;
  final bool autoSpeak;
  final double speechRate;
  final double speechPitch;
  final void Function(Color bg, Color en, Color ru, Color top, Color txt, Color tr) onColorsChanged;
  final ValueChanged<int> onWallpaperStyleChanged;
  final ValueChanged<String?> onCustomWallpaperChanged;
  final ValueChanged<double> onWallpaperDimChanged;
  final ValueChanged<int> onSurfaceMaterialChanged;
  final void Function(double r, double blur, double op, double bw, double rim, double glow, double sh) onGlassPhysicsChanged;
  final ValueChanged<bool> onBreathingChanged;
  final ValueChanged<bool> onGyroChanged;
  final ValueChanged<bool> onAutoZenChanged;
  final ValueChanged<bool> onLiveGhostChanged;
  final ValueChanged<int> onTransitionChanged;
  final void Function(int dur, int curve, double sx, double sy, double zoom, double tilt, int popDur) onCustomAnimChanged;
  final void Function(double size, int styleIdx, double spacing) onTypographyChanged;
  final ValueChanged<DaskayThemePreset> onApplyThemePreset;
  final ValueChanged<bool> onToggleDayNight;
  final ValueChanged<bool> onCircadianChanged;
  final ValueChanged<bool> onLangChanged;
  final ValueChanged<bool> onAccuracyChanged;
  final ValueChanged<bool> onBiometricChanged;
  final ValueChanged<bool> onAutoSpeakChanged;
  final ValueChanged<double> onRateChanged;
  final ValueChanged<double> onPitchChanged;
  final VoidCallback onClearChat;

  const SettingsTab({
    super.key,
    required this.bgColor,
    required this.enBubbleColor,
    required this.ruBubbleColor,
    required this.topColor,
    required this.textColor,
    required this.transColor,
    required this.wallpaperStyle,
    required this.customWallpaperPath,
    required this.wallpaperDim,
    required this.surfaceMaterial,
    required this.cardRadius,
    required this.blurSigma,
    required this.glassOpacity,
    required this.borderWidth,
    required this.rimStrength,
    required this.glowStrength,
    required this.shadowStrength,
    required this.breathingEnabled,
    required this.gyroEnabled,
    required this.autoZenScroll,
    required this.liveGhostPreview,
    required this.transitionStyle,
    required this.customAnimDurationMs,
    required this.customAnimCurve,
    required this.customSlideX,
    required this.customSlideY,
    required this.customZoomFrom,
    required this.customTiltAngle,
    required this.popupDurationMs,
    required this.fontSize,
    required this.fontStyleIndex,
    required this.letterSpacing,
    required this.isRu,
    required this.autoCircadian,
    required this.highAccuracy,
    required this.biometricLock,
    required this.autoSpeak,
    required this.speechRate,
    required this.speechPitch,
    required this.onColorsChanged,
    required this.onWallpaperStyleChanged,
    required this.onCustomWallpaperChanged,
    required this.onWallpaperDimChanged,
    required this.onSurfaceMaterialChanged,
    required this.onGlassPhysicsChanged,
    required this.onBreathingChanged,
    required this.onGyroChanged,
    required this.onAutoZenChanged,
    required this.onLiveGhostChanged,
    required this.onTransitionChanged,
    required this.onCustomAnimChanged,
    required this.onTypographyChanged,
    required this.onApplyThemePreset,
    required this.onToggleDayNight,
    required this.onCircadianChanged,
    required this.onLangChanged,
    required this.onAccuracyChanged,
    required this.onBiometricChanged,
    required this.onAutoSpeakChanged,
    required this.onRateChanged,
    required this.onPitchChanged,
    required this.onClearChat,
  });

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  int _colorTarget = 0;

  Color get _selectedTargetColor {
    switch (_colorTarget) {
      case 1:
        return widget.ruBubbleColor;
      case 2:
        return widget.enBubbleColor;
      case 3:
        return widget.topColor;
      case 4:
        return widget.textColor;
      case 5:
        return widget.transColor;
      default:
        return widget.bgColor;
    }
  }

  void _applyColorToTarget(Color c) {
    widget.onColorsChanged(
      _colorTarget == 0 ? c : widget.bgColor,
      _colorTarget == 2 ? c : widget.enBubbleColor,
      _colorTarget == 1 ? c : widget.ruBubbleColor,
      _colorTarget == 3 ? c : widget.topColor,
      _colorTarget == 4 ? c : widget.textColor,
      _colorTarget == 5 ? c : widget.transColor,
    );
  }

  Future<void> _pickWallpaperFromGallery() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (f == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final saved = await File(f.path).copy('${dir.path}/wall_${DateTime.now().millisecondsSinceEpoch}.jpg');
    widget.onCustomWallpaperChanged(saved.path);
  }

  @override
  Widget build(BuildContext context) {
    final isLight = widget.bgColor.computeLuminance() > 0.45;
    final txt = isLight ? const Color(0xFF0F172A) : Colors.white;
    final accent = widget.topColor;
    final ru = widget.isRu;
    final wpNames = ru ? daskayWallpaperNamesRu : daskayWallpaperNamesEn;

    final targetNames = ru
        ? ['Фон', 'Мои облака', 'Собеседник', 'Акцент', 'Текст', 'Перевод']
        : ['Background', 'My Bubbles', 'Peer', 'Accent', 'Text', 'Translation'];

    return ListView(
      padding: const EdgeInsets.fromLTRB(18, 8, 18, 115),
      children: [
        DaskayGlassBox(
          accent: accent,
          isLight: isLight,
          surfaceMaterial: widget.surfaceMaterial,
          radius: widget.cardRadius,
          blurSigma: widget.blurSigma,
          glassOpacity: widget.glassOpacity,
          borderWidth: widget.borderWidth,
          rimStrength: widget.rimStrength,
          glowStrength: widget.glowStrength,
          shadowStrength: widget.shadowStrength,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(ru ? 'Живой предпросмотр' : 'Live Preview', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 15)),
                  DaskayButton(
                    accent: accent,
                    primary: false,
                    isLight: isLight,
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    onTap: () => widget.onToggleDayNight(!isLight),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        DaskayLiveSymbol(symbolType: isLight ? 'moon' : 'sun', size: 15),
                        const SizedBox(width: 6),
                        Text(isLight ? (ru ? 'Ночь' : 'Dark') : (ru ? 'День' : 'Day'), style: const TextStyle(fontSize: 11)),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: widget.enBubbleColor.withValues(alpha: 0.85),
                    borderRadius: BorderRadius.circular(widget.cardRadius * 0.8),
                    border: Border.all(color: Colors.white.withValues(alpha: 0.22), width: widget.borderWidth),
                  ),
                  child: Text(
                    ru ? 'Привет! Как тебе жидкое стекло?' : 'Hey! How is the liquid glass?',
                    style: TextStyle(color: widget.textColor, fontSize: widget.fontSize, letterSpacing: widget.letterSpacing),
                  ),
                ),
              ),
              const SizedBox(height: 8),
              Align(
                alignment: Alignment.centerRight,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                  decoration: BoxDecoration(
                    color: widget.ruBubbleColor.withValues(alpha: 0.88),
                    borderRadius: BorderRadius.circular(widget.cardRadius * 0.8),
                    border: Border.all(color: accent.withValues(alpha: 0.45), width: widget.borderWidth),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Text(
                        ru ? 'Выглядит монолитно и плавно!' : 'Looks solid and super smooth!',
                        style: TextStyle(color: widget.textColor, fontSize: widget.fontSize, letterSpacing: widget.letterSpacing),
                      ),
                      Text(
                        ru ? 'Looks solid and super smooth!' : 'Выглядит монолитно и плавно!',
                        style: TextStyle(color: widget.transColor, fontSize: widget.fontSize - 1.5),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DaskayGlassBox(
          accent: accent,
          isLight: isLight,
          surfaceMaterial: widget.surfaceMaterial,
          radius: widget.cardRadius,
          blurSigma: widget.blurSigma,
          glassOpacity: widget.glassOpacity,
          borderWidth: widget.borderWidth,
          rimStrength: widget.rimStrength,
          glowStrength: widget.glowStrength,
          shadowStrength: widget.shadowStrength,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ru ? '8 Авторских тем Daskay' : '8 Signature Daskay Themes', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 10),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: daskayBuiltInThemes.map((preset) => DaskayButton(
                  accent: preset.accent,
                  primary: false,
                  isLight: isLight,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                  onTap: () => widget.onApplyThemePreset(preset),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Container(
                        width: 11,
                        height: 11,
                        decoration: BoxDecoration(shape: BoxShape.circle, color: preset.accent, border: Border.all(color: Colors.white, width: 1)),
                      ),
                      const SizedBox(width: 6),
                      Text(ru ? preset.ruName : preset.name, style: const TextStyle(fontSize: 12)),
                    ],
                  ),
                )).toList(),
              ),
              const SizedBox(height: 16),
              Text(ru ? 'Цветовой круг (выберите зону)' : 'Color Wheel (Select Target)', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 14)),
              const SizedBox(height: 8),
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: List.generate(targetNames.length, (i) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: DaskayButton(
                      accent: accent,
                      primary: _colorTarget == i,
                      isLight: isLight,
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                      onTap: () => setState(() => _colorTarget = i),
                      child: Text(targetNames[i], style: const TextStyle(fontSize: 11)),
                    ),
                  )),
                ),
              ),
              const SizedBox(height: 12),
              DaskayColorWheelPicker(
                currentColor: _selectedTargetColor,
                onColorChanged: _applyColorToTarget,
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DaskayGlassBox(
          accent: accent,
          isLight: isLight,
          surfaceMaterial: widget.surfaceMaterial,
          radius: widget.cardRadius,
          blurSigma: widget.blurSigma,
          glassOpacity: widget.glassOpacity,
          borderWidth: widget.borderWidth,
          rimStrength: widget.rimStrength,
          glowStrength: widget.glowStrength,
          shadowStrength: widget.shadowStrength,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(ru ? 'Фон и 10 Живых обоев' : 'Background & 10 Live Wallpapers', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 15)),
                  DaskayButton(
                    ac                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(child: Text(ru ? 'Затемнение фото' : 'Photo Dimmer', style: TextStyle(color: txt.withValues(alpha: 0.8), fontSize: 12))),
                    DaskayButton(
                      accent: Colors.redAccent,
                      primary: false,
                      isLight: isLight,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      onTap: () => widget.onCustomWallpaperChanged(null),
                      child: Text(ru ? 'Убрать фото' : 'Remove', style: const TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
                Slider(
                  value: widget.wallpaperDim,
                  min: 0.0,
                  max: 0.85,
                  activeColor: accent,
                  onChanged: widget.onWallpaperDimChanged,
                ),
              ],
              const SizedBox(height: 8),
              Wrap(
                spacing: 7,
                runSpacing: 7,
                children: List.generate(wpNames.length, (i) => DaskayButton(
                  accent: accent,
                  primary: widget.wallpaperStyle == i && widget.customWallpaperPath == null,
                  isLight: isLight,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  onTap: () {
                    widget.onCustomWallpaperChanged(null);
                    widget.onWallpaperStyleChanged(i);
                  },
                  child: Text(wpNames[i], style: const TextStyle(fontSize: 11)),
                )),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
cent: accent,
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
                    onTap: _pickWallpaperFromGallery,
                    child: Text(ru ? 'Из галереи' : 'Gallery', style: const TextStyle(fontSize: 11)),
                  ),
                ],
              ),
              if (widget.customWallpaperPath != null && widget.customWallpaperPath!.isNotEmpty) ...[
        DaskayGlassBox(
          accent: accent,
          isLight: isLight,
          surfaceMaterial: widget.surfaceMaterial,
          radius: widget.cardRadius,
          blurSigma: widget.blurSigma,
          glassOpacity: widget.glassOpacity,
          borderWidth: widget.borderWidth,
          rimStrength: widget.rimStrength,
          glowStrength: widget.glowStrength,
          shadowStrength: widget.shadowStrength,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ru ? 'Физика жидкого стекла и Дыхание' : 'Liquid Glass Physics & Breathing', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 15)),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(ru ? 'Режим «Дыхание» (единый пульс)' : 'Breathing Mode (Living Pulse)', style: TextStyle(color: txt, fontSize: 13)),
                value: widget.breathingEnabled,
                activeThumbColor: accent,
                onChanged: widget.onBreathingChanged,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(ru ? 'Живой блик от наклона телефона' : 'Gyroscope Glass Specular', style: TextStyle(color: txt, fontSize: 13)),
                value: widget.gyroEnabled,
                activeThumbColor: accent,
                onChanged: widget.onGyroChanged,
              ),
              _physSlider(ru ? 'Сила размытия (Blur)' : 'Blur Sigma', widget.blurSigma, 0, 32, accent, txt,
                  (v) => widget.onGlassPhysicsChanged(widget.cardRadius, v, widget.glassOpacity, widget.borderWidth, widget.rimStrength, widget.glowStrength, widget.shadowStrength)),
              _physSlider(ru ? 'Плотность линзы' : 'Glass Opacity', widget.glassOpacity, 0.02, 0.55, accent, txt,
                  (v) => widget.onGlassPhysicsChanged(widget.cardRadius, widget.blurSigma, v, widget.borderWidth, widget.rimStrength, widget.glowStrength, widget.shadowStrength)),
              _physSlider(ru ? 'Толщина обводки' : 'Border Width', widget.borderWidth, 0.0, 3.0, accent, txt,
                  (v) => widget.onGlassPhysicsChanged(widget.cardRadius, widget.blurSigma, widget.glassOpacity, v, widget.rimStrength, widget.glowStrength, widget.shadowStrength)),
              _physSlider(ru ? 'Световая фаска (блик)' : 'Optical Rim', widget.rimStrength, 0.0, 1.8, accent, txt,
                  (v) => widget.onGlassPhysicsChanged(widget.cardRadius, widget.blurSigma, widget.glassOpacity, widget.borderWidth, v, widget.glowStrength, widget.shadowStrength)),
              _physSlider(ru ? 'Сияние контуров (Glow)' : 'Neon Glow', widget.glowStrength, 0.0, 0.85, accent, txt,
                  (v) => widget.onGlassPhysicsChanged(widget.cardRadius, widget.blurSigma, widget.glassOpacity, widget.borderWidth, widget.rimStrength, v, widget.shadowStrength)),
              _physSlider(ru ? 'Глубина тени' : 'Shadow Depth', widget.shadowStrength, 0.0, 1.8, accent, txt,
                  (v) => widget.onGlassPhysicsChanged(widget.cardRadius, widget.blurSigma, widget.glassOpacity, widget.borderWidth, widget.rimStrength, widget.glowStrength, v)),
              _physSlider(ru ? 'Скругление углов' : 'Corner Radius', widget.cardRadius, 6, 30, accent, txt,
                  (v) => widget.onGlassPhysicsChanged(v, widget.blurSigma, widget.glassOpacity, widget.borderWidth, widget.rimStrength, widget.glowStrength, widget.shadowStrength)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DaskayGlassBox(
          accent: accent,
          isLight: isLight,
          surfaceMaterial: widget.surfaceMaterial,
          radius: widget.cardRadius,
          blurSigma: widget.blurSigma,
          glassOpacity: widget.glassOpacity,
          borderWidth: widget.borderWidth,
          rimStrength: widget.rimStrength,
          glowStrength: widget.glowStrength,
          shadowStrength: widget.shadowStrength,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ru ? 'Текст и конструктор анимаций' : 'Typography & Motion Lab', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 15)),
              const SizedBox(height: 8),
              _physSlider(ru ? 'Размер шрифта' : 'Font Size', widget.fontSize, 12, 20, accent, txt,
                  (v) => widget.onTypographyChanged(v, widget.fontStyleIndex, widget.letterSpacing)),
              _physSlider(ru ? 'Интервал букв' : 'Letter Spacing', widget.letterSpacing, -0.3, 1.8, accent, txt,
                  (v) => widget.onTypographyChanged(widget.fontSize, widget.fontStyleIndex, v)),
              Wrap(
                spacing: 6,
                children: List.generate(4, (i) {
                  final labels = ru ? ['Обычный', 'Тонкий', 'Строгий', 'Моно'] : ['Clean', 'Light', 'Bold', 'Mono'];
                  return DaskayButton(
                    accent: accent,
                    primary: widget.fontStyleIndex == i,
                    isLight: isLight,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    onTap: () => widget.onTypographyChanged(widget.fontSize, i, widget.letterSpacing),
                    child: Text(labels[i], style: const TextStyle(fontSize: 11)),
                  );
                }),
              ),
              const SizedBox(height: 12),
              Text(ru ? 'Переходы и плашки' : 'Transitions & Popups', style: TextStyle(color: txt, fontWeight: FontWeight.w600, fontSize: 13)),
              const SizedBox(height: 6),
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: List.generate(5, (i) {
                  final modes = ru
                      ? ['Жидкий морф', 'Параллакс', '3D Призма', 'Шёлк', 'Своя']
                      : ['Liquid Morph', 'Parallax', '3D Prism', 'Silk', 'Custom'];
                  return DaskayButton(
                    accent: accent,
                    primary: widget.transitionStyle == i,
                    isLight: isLight,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    onTap: () => widget.onTransitionChanged(i),
                    child: Text(modes[i], style: const TextStyle(fontSize: 11)),
                  );
                }),
              ),
              if (widget.transitionStyle == 4) ...[
                const SizedBox(height: 8),
                _physSlider(ru ? 'Скорость перехода (мс)' : 'Transition Speed (ms)', widget.customAnimDurationMs.toDouble(), 150, 900, accent, txt,
                    (v) => widget.onCustomAnimChanged(v.round(), widget.customAnimCurve, widget.customSlideX, widget.customSlideY, widget.customZoomFrom, widget.customTiltAngle, widget.popupDurationMs)),
                _physSlider(ru ? 'Сдвиг по X' : 'Slide X', widget.customSlideX, -0.5, 0.5, accent, txt,
                    (v) => widget.onCustomAnimChanged(widget.customAnimDurationMs, widget.customAnimCurve, v, widget.customSlideY, widget.customZoomFrom, widget.customTiltAngle, widget.popupDurationMs)),
                _physSlider(ru ? 'Сдвиг по Y' : 'Slide Y', widget.customSlideY, -0.5, 0.5, accent, txt,
                    (v) => widget.onCustomAnimChanged(widget.customAnimDurationMs, widget.customAnimCurve, widget.customSlideX, v, widget.customZoomFrom, widget.customTiltAngle, widget.popupDurationMs)),
                _physSlider(ru ? 'Масштаб вылета' : 'Zoom Scale', widget.customZoomFrom, 0.75, 1.0, accent, txt,
                    (v) => widget.onCustomAnimChanged(widget.customAnimDurationMs, widget.customAnimCurve, widget.customSlideX, widget.customSlideY, v, widget.customTiltAngle, widget.popupDurationMs)),
                _physSlider(ru ? '3D-наклон' : '3D Tilt', widget.customTiltAngle, 0.0, 0.6, accent, txt,
                    (v) => widget.onCustomAnimChanged(widget.customAnimDurationMs, widget.customAnimCurve, widget.customSlideX, widget.customSlideY, widget.customZoomFrom, v, widget.popupDurationMs)),
              ],
              _physSlider(ru ? 'Плавность открытия окон (мс)' : 'Popup & Sheet Speed (ms)', widget.popupDurationMs.toDouble(), 200, 750, accent, txt,
                  (v) => widget.onCustomAnimChanged(widget.customAnimDurationMs, widget.customAnimCurve, widget.customSlideX, widget.customSlideY, widget.customZoomFrom, widget.customTiltAngle, v.round())),
            ],
          ),
        ),
        const SizedBox(height: 16),
        DaskayGlassBox(
          accent: accent,
          isLight: isLight,
          surfaceMaterial: widget.surfaceMaterial,
          radius: widget.cardRadius,
          blurSigma: widget.blurSigma,
          glassOpacity: widget.glassOpacity,
          borderWidth: widget.borderWidth,
          rimStrength: widget.rimStrength,
          glowStrength: widget.glowStrength,
          shadowStrength: widget.shadowStrength,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(ru ? 'Умные функции и перевод' : 'Smart Features & Translation', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 15)),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(ru ? 'Эхо перевода при наборе' : 'Live Ghost Translation Preview', style: TextStyle(color: txt, fontSize: 13)),
                value: widget.liveGhostPreview,
                activeThumbColor: accent,
                onChanged: widget.onLiveGhostChanged,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(ru ? 'Авто-скрытие панелей при скролле' : 'Auto-Zen Scroll Hide', style: TextStyle(color: txt, fontSize: 13)),
                value: widget.autoZenScroll,
                activeThumbColor: accent,
                onChanged: widget.onAutoZenChanged,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(ru ? 'Циркадная авто-тема (день/ночь)' : 'Circadian Auto Theme', style: TextStyle(color: txt, fontSize: 13)),
                value: widget.autoCircadian,
                activeThumbColor: accent,
                onChanged: widget.onCircadianChanged,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(ru ? 'Озвучивать перевод голосом' : 'Auto Voice Readout', style: TextStyle(color: txt, fontSize: 13)),
                value: widget.autoSpeak,
                activeThumbColor: accent,
                onChanged: widget.onAutoSpeakChanged,
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(ru ? 'Вход по отпечатку / FaceID' : 'Biometric App Lock', style: TextStyle(color: txt, fontSize: 13)),
                value: widget.biometricLock,
                activeThumbColor: accent,
                onChanged: widget.onBiometricChanged,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  DaskayButton(
                    accent: accent,
                    primary: false,
                    isLight: isLight,
                    onTap: () => widget.onLangChanged(!ru),
                    child: Text(ru ? 'Язык: Русский' : 'Language: English', style: const TextStyle(fontSize: 12)),
                  ),
                  const SizedBox(width: 10),
                  DaskayButton(
                    accent: Colors.redAccent,
                    primary: false,
                    isLight: isLight,
                    onTap: widget.onClearChat,
                    child: Text(ru ? 'Очистить чат' : 'Clear Chat', style: const TextStyle(fontSize: 12)),
                  ),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _physSlider(String label, double val, double min, double max, Color accent, Color txt, ValueChanged<double> onChanged) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 6),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(label, style: TextStyle(color: txt.withValues(alpha: 0.8), fontSize: 12)),
              Text(val.toStringAsFixed(val > 10 ? 0 : 2), style: TextStyle(color: accent, fontSize: 11, fontWeight: FontWeight.bold)),
            ],
          ),
        ),
        Slider(
          value: val.clamp(min, max),
          min: min,
          max: max,
          activeColor: accent,
          onChanged: onChanged,
        ),
      ],
    );
  }
}
