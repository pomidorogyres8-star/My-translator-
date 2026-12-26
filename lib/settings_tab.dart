import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:share_plus/share_plus.dart';
import 'models.dart';
import 'services.dart';
import 'stickers_rewards.dart';
import 'widgets_extra.dart';

class SettingsTab extends StatefulWidget {
  final Color bgColor;
  final Color enBubbleColor;
  final Color ruBubbleColor;
  final Color topColor;
  final Color textColor;
  final bool isLightTheme;
  final bool circadianAuto;
  final int surfaceMaterial;
  final int wallpaperStyle;
  final double cardRadius;
  final double borderWidth;
  final double glassOpacity;
  final int textStyleMode;
  final double fontSize;
  final bool highRefreshMode;
  final bool ghostMode;
  final bool simpleMode;
  final bool layoutEditMode;
  final bool isRu;
  final bool isOriginCreator;
  final String myName;
  final String myTag;
  final String myBio;
  final String myStatus;
  final String activeBadge;
  final String? avatarPath;
  final String? bannerPath;
  final int avatarPreset;
  final int avatarTint;
  final int frameStyle;
  final String appPin;
  final String decoyPin;
  final bool biometricEnabled;
  final double speechRate;
  final bool nightWhisper;
  final List<DaskayThemePreset> customThemes;
  final VoidCallback onToggleLightDark;
  final VoidCallback onToggleSimpleMode;
  final ValueChanged<bool> onToggleLayoutEdit;
  final ValueChanged<bool> onOriginUnlocked;
  final Function({
    Color? bg,
    Color? en,
    Color? ru,
    Color? top,
    Color? txt,
    bool? circadian,
    int? material,
    int? wall,
    double? radius,
    double? bWidth,
    double? gOpacity,
    int? tStyle,
    double? fSize,
    bool? highFps,
    bool? ghost,
    bool? ruLang,
    String? name,
    String? tag,
    String? bio,
    String? status,
    String? badge,
    String? avPath,
    String? bnPath,
    int? avPreset,
    int? avTint,
    int? fStyle,
    String? pin,
    String? dPin,
    bool? bioAuth,
    double? rate,
    bool? whisper,
  }) onUpdate;
  final VoidCallback onSaveCustomTheme;
  final VoidCallback onResetCustom;
  final VoidCallback onResetSettings;
  final VoidCallback onResetAll;

