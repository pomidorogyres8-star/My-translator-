import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter_colorpicker/flutter_colorpicker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:video_player/video_player.dart';
import 'models.dart';
import 'services.dart';
import 'stickers_rewards.dart';
import 'dialogs.dart';

class DaskaySeamlessProfileBanner extends StatefulWidget {
  final String? mediaPath;
  final Color bgColor;
  final Color accent;
  const DaskaySeamlessProfileBanner({
    super.key,
    required this.mediaPath,
    required this.bgColor,
    required this.accent,
  });
  @override
  State<DaskaySeamlessProfileBanner> createState() => _DaskaySeamlessProfileBannerState();
}

class _DaskaySeamlessProfileBannerState extends State<DaskaySeamlessProfileBanner> {
  VideoPlayerController? _vCtrl;
  @override
  void initState() {
    super.initState();
    _initVideo();
  }
  @override
  void didUpdateWidget(covariant DaskaySeamlessProfileBanner old) {
    super.didUpdateWidget(old);
    if (old.mediaPath != widget.mediaPath) {
      _vCtrl?.dispose();
      _vCtrl = null;
      _initVideo();
    }
  }
  void _initVideo() {
    final p = widget.mediaPath;
    if (p != null && (p.toLowerCase().endsWith('.mp4') || p.toLowerCase().endsWith('.mov')) && File(p).existsSync()) {
      _vCtrl = VideoPlayerController.file(File(p))
        ..initialize().then((_) {
          if (mounted) {
            _vCtrl!.setLooping(true);
            _vCtrl!.setVolume(0.0);
            _vCtrl!.play();
            setState(() {});
          }
        });
    }
  }
  @override
  void dispose() {
    _vCtrl?.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    Widget base;
    if (_vCtrl != null && _vCtrl!.value.isInitialized) {
      base = FittedBox(
        fit: BoxFit.cover,
        child: SizedBox(
          width: _vCtrl!.value.size.width,
          height: _vCtrl!.value.size.height,
          child: VideoPlayer(_vCtrl!),
        ),
      );
    } else if (widget.mediaPath != null && File(widget.mediaPath!).existsSync()) {
      base = Image.file(File(widget.mediaPath!), fit: BoxFit.cover);
    } else {
      base = CustomPaint(
        painter: DaskayLivingBackgroundPainter(styleIndex: 0, accent: widget.accent, phase: 0.25),
      );
    }
    return SizedBox(
      height: 175,
      width: double.infinity,
      child: Stack(
        fit: StackFit.expand,
        children: [
          base,
          // Плавное растворение снизу и сверху, без жёстких линий
          DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  widget.bgColor.withValues(alpha: 0.55),
                  Colors.transparent,
                  widget.bgColor.withValues(alpha: 0.65),
                  widget.bgColor,
                ],
                stops: const [0.0, 0.35, 0.72, 1.0],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
class SettingsTab extends StatefulWidget {
  final Color bgColor, enBubble, ruBubble, topColor, textColor;
  final String? wallpaperPath, avatarPath, bannerPath;
  final int wallpaperPattern, avatarPreset, avatarTint, frameStyle, motionPreset;
  final double cornerRadius, fontSize, motionSpeed;
  final int cardStyle;
  final bool translationFirst, doNotDisturb, textOnlyMode, isRu, visibleInSearch;
  final bool ghostMode, biometricEnabled, autoLockOnPause, isEliteUnlocked, isFounder;
  final String pinCode, userName, userTag, userStatus, pinnedTrackTitle;
  final List<String> blockedTags;
  final List<DaskayThemePreset> customThemes;
  final List<dynamic> enVoices, ruVoices;
  final Map<String, String>? selectedEnVoice, selectedRuVoice;
  final double enRate, ruRate;
  final String? localVoiceName;
  final bool useLocalVoice, offlineDownloaded, isDownloadingOffline;
  final String offlineProgressText;
  final Function(Color, Color, Color, Color, Color) onColorsChanged;
  final Function(String?, int) onWallpaperChanged;
  final Function(double, double, int, bool) onStyleChanged;
  final Function(bool, bool, String, bool, bool, bool, bool) onPrivacyChanged;
  final Function(String, String, String, String?, String?, int, int, int) onProfileChanged;
  final Function(int, double) onMotionChanged;
  final Function(bool, List<String>) onSocialPrivacyChanged;
  final Function(List<DaskayThemePreset>) onCustomThemesChanged;
  final Function(Map<String, String>?, Map<String, String>?, double, double) onVoicesChanged;
  final Function(String?, double, double, bool) onLocalVoiceChanged;
  final VoidCallback onDownloadOffline, onStartDragMode, onExportBackup, onResetAll, onUnlockFounder;

  const SettingsTab({
    super.key,
    required this.bgColor,
    required this.enBubble,
    required this.ruBubble,
    required this.topColor,
    required this.textColor,
    required this.wallpaperPath,
    required this.avatarPath,
    required this.bannerPath,
    required this.wallpaperPattern,
    required this.avatarPreset,
    required this.avatarTint,
    required this.frameStyle,
    required this.motionPreset,
    required this.cornerRadius,
    required this.fontSize,
    required this.motionSpeed,
    required this.cardStyle,
    required this.translationFirst,
    required this.doNotDisturb,
    required this.textOnlyMode,
    required this.isRu,
    required this.visibleInSearch,
    required this.ghostMode,
    required this.biometricEnabled,
    required this.autoLockOnPause,
    required this.isEliteUnlocked,
    required this.isFounder,
    required this.pinCode,
    required this.userName,
    required this.userTag,
    required this.userStatus,
    required this.pinnedTrackTitle,
    required this.blockedTags,
    required this.customThemes,
    required this.enVoices,
    required this.ruVoices,
    required this.selectedEnVoice,
    required this.selectedRuVoice,
    required this.enRate,
    required this.ruRate,
    required this.localVoiceName,
    required this.useLocalVoice,
    required this.offlineDownloaded,
    required this.isDownloadingOffline,
    required this.offlineProgressText,
    required this.onColorsChanged,
    required this.onWallpaperChanged,
    required this.onStyleChanged,
    required this.onPrivacyChanged,
    required this.onProfileChanged,
    required this.onMotionChanged,
    required this.onSocialPrivacyChanged,
    required this.onCustomThemesChanged,
    required this.onVoicesChanged,
    required this.onLocalVoiceChanged,
    required this.onDownloadOffline,
    required this.onStartDragMode,
    required this.onExportBackup,
    required this.onResetAll,
    required this.onUnlockFounder,
  });

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  late TextEditingController _nameCtrl, _tagCtrl, _pinCtrl;
  final _blockCtrl = TextEditingController();
  final _founderCtrl = TextEditingController();
  static const List<Map<String, dynamic>> _statusModes = [
    {'label': 'В сети', 'icon': Icons.circle, 'color': Color(0xFF4ADE80)},
    {'label': 'На чилле', 'icon': Icons.headphones_rounded, 'color': Color(0xFF38BDF8)},
    {'label': 'В дороге', 'icon': Icons.flight_takeoff_rounded, 'color': Color(0xFF818CF8)},
    {'label': 'Перевожу', 'icon': Icons.bolt_rounded, 'color': Color(0xFFFACC15)},
    {'label': 'Сплю', 'icon': Icons.nights_stay_rounded, 'color': Color(0xFFC084FC)},
  ];
  @override
  void initState() {
    super.initState();
    _nameCtrl = TextEditingController(text: widget.userName);
    _tagCtrl = TextEditingController(text: widget.userTag);
    _pinCtrl = TextEditingController(text: widget.pinCode);
  }
  @override
  void dispose() {
    _nameCtrl.dispose();
    _tagCtrl.dispose();
    _pinCtrl.dispose();
    _blockCtrl.dispose();
    _founderCtrl.dispose();
    super.dispose();
  }
  void _saveProf({
    String? avPath,
    String? bnPath,
    int? preset,
    int? tint,
    int? frame,
    String? st,
  }) {
    widget.onProfileChanged(
      _nameCtrl.text.trim().isEmpty ? 'Daskay User' : _nameCtrl.text.trim(),
      _tagCtrl.text.trim().isEmpty ? '@user' : _tagCtrl.text.trim(),
      st ?? widget.userStatus,
      avPath ?? widget.avatarPath,
      bnPath ?? widget.bannerPath,
      preset ?? widget.avatarPreset,
      tint ?? widget.avatarTint,
      frame ?? widget.frameStyle,
    );
  }
  void _pickAccentChameleon() {
    Color cur = widget.topColor;
    showDaskayGlassDialog(
      context: context,
      child: Material(
        color: Colors.transparent,
        child: DaskayGlassBox(
          accent: widget.topColor,
          glow: true,
          margin: const EdgeInsets.all(20),
          padding: const EdgeInsets.all(18),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(widget.isRu ? 'Умный хамелеон Liquid Glass' : 'Liquid Glass Chameleon', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              const SizedBox(height: 10),
              SingleChildScrollView(
                child: ColorPicker(
                  pickerColor: cur,
                  onColorChanged: (c) => cur = c,
                  enableAlpha: false,
                  portraitOnly: true,
                ),
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: widget.topColor),
                onPressed: () {
                  final bg = Color.lerp(const Color(0xFF0A0912), cur, 0.08)!;
                  final enB = Color.lerp(const Color(0xFF141320), cur, 0.16)!;
                  final ruB = Color.lerp(const Color(0xFF1A1829), cur, 0.24)!;
                  widget.onColorsChanged(bg, enB, ruB, cur, Colors.white);
                  Navigator.pop(context);
                },
                child: Text(widget.isRu ? 'Применить палитру ✦' : 'Apply Palette ✦'),
              ),
            ],
          ),
        ),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(0, 0, 0, 110),
      children: [
        // Бесшовный видео/GIF-баннер профиля + аватарка с кастомной рамкой
        Stack(
          alignment: Alignment.bottomCenter,
          children: [
            DaskaySeamlessProfileBanner(
              mediaPath: widget.bannerPath,
              bgColor: widget.bgColor,
              accent: widget.topColor,
            ),
            Positioned(
              top: 10,
              right: 14,
              child: GestureDetector(
                onTap: () async {
                  final res = await FilePicker.platform.pickFiles(type: FileType.media);
                  if (res != null && res.files.single.path != null) {
                    _saveProf(bnPath: res.files.single.path!);
                  }
                },
                child: DaskayGlassBox(
                  accent: widget.topColor,
                  radius: 16,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.movie_filter_rounded, color: widget.topColor, size: 15),
                      const SizedBox(width: 5),
                      Text(widget.isRu ? 'Видео/GIF баннер' : 'Video/GIF Banner', style: const TextStyle(color: Colors.white, fontSize: 11)),
                    ],
                  ),
                ),
              ),
            ),
            Column(
              children: [
                GestureDetector(
                  onTap: () async {
                    final f = await ImagePicker().pickImage(source: ImageSource.gallery);
                    if (f != null) _saveProf(avPath: f.path);
                  },
                  child: DaskayMascotAvatar(
                    filePath: widget.avatarPath,
                    presetIndex: widget.avatarPreset,
                    tintIndex: widget.avatarTint,
                    frameStyle: widget.frameStyle,
                    radius: 42,
                    accent: widget.topColor,
                    ghostMode: widget.ghostMode,
                  ),
                ),
                const SizedBox(height: 6),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      widget.ghostMode ? 'Ghost #${widget.userTag.hashCode.abs() % 9000 + 1000}' : widget.userName,
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    if (widget.isFounder) ...[
                      const SizedBox(width: 6),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                        decoration: BoxDecoration(color: widget.topColor, borderRadius: BorderRadius.circular(10)),
                        child: const Text('FOUNDER ✦', style: TextStyle(color: Colors.white, fontSize: 9, fontWeight: FontWeight.bold)),
                      ),
                    ],
                  ],
                ),
                Text(
                  widget.ghostMode ? (widget.isRu ? 'Режим Призрака активен' : 'Ghost Mode Active') : widget.userTag,
                  style: const TextStyle(color: Colors.white60, fontSize: 12),
                ),
                if (widget.pinnedTrackTitle.isNotEmpty && !widget.ghostMode)
                  Padding(
                    padding: const EdgeInsets.only(top: 6),
                    child: DaskayGlassBox(
                      accent: widget.topColor,
                      radius: 14,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.graphic_eq_rounded, color: widget.topColor, size: 14),
                          const SizedBox(width: 5),
                          Text(widget.pinnedTrackTitle, style: const TextStyle(color: Colors.white, fontSize: 11)),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 14),
              // Переключатель режима полной анонимности (Ghost Mode)
              DaskayGlassBox(
                accent: widget.ghostMode ? const Color(0xFF94A3B8) : widget.topColor,
                glow: widget.ghostMode,
                padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                child: SwitchListTile(
                  contentPadding: EdgeInsets.zero,
                  activeThumbColor: const Color(0xFF94A3B8),
                  secondary: Icon(Icons.visibility_off_rounded, color: widget.ghostMode ? Colors.white : widget.topColor),
                  title: Text(widget.isRu ? 'Анонимность (Ghost Mode)' : 'Anonymity (Ghost Mode)', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                  subtitle: Text(
                    widget.isRu ? 'Скрывает @username, аву, трек и ставит автоудаление' : 'Hides @username, avatar, track & enables auto-delete',
                    style: const TextStyle(color: Colors.white60, fontSize: 11),
                  ),
                  value: widget.ghostMode,
                  onChanged: (v) => widget.onPrivacyChanged(
                    widget.doNotDisturb,
                    widget.textOnlyMode,
                    widget.pinCode,
                    widget.isRu,
                    v,
                    widget.biometricEnabled,
                    widget.autoLockOnPause,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Text(widget.isRu ? 'Статус активности' : 'Activity Status', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _statusModes.map((m) {
                  final lbl = m['label'] as String;
                  final sel = widget.userStatus == lbl;
                  return GestureDetector(
                    onTap: () => _saveProf(st: lbl),
                    child: DaskayGlassBox(
                      accent: widget.topColor,
                      glow: sel,
                      radius: 18,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(m['icon'] as IconData, size: 13, color: m['color'] as Color),
                          const SizedBox(width: 6),
                          Text(lbl, style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 14),
              Text(widget.isRu ? 'Обводка и рамка аватарки' : 'Avatar Frame Style', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: List.generate(daskayFrameNames.length, (i) {
                  final locked = i == 5 && !widget.isEliteUnlocked && !widget.isFounder;
                  final sel = widget.frameStyle == i;
                  return GestureDetector(
                    onTap: () {
                      if (locked) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text(widget.isRu ? 'Откройте ELITE бейдж (300 слов) для Celestial Aura!' : 'Unlock ELITE badge (300 words) for Celestial Aura!')),
                        );
                        return;
                      }
                      _saveProf(frame: i);
                    },
                    child: DaskayGlassBox(
                      accent: i == 5 ? Colors.white : widget.topColor,
                      glow: sel,
                      radius: 16,
                      padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (locked) const Padding(padding: EdgeInsets.only(right: 4), child: Icon(Icons.lock, size: 12, color: Colors.white54)),
                          Text(daskayFrameNames[i], style: TextStyle(color: locked ? Colors.white54 : Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
                        ],
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 14),
              // Настройка плавности интерфейса (Motion Engine)
              DaskayGlassBox(
                accent: widget.topColor,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(widget.isRu ? 'Плавность интерфейса (Motion Engine)' : 'Interface Smoothness', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                        Text('${widget.motionSpeed.toStringAsFixed(1)}x', style: TextStyle(color: widget.topColor, fontWeight: FontWeight.bold, fontSize: 12)),
                      ],
                    ),
                    const SizedBox(height: 8),
                    SegmentedButton<int>(
                      segments: [
                        ButtonSegment(value: 0, label: Text(widget.isRu ? 'Шёлк' : 'Silk', style: const TextStyle(fontSize: 11))),
                        ButtonSegment(value: 1, label: Text(widget.isRu ? 'Баланс' : 'Balance', style: const TextStyle(fontSize: 11))),
                        ButtonSegment(value: 2, label: Text(widget.isRu ? 'Турбо' : 'Turbo', style: const TextStyle(fontSize: 11))),
                      ],
                      selected: {widget.motionPreset},
                      onSelectionChanged: (s) {
                        final p = s.first;
                        final sp = p == 0 ? 1.4 : (p == 1 ? 1.0 : 0.4);
                        widget.onMotionChanged(p, sp);
                      },
                    ),
                    Slider(
                      value: widget.motionSpeed.clamp(0.3, 2.0),
                      min: 0.3,
                      max: 2.0,
                      activeColor: widget.topColor,
                      onChanged: (v) => widget.onMotionChanged(widget.motionPreset, v),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              DaskayGlassBox(
                accent: widget.topColor,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.isRu ? 'Внешний вид и живые обои' : 'Appearance & Live Wallpapers', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: FilledButton.icon(
                            style: FilledButton.styleFrom(backgroundColor: widget.topColor),
                            onPressed: _pickAccentChameleon,
                            icon: const Icon(Icons.palette_rounded, size: 16),
                            label: Text(widget.isRu ? 'Цвет (Хамелеон)' : 'Chameleon Color', style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: BorderSide(color: widget.topColor)),
                            onPressed: () {
                              final next = (widget.wallpaperPattern + 1) % 5;
                              widget.onWallpaperChanged(widget.wallpaperPath, next);
                            },
                            icon: const Icon(Icons.waves_rounded, size: 16),
                            label: Text('${widget.isRu ? "Фон" : "Bg"} #${widget.wallpaperPattern + 1}', style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white24)),
                            onPressed: widget.onStartDragMode,
                            icon: const Icon(Icons.open_with_rounded, size: 16),
                            label: Text(widget.isRu ? 'Кнопки' : 'Buttons', style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white24)),
                            onPressed: widget.onDownloadOffline,
                            icon: const Icon(Icons.download_rounded, size: 16),
                            label: Text(widget.offlineDownloaded ? 'Offline OK' : 'Offline ~60MB', style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                      ],
                    ),
                    if (widget.isDownloadingOffline || widget.offlineProgressText.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.only(top: 6),
                        child: Text(widget.offlineProgressText, style: TextStyle(color: widget.topColor, fontSize: 11)),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              DaskayGlassBox(
                accent: widget.topColor,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.isRu ? 'Защита, PIN-код и Биометрия' : 'Security, PIN & Biometrics', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    TextField(
                      controller: _pinCtrl,
                      keyboardType: TextInputType.number,
                      maxLength: 4,
                      style: const TextStyle(color: Colors.white),
                      decoration: InputDecoration(
                        labelText: widget.isRu ? 'PIN-код (4 цифры, пусто = выкл)' : '4-digit PIN (empty = off)',
                        labelStyle: const TextStyle(color: Colors.white60, fontSize: 12),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.05),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                      ),
                      onChanged: (v) => widget.onPrivacyChanged(
                        widget.doNotDisturb,
                        widget.textOnlyMode,
                        v.trim(),
                        widget.isRu,
                        widget.ghostMode,
                        widget.biometricEnabled,
                        widget.autoLockOnPause,
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: widget.topColor,
                      title: Text(widget.isRu ? 'Вход по отпечатку пальца' : 'Fingerprint / Biometrics', style: const TextStyle(color: Colors.white, fontSize: 13)),
                      value: widget.biometricEnabled,
                      onChanged: (v) => widget.onPrivacyChanged(
                        widget.doNotDisturb,
                        widget.textOnlyMode,
                        widget.pinCode,
                        widget.isRu,
                        widget.ghostMode,
                        v,
                        widget.autoLockOnPause,
                      ),
                    ),
                    SwitchListTile(
                      contentPadding: EdgeInsets.zero,
                      activeThumbColor: widget.topColor,
                      title: Text(widget.isRu ? 'Автоблокировка при сворачивании' : 'Auto-lock when minimized', style: const TextStyle(color: Colors.white, fontSize: 13)),
                      value: widget.autoLockOnPause,
                      onChanged: (v) => widget.onPrivacyChanged(
                        widget.doNotDisturb,
                        widget.textOnlyMode,
                        widget.pinCode,
                        widget.isRu,
                        widget.ghostMode,
                        widget.biometricEnabled,
                        v,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              DaskayGlassBox(
                accent: widget.topColor,
                glow: true,
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.isRu ? 'Автор, Сообщество и Документы' : 'Author, Community & Legal', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    const SizedBox(height: 8),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.send_rounded, color: widget.topColor),
                      title: const Text('Telegram: @DaskayGlobal', style: TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                      subtitle: Text(widget.isRu ? 'Официальное сообщество и новости' : 'Official community & updates', style: const TextStyle(color: Colors.white60, fontSize: 11)),
                      onTap: () => launchUrl(Uri.parse('https://t.me'), mode: LaunchMode.externalApplication),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.rocket_launch_rounded, color: widget.topColor),
                      title: Text(widget.isRu ? 'Поддержать канал (Boost)' : 'Boost Channel', style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                      subtitle: const Text('t.me/boost/DaskayGlobal', style: TextStyle(color: Colors.white60, fontSize: 11)),
                      onTap: () => launchUrl(Uri.parse('https://t.me'), mode: LaunchMode.externalApplication),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.mail_outline_rounded, color: widget.topColor),
                      title: const Text('daskay.global@mail.ru', style: TextStyle(color: Colors.white, fontSize: 13)),
                      subtitle: Text(widget.isRu ? 'Связаться с автором проекта' : 'Contact project author', style: const TextStyle(color: Colors.white60, fontSize: 11)),
                      onTap: () => launchUrl(Uri.parse('mailto:daskay.global@mail.ru?subject=Daskay%20Global')),
                    ),
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(Icons.verified_user_rounded, color: widget.topColor),
                      title: Text(widget.isRu ? 'Политика конфиденциальности и Правила 16+' : 'Privacy Policy & Terms (16+)', style: const TextStyle(color: Colors.white, fontSize: 13)),
                      onTap: () => showPrivacyPolicyDialog(context, isRu: widget.isRu, accent: widget.topColor),
                    ),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
                            onPressed: widget.onExportBackup,
                            child: Text(widget.isRu ? 'Бэкап' : 'Backup', style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(foregroundColor: Colors.redAccent),
                            onPressed: widget.onResetAll,
                            child: Text(widget.isRu ? 'Сброс' : 'Reset', style: const TextStyle(fontSize: 12)),
                          ),
                        ),
                      ],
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
}
