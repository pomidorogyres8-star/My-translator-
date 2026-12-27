import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:local_auth/local_auth.dart';
import 'package:url_launcher/url_launcher.dart';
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
  final int transitionAnim;
  final int bubbleShape;
  final int avatarAlign; // 0: Центр, 1: Слева, 2: Справа
  final double cardRadius;
  final double borderWidth;
  final double glassOpacity;
  final int textStyleMode;
  final double fontSize;
  final bool ghostMode;
  final bool isRu;
  final bool isOriginCreator;
  final String myName;
  final String myTag;
  final String myBio;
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
  final int translationStyle;
  final String currentTrackTitle;
  final bool isPlayingMusic;
  final VoidCallback onToggleMusic;
  final VoidCallback onToggleLightDark;
  final VoidCallback onOpenLayoutStudio;
  final ValueChanged<bool> onOriginUnlocked;
  final Function({
    Color? bg, Color? en, Color? ru, Color? top, bool? circadian,
    int? material, int? wall, int? transAnim, int? bShape, int? avAlign,
    double? radius, double? bWidth, double? gOpacity, int? tStyle, double? fSize,
    bool? ghost, bool? ruLang, String? name, String? tag, String? bio,
    String? badge, String? avPath, String? bnPath, int? avPreset, int? avTint,
    int? fStyle, String? pin, String? dPin, bool? bioAuth, double? rate,
    bool? whisper, int? trStyle,
  }) onUpdate;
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
    required this.transitionAnim,
    required this.bubbleShape,
    required this.avatarAlign,
    required this.cardRadius,
    required this.borderWidth,
    required this.glassOpacity,
    required this.textStyleMode,
    required this.fontSize,
    required this.ghostMode,
    required this.isRu,
    required this.isOriginCreator,
    required this.myName,
    required this.myTag,
    required this.myBio,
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
    required this.translationStyle,
    required this.currentTrackTitle,
    required this.isPlayingMusic,
    required this.onToggleMusic,
    required this.onToggleLightDark,
    required this.onOpenLayoutStudio,
    required this.onOriginUnlocked,
    required this.onUpdate,
    required this.onResetAll,
  });

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  int _subSection = -1; // -1: Главная карточка профиля, 0: Аккаунт, 1: Кастомизация, 2: Настройки, 3: Стили, 4: Голоса, 5: Перевод, 6: Daskay Lab
  int _tapCount = 0;
  bool _devUnlocked = false;
  late TextEditingController _nameCtrl;
  late TextEditingController _tagCtrl;
  late TextEditingController _bioCtrl;
  final _keyCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _devUnlocked = widget.isOriginCreator;
    _nameCtrl = TextEditingController(text: widget.myName);
    _tagCtrl = TextEditingController(text: widget.myTag);
    _bioCtrl = TextEditingController(text: widget.myBio);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _tagCtrl.dispose();
    _bioCtrl.dispose();
    _keyCtrl.dispose();
    super.dispose();
  }

  void _openQuickAvatarSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF0E0D1B),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.isRu ? 'Аватарка и Рамка с крыльями' : 'Avatar & Winged Frames', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            Row(
              children: [
                DaskayButton(
                  accent: widget.topColor,
                  onTap: () async {
                    final f = await ImagePicker().pickImage(source: ImageSource.gallery);
                    if (f != null) widget.onUpdate(avPath: f.path);
                    if (ctx.mounted) Navigator.pop(ctx);
                  },
                  child: Text(widget.isRu ? 'Фото из галереи' : 'Gallery Photo', style: const TextStyle(fontSize: 12)),
                ),
                const SizedBox(width: 8),
                DaskayButton(
                  accent: widget.topColor,
                  primary: false,
                  onTap: () {
                    widget.onUpdate(avPath: '');
                    Navigator.pop(ctx);
                  },
                  child: Text(widget.isRu ? 'Узор Daskay' : 'Daskay Pattern', style: const TextStyle(fontSize: 12)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(widget.isRu ? 'Положение в профиле:' : 'Profile Position:', style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 6),
            Row(
              children: [
                (1, widget.isRu ? 'Слева' : 'Left'),
                (0, widget.isRu ? 'По центру' : 'Center'),
                (2, widget.isRu ? 'Справа' : 'Right'),
              ].map((pos) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: DaskayButton(
                  accent: widget.topColor,
                  primary: widget.avatarAlign == pos.$1,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  onTap: () => widget.onUpdate(avAlign: pos.$1),
                  child: Text(pos.$2, style: const TextStyle(fontSize: 11)),
                ),
              )).toList(),
            ),
            const SizedBox(height: 12),
            Text(widget.isRu ? 'Рамки и крылья:' : 'Frames & Wings:', style: const TextStyle(color: Colors.white70, fontSize: 12)),
            const SizedBox(height: 6),
            SizedBox(
              height: 36,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                itemCount: daskayFrameStyleNames.length,
                itemBuilder: (c, i) => Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: DaskayButton(
                    accent: widget.topColor,
                    primary: widget.frameStyle == i,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    onTap: () => widget.onUpdate(fStyle: i),
                    child: Text(daskayFrameStyleNames[i], style: const TextStyle(fontSize: 11)),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final txt = widget.textColor;
    if (_subSection != -1) {
      return _buildSubSectionView(txt);
    }

    final avatarWidget = GestureDetector(
      onTap: _openQuickAvatarSheet,
      child: DaskayMascotAvatar(
        presetIndex: widget.avatarPreset,
        tintIndex: widget.avatarTint,
        frameStyle: widget.frameStyle,
        radius: 38,
        accent: widget.topColor,
        imagePath: widget.avatarPath,
      ),
    );

    final nameAndTagColumn = Column(
      crossAxisAlignment: widget.avatarAlign == 0
          ? CrossAxisAlignment.center
          : (widget.avatarAlign == 1 ? CrossAxisAlignment.start : CrossAxisAlignment.end),
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(widget.myName, style: TextStyle(color: txt, fontSize: 20, fontWeight: FontWeight.bold)),
            if (widget.isOriginCreator) ...[
              const SizedBox(width: 6),
              DaskayLiveSymbol(symbolType: 'crystal', color: widget.topColor, size: 16),
            ],
          ],
        ),
        GestureDetector(
          onTap: () {
            _tapCount++;
            if (_tapCount >= 3) {
              _tapCount = 0;
              setState(() => _subSection = 6);
            }
          },
          child: Text(widget.myTag, style: TextStyle(color: widget.topColor, fontSize: 13, fontWeight: FontWeight.w600)),
        ),
      ],
    );

    final menuRows = [
      (0, Icons.person_outline_rounded, widget.isRu ? 'Аккаунт' : 'Account'),
      (1, Icons.palette_outlined, widget.isRu ? 'Кастомизация' : 'Customization'),
      (2, Icons.tune_rounded, widget.isRu ? 'Настройки' : 'Settings'),
      (3, Icons.layers_outlined, widget.isRu ? 'Стили' : 'Styles'),
      (4, Icons.graphic_eq_rounded, widget.isRu ? 'Голоса' : 'Voices'),
      (5, Icons.translate_rounded, widget.isRu ? 'Перевод' : 'Translation'),
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 108),
      children: [
        Stack(
          children: [
            SizedBox(
              height: 195,
              width: double.infinity,
              child: (widget.bannerPath != null && widget.bannerPath!.isNotEmpty && File(widget.bannerPath!).existsSync())
                  ? Image.file(File(widget.bannerPath!), fit: BoxFit.cover)
                  : Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                          colors: [
                            Color.lerp(widget.bgColor, widget.topColor, 0.42)!,
                            Color.lerp(widget.bgColor, const Color(0xFF1E1B4B), 0.5)!,
                          ],
                        ),
                      ),
                    ),
            ),
            Container(
              height: 196,
              width: double.infinity,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    widget.bgColor.withValues(alpha: 0.18),
                    Colors.transparent,
                    widget.bgColor.withValues(alpha: 0.78),
                    widget.bgColor,
                  ],
                  stops: const [0.0, 0.35, 0.78, 1.0],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
              child: Column(
                children: [
                  GestureDetector(
                    onTap: widget.onToggleMusic,
                    child: DaskayGlassBox(
                      accent: widget.topColor,
                      isLight: widget.isLightTheme,
                      surfaceMaterial: widget.surfaceMaterial,
                      radius: 20,
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
                      child: Row(
                        children: [
                          Icon(widget.isPlayingMusic ? Icons.pause_circle_filled_rounded : Icons.play_circle_fill_rounded, color: widget.topColor, size: 22),
                          const SizedBox(width: 8),
                          Expanded(
                            child: Text(widget.currentTrackTitle, maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(color: txt, fontSize: 12, fontWeight: FontWeight.w600)),
                          ),
                          GestureDetector(
                            onTap: () async {
                              final f = await ImagePicker().pickImage(source: ImageSource.gallery);
                              if (f != null) widget.onUpdate(bnPath: f.path);
                            },
                            child: Icon(Icons.wallpaper_rounded, color: txt.withValues(alpha: 0.55), size: 18),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  if (widget.avatarAlign == 0) ...[
                    avatarWidget,
                    const SizedBox(height: 8),
                    nameAndTagColumn,
                  ] else if (widget.avatarAlign == 1)
                    Row(children: [avatarWidget, const SizedBox(width: 14), Expanded(child: nameAndTagColumn)])
                  else
                    Row(children: [Expanded(child: nameAndTagColumn), const SizedBox(width: 14), avatarWidget]),
                ],
              ),
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 0),
          child: Column(
            children: [
              DaskayGlassBox(
                accent: widget.topColor,
                isLight: widget.isLightTheme,
                surfaceMaterial: widget.surfaceMaterial,
                radius: 16,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        widget.myBio.isEmpty ? (widget.isRu ? 'Описание профиля (нажмите «Аккаунт»)' : 'Profile Bio (tap Account)') : widget.myBio,
                        style: TextStyle(color: txt.withValues(alpha: widget.myBio.isEmpty ? 0.45 : 0.88), fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              DaskayGlassBox(
                accent: widget.topColor,
                isLight: widget.isLightTheme,
                surfaceMaterial: widget.surfaceMaterial,
                radius: 26,
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  children: List.generate(menuRows.length, (i) {
                    final r = menuRows[i];
                    return Column(
                      children: [
                        ListTile(
                          leading: Icon(r.$2, color: widget.topColor, size: 21),
                          title: Text(r.$3, style: TextStyle(color: txt, fontSize: 15, fontWeight: FontWeight.w600)),
                          trailing: Icon(Icons.chevron_right_rounded, color: txt.withValues(alpha: 0.4)),
                          onTap: () => setState(() => _subSection = r.$1),
                        ),
                        if (i < menuRows.length - 1)
                          Divider(height: 1, indent: 52, endIndent: 16, color: txt.withValues(alpha: 0.08)),
                      ],
                    );
                  }),
                ),
              ),
              const SizedBox(height: 14),
              DaskayGlassBox(
                accent: widget.topColor,
                isLight: widget.isLightTheme,
                surfaceMaterial: widget.surfaceMaterial,
                radius: 20,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        DaskayLiveSymbol(symbolType: 'star', color: widget.topColor, size: 18),
                        const SizedBox(width: 8),
                        Text('Daskay Boost', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 14)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    GestureDetector(
                      onTap: () {
                        Clipboard.setData(const ClipboardData(text: 'daskay.global@mail.ru'));
                        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.isRu ? 'Почта скопирована' : 'Email copied')));
                      },
                      child: Text('daskay.global@mail.ru', style: TextStyle(color: txt.withValues(alpha: 0.72), fontSize: 12)),
                    ),
                    const SizedBox(height: 6),
                    GestureDetector(
                      onTap: () async {
                        final tgApp = Uri.parse('tg://resolve?domain=DaskayGlobal');
                        final tgWeb = Uri.parse('https://t.me');
                        if (await canLaunchUrl(tgApp)) {
                          await launchUrl(tgApp, mode: LaunchMode.externalApplication);
                        } else {
                          await launchUrl(tgWeb, mode: LaunchMode.externalApplication);
                        }
                      },
                      child: Text(
                        'ТГ: @DaskayGlobal',
                        style: TextStyle(color: widget.topColor, fontSize: 13, fontWeight: FontWeight.bold, decoration: TextDecoration.underline),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildSubSectionView(Color txt) {
    final titles = [
      widget.isRu ? 'Аккаунт' : 'Account',
      widget.isRu ? 'Кастомизация' : 'Customization',
      widget.isRu ? 'Настройки' : 'Settings',
      widget.isRu ? 'Стили' : 'Styles',
      widget.isRu ? 'Голоса' : 'Voices',
      widget.isRu ? 'Перевод' : 'Translation',
      'Daskay Lab',
    ];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 108),
      children: [
        Row(
          children: [
            IconButton(
              icon: Icon(Icons.arrow_back_ios_new_rounded, color: txt, size: 19),
              onPressed: () => setState(() => _subSection = -1),
            ),
            Text(titles[_subSection], style: TextStyle(color: txt, fontSize: 19, fontWeight: FontWeight.bold)),
          ],
        ),
        const SizedBox(height: 8),
        if (_subSection == 0) ...[
          DaskayGlassBox(
            accent: widget.topColor,
            isLight: widget.isLightTheme,
            surfaceMaterial: widget.surfaceMaterial,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextField(
                  controller: _nameCtrl,
                  style: TextStyle(color: txt),
                  decoration: InputDecoration(labelText: widget.isRu ? 'Ваше имя' : 'Display Name', labelStyle: TextStyle(color: txt.withValues(alpha: 0.6))),
                  onChanged: (v) => widget.onUpdate(name: v),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _tagCtrl,
                  style: TextStyle(color: txt),
                  decoration: const InputDecoration(labelText: '@username', labelStyle: TextStyle(color: Colors.white60)),
                  onChanged: (v) => widget.onUpdate(tag: DaskayServices.cleanTag(v)),
                ),
                const SizedBox(height: 8),
                TextField(
                  controller: _bioCtrl,
                  maxLength: 120,
                  style: TextStyle(color: txt),
                  decoration: InputDecoration(labelText: widget.isRu ? 'Описание профиля (до 120 символов)' : 'Bio (max 120 chars)', labelStyle: TextStyle(color: txt.withValues(alpha: 0.6))),
                  onChanged: (v) => widget.onUpdate(bio: v),
                ),
                const SizedBox(height: 8),
                DaskayButton(
                  accent: widget.topColor,
                  onTap: _openQuickAvatarSheet,
                  child: Center(child: Text(widget.isRu ? 'Настроить аватарку, положение и крылья' : 'Configure Avatar, Position & Wings')),
                ),
              ],
            ),
          ),
        ] else if (_subSection == 1) ...[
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
                    Text(widget.isRu ? 'Светлая / Тёмная тема' : 'Light / Dark Mode', style: TextStyle(color: txt, fontWeight: FontWeight.w600)),
                    DaskayButton(
                      accent: widget.topColor,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                      onTap: widget.onToggleLightDark,
                      child: Text(widget.isLightTheme ? (widget.isRu ? 'Светлая' : 'Light') : (widget.isRu ? 'Тёмная' : 'Dark'), style: const TextStyle(fontSize: 11)),
                    ),
                  ],
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(widget.isRu ? 'Живой ритм дня (8 фаз суток)' : 'Circadian Auto Rhythm', style: TextStyle(color: txt, fontSize: 13)),
                  value: widget.circadianAuto,
                  activeThumbColor: widget.topColor,
                  onChanged: (v) => widget.onUpdate(circadian: v),
                ),
                const SizedBox(height: 8),
                Center(
                  child: DaskayColorWheel(
                    current: widget.topColor,
                    onChanged: (c) => widget.onUpdate(top: c),
                  ),
                ),
                const SizedBox(height: 12),
                Text(widget.isRu ? '16 готовых тем (включая минимализм TG):' : '16 Built-in Themes:', style: TextStyle(color: txt.withValues(alpha: 0.7), fontSize: 12)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: daskayBuiltInThemes.map((th) => DaskayButton(
                    accent: th.accent,
                    primary: widget.bgColor == th.bg,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                    onTap: () => widget.onUpdate(bg: th.bg, en: th.enBubble, ru: th.ruBubble, top: th.accent, circadian: false),
                    child: Text(th.name, style: const TextStyle(fontSize: 11)),
                  )).toList(),
                ),
              ],
            ),
          ),
        ] else if (_subSection == 2) ...[
          DaskayGlassBox(
            accent: widget.topColor,
            isLight: widget.isLightTheme,
            surfaceMaterial: widget.surfaceMaterial,
            child: Column(
              children: [
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(widget.isRu ? 'Язык интерфейса' : 'Interface Language', style: TextStyle(color: txt, fontWeight: FontWeight.w600)),
                  trailing: DaskayButton(
                    accent: widget.topColor,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                    onTap: () => widget.onUpdate(ruLang: !widget.isRu),
                    child: Text(widget.isRu ? 'Русский' : 'English', style: const TextStyle(fontSize: 12)),
                  ),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(widget.isRu ? 'Режим Призрака (скрыть статус)' : 'Ghost Mode', style: TextStyle(color: txt, fontSize: 13)),
                  value: widget.ghostMode,
                  activeThumbColor: widget.topColor,
                  onChanged: (v) => widget.onUpdate(ghost: v),
                ),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(widget.isRu ? 'Вход по отпечатку / Face ID' : 'Biometric Unlock', style: TextStyle(color: txt, fontSize: 13)),
                  value: widget.biometricEnabled,
                  activeThumbColor: widget.topColor,
                  onChanged: (v) async {
                    if (v) {
                      final auth = LocalAuthentication();
                      final ok = await auth.authenticate(localizedReason: 'Daskay Security');
                      if (ok) widget.onUpdate(bioAuth: true);
                    } else {
                      widget.onUpdate(bioAuth: false);
                    }
                  },
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(
                      child: DaskayButton(
                        accent: widget.topColor,
                        primary: false,
                        onTap: () => openDaskBrowser(context, accent: widget.topColor, isRu: widget.isRu),
                        child: const Center(child: Text('DaskBrowser', style: TextStyle(fontSize: 12))),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DaskayButton(
                        accent: widget.topColor,
                        primary: false,
                        onTap: () => showStrictPrivacyPolicyDialog(context, isRu: widget.isRu, accent: widget.topColor),
                        child: Center(child: Text(widget.isRu ? 'Правила 16+' : 'Rules 16+', style: const TextStyle(fontSize: 12))),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: DaskayButton(
                    accent: widget.topColor,
                    primary: false,
                    onTap: () => setState(() => _subSection = 6),
                    child: Center(child: Text(widget.isRu ? 'Режим разработчика (Daskay Lab)' : 'Developer Mode (Daskay Lab)', style: const TextStyle(fontSize: 12))),
                  ),
                ),
                const SizedBox(height: 8),
                SizedBox(
                  width: double.infinity,
                  child: DaskayButton(
                    accent: Colors.redAccent,
                    onTap: widget.onResetAll,
                    child: Center(child: Text(widget.isRu ? 'Выйти из аккаунта' : 'Log Out', style: const TextStyle(fontSize: 12))),
                  ),
                ),
              ],
            ),
          ),
        ] else if (_subSection == 3) ...[
          DaskayGlassBox(
            accent: widget.topColor,
            isLight: widget.isLightTheme,
            surfaceMaterial: widget.surfaceMaterial,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.isRu ? '6 материалов интерфейса:' : '6 Surface Materials:', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    (0, widget.isRu ? 'Жидкое стекло 3D' : 'Liquid Glass 3D'),
                    (1, widget.isRu ? 'Кибер-неон' : 'Cyber Neon'),
                    (2, widget.isRu ? 'Матовый карбон' : 'Carbon Matte'),
                    (3, widget.isRu ? 'Хром-глянец' : 'Chrome Gloss'),
                    (4, widget.isRu ? 'Объёмный 3D' : 'Soft 3D'),
                    (5, widget.isRu ? 'Чистый контур' : 'Minimal Wire'),
                  ].map((m) => DaskayButton(
                    accent: widget.topColor,
                    primary: widget.surfaceMaterial == m.$1,
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    onTap: () => widget.onUpdate(material: m.$1),
                    child: Text(m.$2, style: const TextStyle(fontSize: 11)),
                  )).toList(),
                ),
                const SizedBox(height: 14),
                Text(widget.isRu ? 'Анимация перелистывания экранов:' : 'Page Transition Animation:', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    (0, widget.isRu ? 'Жидкий сдвиг' : 'Liquid Slide'),
                    (1, widget.isRu ? 'Глубокий зум' : 'Depth Zoom'),
                    (2, widget.isRu ? '3D-разворот' : '3D Flip'),
                    (3, widget.isRu ? 'Мягкий неон' : 'Silk Fade'),
                  ].map((a) => DaskayButton(
                    accent: widget.topColor,
                    primary: widget.transitionAnim == a.$1,
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    onTap: () => widget.onUpdate(transAnim: a.$1),
                    child: Text(a.$2, style: const TextStyle(fontSize: 11)),
                  )).toList(),
                ),
                const SizedBox(height: 14),
                Text(widget.isRu ? 'Форма облаков сообщений:' : 'Message Bubble Shape:', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 14)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    (0, widget.isRu ? 'Классика' : 'Classic'),
                    (1, widget.isRu ? 'Капсула' : 'Capsule'),
                    (2, widget.isRu ? 'Острый неон' : 'Sharp Neon'),
                  ].map((b) => DaskayButton(
                    accent: widget.topColor,
                    primary: widget.bubbleShape == b.$1,
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    onTap: () => widget.onUpdate(bShape: b.$1),
                    child: Text(b.$2, style: const TextStyle(fontSize: 11)),
                  )).toList(),
                ),
              ],
            ),
          ),
        ] else if (_subSection == 4) ...[
          DaskayGlassBox(
            accent: widget.topColor,
            isLight: widget.isLightTheme,
            surfaceMaterial: widget.surfaceMaterial,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${widget.isRu ? 'Скорость речи' : 'Speech Speed'}: ${widget.speechRate.toStringAsFixed(2)}x', style: TextStyle(color: txt, fontWeight: FontWeight.bold)),
                Slider(value: widget.speechRate, min: 0.25, max: 0.95, activeColor: widget.topColor, onChanged: (v) => widget.onUpdate(rate: v)),
                SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(widget.isRu ? 'Ночной шёпот (мягкий тихий голос)' : 'Night Whisper Voice', style: TextStyle(color: txt, fontSize: 13)),
                  value: widget.nightWhisper,
                  activeThumbColor: widget.topColor,
                  onChanged: (v) => widget.onUpdate(whisper: v),
                ),
              ],
            ),
          ),
        ] else if (_subSection == 5) ...[
          DaskayGlassBox(
            accent: widget.topColor,
            isLight: widget.isLightTheme,
            surfaceMaterial: widget.surfaceMaterial,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.isRu ? 'Режим перевода сообщений:' : 'Translation Tone:', style: TextStyle(color: txt, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: [
                    (0, widget.isRu ? 'Повседневный' : 'Everyday'),
                    (1, widget.isRu ? 'Разговорный сленг' : 'Street Slang'),
                    (2, widget.isRu ? 'Деловой стиль' : 'Formal'),
                  ].map((s) => DaskayButton(
                    accent: widget.topColor,
                    primary: widget.translationStyle == s.$1,
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    onTap: () => widget.onUpdate(trStyle: s.$1),
                    child: Text(s.$2, style: const TextStyle(fontSize: 11)),
                  )).toList(),
                ),
              ],
            ),
          ),
        ] else if (_subSection == 6) ...[
          DaskayGlassBox(
            accent: widget.topColor,
            isLight: widget.isLightTheme,
            surfaceMaterial: widget.surfaceMaterial,
            glow: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    DaskayLiveSymbol(symbolType: 'crystal', color: widget.topColor, size: 22),
                    const SizedBox(width: 8),
                    Text('Daskay Lab • 120 FPS Engine', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 15)),
                  ],
                ),
                const SizedBox(height: 10),
                if (!_devUnlocked) ...[
                  TextField(
                    controller: _keyCtrl,
                    style: TextStyle(color: txt, fontSize: 13),
                    decoration: InputDecoration(
                      hintText: widget.isRu ? 'Введите ключ Создателя...' : 'Enter Creator Key...',
                      hintStyle: TextStyle(color: txt.withValues(alpha: 0.4)),
                    ),
                  ),
                  const SizedBox(height: 8),
                  DaskayButton(
                    accent: widget.topColor,
                    onTap: () {
                      if (DaskayServices.verifyOriginCreatorKey(_keyCtrl.text)) {
                        setState(() => _devUnlocked = true);
                        widget.onOriginUnlocked(true);
                      }
                    },
                    child: Center(child: Text(widget.isRu ? 'Активировать доступ' : 'Activate Lab')),
                  ),
                ] else ...[
                  DaskayButton(
                    accent: widget.topColor,
                    onTap: widget.onOpenLayoutStudio,
                    child: Center(child: Text(widget.isRu ? 'Открыть конструктор элементов со стрелочным пультом' : 'Open Element Studio & D-Pad')),
                  ),
                  const SizedBox(height: 10),
                  Text('${widget.isRu ? 'Скругление граней' : 'Corner Radius'}: ${widget.cardRadius.toInt()}', style: TextStyle(color: txt, fontSize: 12)),
                  Slider(value: widget.cardRadius, min: 8, max: 34, activeColor: widget.topColor, onChanged: (v) => widget.onUpdate(radius: v)),
                  Text('${widget.isRu ? 'Толщина световой фаски' : 'Bevel Width'}: ${widget.borderWidth.toStringAsFixed(1)}', style: TextStyle(color: txt, fontSize: 12)),
                  Slider(value: widget.borderWidth, min: 0.5, max: 3.0, activeColor: widget.topColor, onChanged: (v) => widget.onUpdate(bWidth: v)),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