  const SettingsTab({
    super.key,
    required this.bgColor,
    required this.enBubbleColor,
    required this.ruBubbleColor,
    required this.topColor,
    required this.textColor,
    required this.isLightTheme,
    required this.circadianAuto,
    required this.surfaceMaterial,
    required this.wallpaperStyle,
    required this.cardRadius,
    required this.borderWidth,
    required this.glassOpacity,
    required this.textStyleMode,
    required this.fontSize,
    required this.highRefreshMode,
    required this.ghostMode,
    required this.simpleMode,
    required this.layoutEditMode,
    required this.isRu,
    required this.isOriginCreator,
    required this.myName,
    required this.myTag,
    required this.myBio,
    required this.myStatus,
    required this.activeBadge,
    required this.avatarPath,
    required this.bannerPath,
    required this.avatarPreset,
    required this.avatarTint,
    required this.frameStyle,
    required this.appPin,
    required this.decoyPin,
    required this.biometricEnabled,
    required this.speechRate,
    required this.nightWhisper,
    required this.customThemes,
    required this.onToggleLightDark,
    required this.onToggleSimpleMode,
    required this.onToggleLayoutEdit,
    required this.onOriginUnlocked,
    required this.onUpdate,
    required this.onSaveCustomTheme,
    required this.onResetCustom,
    required this.onResetSettings,
    required this.onResetAll,
  });

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}
class _SettingsTabState extends State<SettingsTab> {
  int _section = 0; // 0=Аккаунт, 1=Внешний вид, 2=Голос, 3=Данные, 4=Lab ◈
  bool _labUnlocked = false;
  int _secretTapCount = 0;
  late TextEditingController _nameCtrl;
  late TextEditingController _tagCtrl;
  late TextEditingController _bioCtrl;

  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.myName);
    _tagCtrl = TextEditingController(text: widget.myTag);
    _bioCtrl = TextEditingController(text: widget.myBio);
    if (widget.isOriginCreator) _labUnlocked = true;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _tagCtrl.dispose();
    _bioCtrl.dispose();
    super.dispose();
  }

  void _unlockLab() {
    HapticFeedback.mediumImpact();
    setState(() {
      _labUnlocked = true;
      _section = 4;
    });
  }

  void _promptOriginKey() {
    final keyCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF141322),
        title: const Text('ORIGIN ❖ Key', style: TextStyle(color: Colors.white, fontSize: 16)),
        content: TextField(
          controller: keyCtrl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(hintText: 'DSK-...', hintStyle: TextStyle(color: Colors.white38)),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: widget.topColor),
            onPressed: () {
              if (DaskayServices.verifyOriginCreatorKey(keyCtrl.text)) {
                Navigator.pop(ctx);
                widget.onOriginUnlocked(true);
                setState(() => _labUnlocked = true);
              }
            },
            child: const Text('Activate ❖'),
          ),
        ],
      ),
    );
  }

  Future<void> _pickBanner() async {
    final f = await ImagePicker().pickMedia();
    if (f != null) widget.onUpdate(bnPath: f.path);
  }

  Future<void> _pickAvatar() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (f != null) widget.onUpdate(avPath: f.path);
  }

  @override
  Widget build(BuildContext context) {
    final txt = widget.textColor;
    final sections = widget.isRu
        ? ['Аккаунт', 'Стиль и Темы', 'Голос', 'Данные', if (_labUnlocked) 'Lab ◈']
        : ['Account', 'Style & Themes', 'Voice', 'Data', if (_labUnlocked) 'Lab ◈'];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 115),
      children: [
        Stack(
          alignment: Alignment.bottomCenter,
          children: [
            DaskaySeamlessProfileBanner(mediaPath: widget.bannerPath, bgColor: widget.bgColor, accent: widget.topColor),
            Positioned(
              top: 10,
              right: 8,
              child: GestureDetector(
                onTap: _pickBanner,
                child: Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(shape: BoxShape.circle, color: Colors.black.withValues(alpha: 0.45), border: Border.all(color: Colors.white24)),
                  child: const Icon(Icons.photo_camera_outlined, color: Colors.white, size: 17),
                ),
              ),
            ),
            Positioned(
              top: 10,
              left: 8,
              child: GestureDetector(
                onTap: widget.onToggleLightDark,
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), color: Colors.black.withValues(alpha: 0.45), border: Border.all(color: Colors.white24)),
                  child: Text(widget.isLightTheme ? '☀ Светлая' : '☾ Тёмная', style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.bold)),
                ),
              ),
            ),
            Column(
              children: [
                GestureDetector(
                  onTap: _pickAvatar,
                  child: DaskayMascotAvatar(
                    filePath: widget.avatarPath,
                    presetIndex: widget.avatarPreset,
                    tintIndex: widget.avatarTint,
                    frameStyle: widget.frameStyle,
                    radius: 40,
                    accent: widget.topColor,
                    ghostMode: widget.ghostMode,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(widget.ghostMode ? 'Ghost ✦' : widget.myName, style: TextStyle(color: txt, fontSize: 18, fontWeight: FontWeight.bold)),
                    if (widget.activeBadge.isNotEmpty) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                        decoration: BoxDecoration(color: widget.topColor.withValues(alpha: 0.25), borderRadius: BorderRadius.circular(10), border: Border.all(color: widget.topColor)),
                        child: Text(widget.activeBadge == 'origin_creator' ? 'ORIGIN ❖' : '✦', style: TextStyle(color: txt, fontSize: 10, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ],
                ),
                Text('${widget.myTag} • ${widget.myStatus}', style: TextStyle(color: widget.topColor, fontSize: 12)),
                if (widget.myBio.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 3),
                    child: Text(widget.myBio, textAlign: TextAlign.center, style: TextStyle(color: txt.withValues(alpha: 0.7), fontSize: 12)),
                  ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 12),
        GestureDetector(
          onLongPress: _unlockLab,
          child: SizedBox(
            height: 36,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              itemCount: sections.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ChoiceChip(
                  label: Text(sections[i], style: const TextStyle(fontSize: 12)),
                  selected: _section == i,
                  onSelected: (_) => setState(() => _section = i),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 12),
        if (_section == 0) ...[
          DaskayGlassBox(
            accent: widget.topColor,
            isLight: widget.isLightTheme,
            surfaceMaterial: widget.surfaceMaterial,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.isRu ? 'Профиль и Описание' : 'Profile & Bio', style: TextStyle(color: txt, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                TextField(controller: _nameCtrl, style: TextStyle(color: txt), decoration: InputDecoration(labelText: widget.isRu ? 'Имя' : 'Name', isDense: true), onChanged: (v) => widget.onUpdate(name: v)),
                const SizedBox(height: 6),
                TextField(controller: _tagCtrl, style: TextStyle(color: txt), decoration: const InputDecoration(labelText: '@username', isDense: true), onChanged: (v) => widget.onUpdate(tag: DaskayServices.cleanTag(v))),
                const SizedBox(height: 6),
                TextField(controller: _bioCtrl, style: TextStyle(color: txt), decoration: InputDecoration(labelText: widget.isRu ? 'Описание профиля (Bio)' : 'Bio', isDense: true), onChanged: (v) => widget.onUpdate(bio: v)),
                const SizedBox(height: 10),
                Text(widget.isRu ? 'Узорчатая аватарка (8 стилей)' : 'Pattern Avatar (8 styles)', style: TextStyle(color: txt.withValues(alpha: 0.75), fontSize: 12)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: List.generate(8, (i) => ChoiceChip(
                    label: Text(daskayAvatarPatternNames[i], style: const TextStyle(fontSize: 10)),
                    selected: widget.avatarPreset == i,
                    onSelected: (_) => widget.onUpdate(avPreset: i, avPath: ''),
                  )),
                ),
                const SizedBox(height: 10),
                Text(widget.isRu ? 'Стиль обводки аватарки' : 'Avatar Frame', style: TextStyle(color: txt.withValues(alpha: 0.75), fontSize: 12)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: List.generate(6, (i) => ChoiceChip(
                    label: Text(daskayFrameNames[i], style: const TextStyle(fontSize: 10)),
                    selected: widget.frameStyle == i,
                    onSelected: (_) => widget.onUpdate(fStyle: i),
                  )),
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(widget.isRu ? 'Режим Призрака (Анонимность)' : 'Ghost Mode', style: TextStyle(color: txt)),
                    DaskayLiquidSwitch(value: widget.ghostMode, accent: widget.topColor, onChanged: (v) => widget.onUpdate(ghost: v)),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(widget.isRu ? 'Отпечаток пальца (Биометрия)' : 'Biometric Lock', style: TextStyle(color: txt)),
                    DaskayLiquidSwitch(value: widget.biometricEnabled, accent: widget.topColor, onChanged: (v) => widget.onUpdate(bioAuth: v)),
                  ],
                ),
              ],
            ),
          ),
        ],

        if (_section == 1) ...[
          DaskayGlassBox(
            accent: widget.topColor,
            isLight: widget.isLightTheme,
            surfaceMaterial: widget.surfaceMaterial,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(widget.isRu ? 'Живой ритм дня (8 фаз суток)' : 'Circadian Auto-Vibe (8 phases)', style: TextStyle(color: txt, fontSize: 13)),
                    DaskayLiquidSwitch(value: widget.circadianAuto, accent: widget.topColor, onChanged: (v) => widget.onUpdate(circadian: v)),
                  ],
                ),
                const SizedBox(height: 12),
                Text(widget.isRu ? 'Круг спектра акцента' : 'Accent Color Wheel', style: TextStyle(color: txt, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Center(
                  child: DaskayColorWheel(
                    current: widget.topColor,
                    onChanged: (c) => widget.onUpdate(top: c),
                  ),
                ),
                const SizedBox(height: 12),
                Text(widget.isRu ? 'Материал поверхности' : 'Surface Material', style: TextStyle(color: txt, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: List.generate(6, (i) => ChoiceChip(
                    label: Text(daskaySurfaceMaterialNames[i], style: const TextStyle(fontSize: 11)),
                    selected: widget.surfaceMaterial == i,
                    onSelected: (_) => widget.onUpdate(material: i),
                  )),
                ),
                const SizedBox(height: 12),
                Text(widget.isRu ? 'Готовые темы' : 'Theme Presets', style: TextStyle(color: txt, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: daskayBuiltInThemes.map((t) => ChoiceChip(
                    label: Text(t.name, style: const TextStyle(fontSize: 11)),
                    selected: widget.bgColor == t.bg && widget.topColor == t.accent,
                    onSelected: (_) => widget.onUpdate(bg: t.bg, en: t.enBubble, ru: t.ruBubble, top: t.accent, txt: t.text),
                  )).toList(),
                ),
                const SizedBox(height: 12),
                Text(widget.isRu ? 'Живой фон' : 'Living Wallpaper', style: TextStyle(color: txt, fontWeight: FontWeight.bold)),
                const SizedBox(height: 6),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: List.generate(8, (i) => ChoiceChip(
                    label: Text(daskayWallpaperNames[i], style: const TextStyle(fontSize: 11)),
                    selected: widget.wallpaperStyle == i,
                    onSelected: (_) => widget.onUpdate(wall: i),
                  )),
                ),
              ],
            ),
          ),
        ],

        if (_section == 2) ...[
          DaskayGlassBox(
            accent: widget.topColor,
            isLight: widget.isLightTheme,
            surfaceMaterial: widget.surfaceMaterial,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.isRu ? 'Скорость речи и озвучки' : 'Speech Rate', style: TextStyle(color: txt, fontWeight: FontWeight.bold)),
                Slider(value: widget.speechRate, min: 0.25, max: 0.95, activeColor: widget.topColor, onChanged: (v) => widget.onUpdate(rate: v)),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(widget.isRu ? 'Ночной шёпот' : 'Night Whisper', style: TextStyle(color: txt)),
                    DaskayLiquidSwitch(value: widget.nightWhisper, accent: widget.topColor, onChanged: (v) => widget.onUpdate(whisper: v)),
                  ],
                ),
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(widget.isRu ? 'Язык интерфейса (RU / EN)' : 'Interface Language', style: TextStyle(color: txt)),
                    DaskayLiquidSwitch(value: widget.isRu, accent: widget.topColor, onChanged: (v) => widget.onUpdate(ruLang: v)),
                  ],
                ),
              ],
            ),
          ),
        ],

        if (_section == 3) ...[
          DaskayGlassBox(
            accent: widget.topColor,
            isLight: widget.isLightTheme,
            surfaceMaterial: widget.surfaceMaterial,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.public_rounded, color: widget.topColor),
                  title: Text('DaskBrowser ✦', style: TextStyle(color: txt, fontWeight: FontWeight.bold)),
                  subtitle: Text(widget.isRu ? 'Встроенный браузер с режимом Shield' : 'In-app browser with Shield mode', style: TextStyle(color: txt.withValues(alpha: 0.6), fontSize: 11)),
                  onTap: () => openDaskBrowser(context, accent: widget.topColor, isRu: widget.isRu),
                ),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(Icons.shield_outlined, color: widget.topColor),
                  title: Text(widget.isRu ? 'Политика и Правила 16+' : 'Privacy & Rules 16+', style: TextStyle(color: txt, fontWeight: FontWeight.bold)),
                  onTap: () => showStrictPrivacyPolicyDialog(context, isRu: widget.isRu, accent: widget.topColor),
                ),
                const Divider(),
                Text(widget.isRu ? 'Управление сбросом' : 'Reset Controls', style: TextStyle(color: txt, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    OutlinedButton(onPressed: widget.onResetCustom, child: Text(widget.isRu ? 'Сброс кастомизации' : 'Reset Style', style: const TextStyle(fontSize: 11))),
                    OutlinedButton(onPressed: widget.onResetSettings, child: Text(widget.isRu ? 'Сброс настроек' : 'Reset Settings', style: const TextStyle(fontSize: 11))),
                    FilledButton(style: FilledButton.styleFrom(backgroundColor: Colors.redAccent), onPressed: widget.onResetAll, child: Text(widget.isRu ? 'Сбросить ВСЁ' : 'Reset ALL', style: const TextStyle(fontSize: 11))),
                  ],
                ),
              ],
            ),
          ),
        ],

        if (_section == 4 && _labUnlocked) ...[
          DaskayGlassBox(
            accent: widget.topColor,
            isLight: widget.isLightTheme,
            surfaceMaterial: widget.surfaceMaterial,
            glow: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Daskay Lab ◈', style: TextStyle(color: widget.topColor, fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(widget.isRu ? 'Транспортировка элементов экрана' : 'Free Element Layout', style: TextStyle(color: txt, fontSize: 13)),
                    DaskayLiquidSwitch(value: widget.layoutEditMode, accent: widget.topColor, onChanged: widget.onToggleLayoutEdit),
                  ],
                ),
                const SizedBox(height: 8),
                Text('${widget.isRu ? "Скругление карточек:" : "Card Radius:"} ${widget.cardRadius.round()}px', style: TextStyle(color: txt, fontSize: 12)),
                Slider(value: widget.cardRadius, min: 4, max: 32, activeColor: widget.topColor, onChanged: (v) => widget.onUpdate(radius: v)),
                Text('${widget.isRu ? "Толщина обводки:" : "Border Width:"} ${widget.borderWidth.toStringAsFixed(1)}px', style: TextStyle(color: txt, fontSize: 12)),
                Slider(value: widget.borderWidth, min: 0.4, max: 3.0, activeColor: widget.topColor, onChanged: (v) => widget.onUpdate(bWidth: v)),
                Text('${widget.isRu ? "Прозрачность стекла:" : "Glass Opacity:"} ${(widget.glassOpacity * 100).round()}%', style: TextStyle(color: txt, fontSize: 12)),
                Slider(value: widget.glassOpacity, min: 0.03, max: 0.40, activeColor: widget.topColor, onChanged: (v) => widget.onUpdate(gOpacity: v)),
                Text(widget.isRu ? 'Стиль шрифта' : 'Font Style', style: TextStyle(color: txt, fontSize: 12)),
                const SizedBox(height: 4),
                Wrap(
                  spacing: 6,
                  children: List.generate(3, (i) => ChoiceChip(
                    label: Text(['Sans', 'Wide', 'Italic'][i], style: const TextStyle(fontSize: 11)),
                    selected: widget.textStyleMode == i,
                    onSelected: (_) => widget.onUpdate(tStyle: i),
                  )),
                ),
                const SizedBox(height: 10),
                if (widget.isOriginCreator)
                  FilledButton(
                    style: FilledButton.styleFrom(backgroundColor: widget.topColor),
                    onPressed: () => widget.onUpdate(badge: widget.activeBadge == 'origin_creator' ? '' : 'origin_creator'),
                    child: Text(widget.activeBadge == 'origin_creator' ? 'Снять ORIGIN ❖' : 'Надеть ORIGIN ❖'),
                  )
                else
                  OutlinedButton(onPressed: _promptOriginKey, child: const Text('Ввести ключ автора ❖')),
              ],
            ),
          ),
        ],

        const SizedBox(height: 14),
        GestureDetector(
          onTap: () {
            _secretTapCount++;
            if (_secretTapCount >= 3) {
              _secretTapCount = 0;
              _unlockLab();
            }
          },
          child: Center(
            child: Column(
              children: [
                Text('Daskay • Global Version', style: TextStyle(color: txt.withValues(alpha: 0.55), fontSize: 12, fontWeight: FontWeight.bold)),
                const SizedBox(height: 2),
                Text('@DaskayGlobal • daskay.global@mail.ru', style: TextStyle(color: txt.withValues(alpha: 0.45), fontSize: 11)),
                TextButton(
                  onPressed: () => Share.share('Daskay Global • @DaskayGlobal'),
                  child: Text(widget.isRu ? 'Поделиться Daskay ✦' : 'Share Daskay ✦', style: TextStyle(color: widget.topColor, fontSize: 12)),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}
