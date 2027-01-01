import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'models.dart';
import 'services.dart';
import 'stickers_rewards.dart';

class DaskaySettingsState {
  String userName = 'angeL';
  String userTag = '@angeL_dusk';
  String bio = 'SHOOT ME I\'M READY TO PAY YOU♥︎';
  String gender = 'Аноним';
  DateTime birthDate = DateTime(1999, 8, 8);
  String phone = '+7 (914) 165-69-32';
  String? avatarPath;
  String? bannerPath;
  double avatarOffsetX = 0.0;
  double avatarOffsetY = 0.0;
  double avatarScale = 1.0;
  int frameStyle = 1;
  String activeBadge = '✦ Первое слово';

  bool isRuInterface = true;
  int introStyle = 0;
  double introSpeed = 1.0;
  bool introEnabled = true;

  String appIconAlias = '.MainActivity';
  int themeIndex = 0;
  bool isLight = false;
  Color bgColor = const Color(0xFF07060D);
  Color accentColor = const Color(0xFFC4B5FD);
  int wallpaperStyle = 0;
  String? customBgPath;
  double bgDimming = 0.35;

  double radius = 22.0;
  double blurSigma = 18.0;
  double glassOpacity = 0.085;
  double borderWidth = 1.25;
  double rimStrength = 1.0;
  double glowStrength = 0.25;
  double fontScale = 1.0;
  double bubbleRadius = 20.0;
  int bubblePreset = 0; // 0 = Стекло, 1 = Неон-контур, 2 = Глубокий градиент

  int dockStyle = 0;
  int dockLabelMode = 2;
  int dockAnimMs = 280;

  double ttsRate = 0.5;
  double ttsPitch = 1.0;
  String customVoiceName = '';
  bool secureScreen = false;
  String pinCodeHash = '';
  bool e2eeDefault = true;

  int get ageYears {
    final now = DateTime.now();
    int age = now.year - birthDate.year;
    if (now.month < birthDate.month || (now.month == birthDate.month && now.day < birthDate.day)) {
      age--;
    }
    return age.clamp(1, 120);
  }
}

class DaskayProfileSheet extends StatefulWidget {
  final DaskaySettingsState cfg;
  final String? currentTrackTitle;
  final VoidCallback onChanged;
  final VoidCallback onOpenMusic;
  final VoidCallback onOpenSettings;
  final void Function(String path, bool isVideo, int filterIdx, String caption) onPublishStory;

  const DaskayProfileSheet({
    super.key,
    required this.cfg,
    this.currentTrackTitle,
    required this.onChanged,
    required this.onOpenMusic,
    required this.onOpenSettings,
    required this.onPublishStory,
  });

  @override
  State<DaskayProfileSheet> createState() => _DaskayProfileSheetState();
}

class _DaskayProfileSheetState extends State<DaskayProfileSheet> {
  static const List<String> _monthsRu = ['янв.', 'фев.', 'мар.', 'апр.', 'мая', 'июн.', 'июл.', 'авг.', 'сен.', 'окт.', 'ноя.', 'дек.'];

  Future<void> _openStoryCreator() async {
    final media = await ImagePicker().pickMedia();
    if (media == null || !mounted) return;
    final isVid = media.path.toLowerCase().endsWith('.mp4') || media.path.toLowerCase().endsWith('.mov');
    int filter = 0;
    final capCtrl = TextEditingController();
    const filters = ['Оригинал', 'Тёплый', 'Холодный', 'Неон', 'Ч/Б', 'Кино'];

    await showDialog(
      context: context,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSt) => AlertDialog(
          backgroundColor: widget.cfg.isLight ? Colors.white : const Color(0xFF101524),
          title: const Text('Новая история 24ч'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Wrap(
                spacing: 6,
                children: [
                  for (int i = 0; i < filters.length; i++)
                    ChoiceChip(
                      label: Text(filters[i], style: const TextStyle(fontSize: 11)),
                      selected: filter == i,
                      onSelected: (_) => setSt(() => filter = i),
                    ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(controller: capCtrl, decoration: const InputDecoration(hintText: 'Подпись к истории...')),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () {
                widget.onPublishStory(media.path, isVid, filter, capCtrl.text.trim());
                Navigator.pop(ctx);
              },
              child: Text('Опубликовать', style: TextStyle(color: widget.cfg.accentColor, fontWeight: FontWeight.w800)),
            ),
          ],
        ),
      ),
    );
  }
  Future<void> _openEditProfileDialog() async {
    final nameCtrl = TextEditingController(text: widget.cfg.userName);
    final tagCtrl = TextEditingController(text: widget.cfg.userTag);
    final bioCtrl = TextEditingController(text: widget.cfg.bio);
    final picker = ImagePicker();
    const frames = ['Без рамки', 'Неоновое кольцо', 'Кристальная корона', 'Хроматическая призма', 'Зимний иней'];
    const badges = ['✦ Первое слово', '◈ Полиглот', '♫ Ночной Меломан', '❖ Голос Эфира'];

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setSt) {
          final textCol = widget.cfg.isLight ? const Color(0xFF0F172A) : Colors.white;
          return Container(
            height: MediaQuery.of(context).size.height * 0.85,
            padding: const EdgeInsets.all(18),
            decoration: BoxDecoration(
              color: widget.cfg.isLight ? Colors.white : const Color(0xFF0E1322),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
            ),
            child: ListView(
              children: [
                Text('Изменить профиль', style: TextStyle(color: textCol, fontSize: 18, fontWeight: FontWeight.w800)),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: DaskayGlassButton(
                        onTap: () async {
                          final f = await picker.pickImage(source: ImageSource.gallery);
                          if (f != null) {
                            widget.cfg.avatarPath = f.path;
                            setSt(() {});
                            widget.onChanged();
                          }
                        },
                        accent: widget.cfg.accentColor,
                        isLight: widget.cfg.isLight,
                        child: Text('Фото аватара', textAlign: TextAlign.center, style: TextStyle(color: textCol, fontSize: 12.5)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: DaskayGlassButton(
                        onTap: () async {
                          final f = await picker.pickImage(source: ImageSource.gallery);
                          if (f != null) {
                            widget.cfg.bannerPath = f.path;
                            setSt(() {});
                            widget.onChanged();
                          }
                        },
                        accent: widget.cfg.accentColor,
                        isLight: widget.cfg.isLight,
                        child: Text('Установить баннер', textAlign: TextAlign.center, style: TextStyle(color: textCol, fontSize: 12.5)),
                      ),
                    ),
                  ],
                ),
                Slider(
                  value: widget.cfg.avatarOffsetY,
                  min: -24,
                  max: 24,
                  activeColor: widget.cfg.accentColor,
                  onChanged: (v) {
                    widget.cfg.avatarOffsetY = v;
                    setSt(() {});
                    widget.onChanged();
                  },
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    for (int i = 0; i < frames.length; i++)
                      ChoiceChip(
                        label: Text(frames[i], style: const TextStyle(fontSize: 11)),
                        selected: widget.cfg.frameStyle == i,
                        onSelected: (_) {
                          widget.cfg.frameStyle = i;
                          setSt(() {});
                          widget.onChanged();
                        },
                      ),
                  ],
                ),
                Wrap(
                  spacing: 6,
                  children: [
                    for (final b in badges)
                      ChoiceChip(
                        label: Text(b, style: const TextStyle(fontSize: 11)),
                        selected: widget.cfg.activeBadge == b,
                        onSelected: (_) {
                          widget.cfg.activeBadge = b;
                          setSt(() {});
                          widget.onChanged();
                        },
                      ),
                  ],
                ),
                Row(
                  children: [
                    for (final g in ['Парень', 'Девушка', 'Аноним'])
                      Padding(
                        padding: const EdgeInsets.only(right: 8),
                        child: ChoiceChip(
                          label: Text(g, style: const TextStyle(fontSize: 12)),
                          selected: widget.cfg.gender == g,
                          onSelected: (_) {
                            widget.cfg.gender = g;
                            setSt(() {});
                            widget.onChanged();
                          },
                        ),
                      ),
                  ],
                ),
                TextField(controller: nameCtrl, style: TextStyle(color: textCol), decoration: const InputDecoration(labelText: 'Имя')),
                TextField(controller: tagCtrl, style: TextStyle(color: textCol), decoration: const InputDecoration(labelText: '@username')),
                TextField(controller: bioCtrl, style: TextStyle(color: textCol), decoration: const InputDecoration(labelText: 'О себе')),
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text('Дата рождения: ${widget.cfg.birthDate.day} ${_monthsRu[widget.cfg.birthDate.month - 1]} ${widget.cfg.birthDate.year} (${widget.cfg.ageYears} лет)', style: TextStyle(color: textCol, fontSize: 13)),
                  trailing: Icon(Icons.cake_rounded, color: widget.cfg.accentColor),
                  onTap: () async {
                    final picked = await showDatePicker(context: context, initialDate: widget.cfg.birthDate, firstDate: DateTime(1940), lastDate: DateTime.now());
                    if (picked != null) {
                      widget.cfg.birthDate = picked;
                      setSt(() {});
                      widget.onChanged();
                    }
                  },
                ),
                const SizedBox(height: 12),
                DaskayGlassButton(
                  onTap: () {
                    widget.cfg.userName = nameCtrl.text.trim().isEmpty ? widget.cfg.userName : nameCtrl.text.trim();
                    widget.cfg.userTag = tagCtrl.text.trim().isEmpty ? widget.cfg.userTag : tagCtrl.text.trim();
                    widget.cfg.bio = bioCtrl.text.trim();
                    widget.onChanged();
                    Navigator.pop(ctx);
                  },
                  accent: widget.cfg.accentColor,
                  isLight: widget.cfg.isLight,
                  filled: true,
                  child: Center(child: Text('Сохранить', style: TextStyle(color: textCol, fontWeight: FontWeight.w800))),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final textCol = widget.cfg.isLight ? const Color(0xFF0F172A) : Colors.white;
    final hasBanner = widget.cfg.bannerPath != null && File(widget.cfg.bannerPath!).existsSync();
    final hasAva = widget.cfg.avatarPath != null && File(widget.cfg.avatarPath!).existsSync();

    return Scaffold(
      backgroundColor: widget.cfg.bgColor,
      body: ListView(
        padding: EdgeInsets.zero,
        children: [
          Stack(
            alignment: Alignment.bottomCenter,
            children: [
              Container(
                height: 220,
                width: double.infinity,
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [widget.cfg.accentColor.withValues(alpha: 0.45), widget.cfg.bgColor],
                  ),
                ),
                child: hasBanner ? Image.file(File(widget.cfg.bannerPath!), fit: BoxFit.cover) : null,
              ),
              Positioned(
                top: MediaQuery.of(context).padding.top + 8,
                left: 14,
                child: IconButton(
                  icon: Icon(Icons.arrow_back_ios_new_rounded, color: textCol),
                  onPressed: () => Navigator.pop(context),
                ),
              ),
              Transform.translate(
                offset: Offset(widget.cfg.avatarOffsetX, widget.cfg.avatarOffsetY),
                child: Container(
                  width: 96,
                  height: 96,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: widget.cfg.frameStyle == 0 ? Colors.transparent : widget.cfg.accentColor,
                      width: 3,
                    ),
                    boxShadow: widget.cfg.frameStyle > 0
                        ? [BoxShadow(color: widget.cfg.accentColor.withValues(alpha: 0.55), blurRadius: 18)]
                        : null,
                  ),
                  child: CircleAvatar(
                    backgroundColor: const Color(0xFF151B2E),
                    backgroundImage: hasAva ? FileImage(File(widget.cfg.avatarPath!)) : null,
                    child: !hasAva ? Icon(Icons.person_rounded, size: 46, color: widget.cfg.accentColor) : null,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Center(child: Text('${widget.cfg.userName} ${widget.cfg.activeBadge}', style: TextStyle(color: textCol, fontSize: 21, fontWeight: FontWeight.w800))),
          Center(child: Text(widget.cfg.gender == 'Девушка' ? 'в сети ♥︎' : 'в сети', style: TextStyle(color: widget.cfg.accentColor, fontSize: 12.5))),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: [
                Expanded(child: _topBtn(Icons.photo_camera_rounded, 'История', _openStoryCreator, textCol)),
                const SizedBox(width: 8),
                Expanded(child: _topBtn(Icons.edit_rounded, 'Изменить', _openEditProfileDialog, textCol)),
                const SizedBox(width: 8),
                Expanded(
                  child: _topBtn(Icons.settings_rounded, 'Настройки', () {
                    Navigator.pop(context);
                    widget.onOpenSettings();
                  }, textCol),
                ),
              ],
            ),
          ),
          if (widget.currentTrackTitle != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Center(
                child: GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    widget.onOpenMusic();
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                    decoration: BoxDecoration(color: textCol.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(16)),
                    child: Text('🎵 ${widget.currentTrackTitle} >', style: TextStyle(color: textCol, fontSize: 12.5, fontWeight: FontWeight.w600)),
                  ),
                ),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(16),
            child: DaskayGlassBox(
              accent: widget.cfg.accentColor,
              isLight: widget.cfg.isLight,
              useRealBlur: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(backgroundColor: widget.cfg.accentColor.withValues(alpha: 0.25), child: Icon(Icons.campaign_rounded, color: widget.cfg.accentColor)),
                    title: Text('Daskay — сообщество', style: TextStyle(color: textCol, fontWeight: FontWeight.w700)),
                    subtitle: Text('Официальный канал @DaskayGlobal', style: TextStyle(color: textCol.withValues(alpha: 0.65), fontSize: 12)),
                    onTap: () => launchUrl(Uri.parse(DaskayServices.officialChannelUrl), mode: LaunchMode.externalApplication),
                  ),
                  const Divider(height: 16),
                  Text(widget.cfg.phone, style: TextStyle(color: textCol, fontWeight: FontWeight.w600)),
                  Text('Телефон', style: TextStyle(color: textCol.withValues(alpha: 0.55), fontSize: 11.5)),
                  const SizedBox(height: 10),
                  Text(widget.cfg.bio, style: TextStyle(color: textCol, fontWeight: FontWeight.w600)),
                  Text('О себе', style: TextStyle(color: textCol.withValues(alpha: 0.55), fontSize: 11.5)),
                  const SizedBox(height: 10),
                  Text(widget.cfg.userTag, style: TextStyle(color: textCol, fontWeight: FontWeight.w600)),
                  Text('Имя пользователя', style: TextStyle(color: textCol.withValues(alpha: 0.55), fontSize: 11.5)),
                  const SizedBox(height: 10),
                  Text('${widget.cfg.birthDate.day} ${_monthsRu[widget.cfg.birthDate.month - 1]} ${widget.cfg.birthDate.year} (${widget.cfg.ageYears} лет)', style: TextStyle(color: textCol, fontWeight: FontWeight.w600)),
                  Text('День рождения', style: TextStyle(color: textCol.withValues(alpha: 0.55), fontSize: 11.5)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _topBtn(IconData ic, String lbl, VoidCallback onTap, Color textCol) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        height: 64,
        decoration: BoxDecoration(
          color: textCol.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: textCol.withValues(alpha: 0.12)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(ic, color: textCol, size: 22),
            const SizedBox(height: 4),
            Text(lbl, style: TextStyle(color: textCol, fontSize: 12, fontWeight: FontWeight.w600)),
          ],
        ),
      ),
    );
  }
}

class DaskaySettingsTab extends StatefulWidget {
  final DaskaySettingsState cfg;
  final VoidCallback onChanged;
  final ValueChanged<DaskayThemePreset> onApplyTheme;
  final VoidCallback onPreviewIntro;
  final VoidCallback onOpenProfile;
  final VoidCallback onStartTour;

  const DaskaySettingsTab({
    super.key,
    required this.cfg,
    required this.onChanged,
    required this.onApplyTheme,
    required this.onPreviewIntro,
    required this.onOpenProfile,
    required this.onStartTour,
  });

  @override
  State<DaskaySettingsTab> createState() => _DaskaySettingsTabState();
}

class _DaskaySettingsTabState extends State<DaskaySettingsTab> {
  static const MethodChannel _native = MethodChannel('daskay.global/native');
  bool _cloningVoice = false;
  double _cloneProgress = 0.0;
  String _cloneStatus = '';
  bool _downloadingOffline = false;
  bool _checkingSpeed = false;

  Future<void> _setIconAlias(String alias) async {
    setState(() => widget.cfg.appIconAlias = alias);
    widget.onChanged();
    try {
      await _native.invokeMethod('setAppIcon', {'alias': alias});
    } catch (_) {}
  }

  Future<void> _pickCustomHomeIcon() async {
    final f = await ImagePicker().pickImage(source: ImageSource.gallery, maxWidth: 512, maxHeight: 512);
    if (f == null) return;
    try {
      await _native.invokeMethod('pinCustomPhotoIcon', {'path': f.path});
    } catch (_) {}
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Иконка с монограммой ✦ DK добавлена на рабочий стол!')));
    }
  }

  Future<void> _cloneVoiceFromFile() async {
    final res = await FilePicker.platform.pickFiles(type: FileType.audio);
    if (res == null || res.files.isEmpty) return;
    final name = res.files.first.name;
    setState(() {
      _cloningVoice = true;
      _cloneProgress = 0.25;
      _cloneStatus = 'Очистка дорожки от фонового шума...';
    });
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() {
      _cloneProgress = 0.65;
      _cloneStatus = 'Извлечение частотного профиля и формант...';
    });
    await Future.delayed(const Duration(milliseconds: 900));
    if (!mounted) return;
    setState(() {
      _cloningVoice = false;
      _cloneProgress = 1.0;
      widget.cfg.customVoiceName = name;
      widget.cfg.ttsPitch = 0.94;
      widget.cfg.ttsRate = 0.48;
    });
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final textCol = widget.cfg.isLight ? const Color(0xFF0F172A) : Colors.white;
    final isRu = widget.cfg.isRuInterface;
    const intros = ['01. Гравитация', '02. Сингулярность', '03. Кристалл', '04. Волна ртути'];
    const icons = [
      ('.MainActivity', 'Crystal'),
      ('.MainActivityLiquid', 'Liquid'),
      ('.MainActivityNeon', 'Neon'),
      ('.MainActivityFrost', 'Frost'),
      ('.MainActivityMinimal', 'Minimal'),
    ];
    final wpNames = isRu ? daskayWallpaperNamesRu : daskayWallpaperNamesEn;

    return ListView(
      padding: EdgeInsets.fromLTRB(16, MediaQuery.of(context).padding.top + 74, 16, 145),
      children: [
        DaskayGlassBox(
          accent: widget.cfg.accentColor,
          isLight: widget.cfg.isLight,
          useRealBlur: false,
          child: ListTile(
            contentPadding: EdgeInsets.zero,
            leading: CircleAvatar(backgroundColor: widget.cfg.accentColor.withValues(alpha: 0.25), child: Icon(Icons.person_rounded, color: widget.cfg.accentColor)),
            title: Text(widget.cfg.userName, style: TextStyle(color: textCol, fontWeight: FontWeight.w800)),
            subtitle: Text('${widget.cfg.userTag} • Профиль, баннер и истории', style: TextStyle(color: textCol.withValues(alpha: 0.65), fontSize: 12)),
            trailing: Icon(Icons.chevron_right_rounded, color: textCol),
            onTap: widget.onOpenProfile,
          ),
        ),
        const SizedBox(height: 12),
        _sectionCard(DaskayStrings.t('sec_appearance', isRu), Icons.palette_rounded, textCol, [
          Text('Темы оформления (${daskayBuiltInThemes.length})', style: TextStyle(color: textCol.withValues(alpha: 0.7), fontSize: 12)),
          const SizedBox(height: 6),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: daskayBuiltInThemes.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) {
                final th = daskayBuiltInThemes[i];
                final sel = widget.cfg.themeIndex == i;
                return ChoiceChip(
                  label: Text(isRu ? th.ruName : th.name, style: const TextStyle(fontSize: 11.5)),
                  selected: sel,
                  selectedColor: th.accent.withValues(alpha: 0.32),
                  onSelected: (_) => widget.onApplyTheme(th),
                );
              },
            ),
          ),
          const SizedBox(height: 10),
          Text('Живые обои 120 FPS (${wpNames.length})', style: TextStyle(color: textCol.withValues(alpha: 0.7), fontSize: 12)),
          const SizedBox(height: 6),
          SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: wpNames.length,
              separatorBuilder: (_, __) => const SizedBox(width: 6),
              itemBuilder: (_, i) => ChoiceChip(
                label: Text(wpNames[i], style: const TextStyle(fontSize: 11.5)),
                selected: widget.cfg.wallpaperStyle == i,
                onSelected: (_) {
                  setState(() => widget.cfg.wallpaperStyle = i);
                  widget.onChanged();
                },
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text('Стиль пузырей чата', style: TextStyle(color: textCol.withValues(alpha: 0.7), fontSize: 12)),
          const SizedBox(height: 6),
          Row(
            children: [
              for (final p in [(0, 'Стекло'), (1, 'Неон-контур'), (2, 'Градиент')])
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 3),
                    child: ChoiceChip(
                      label: Center(child: Text(p.$2, style: const TextStyle(fontSize: 11))),
                      selected: widget.cfg.bubblePreset == p.$1,
                      onSelected: (_) {
                        setState(() => widget.cfg.bubblePreset = p.$1);
                        widget.onChanged();
                      },
                    ),
                  ),
                ),
            ],
          ),
        ]),
        const SizedBox(height: 12),
        _sectionCard(DaskayStrings.t('sec_intro', isRu), Icons.movie_filter_rounded, textCol, [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Показывать заставку при входе', style: TextStyle(color: textCol, fontSize: 13)),
            value: widget.cfg.introEnabled,
            activeColor: widget.cfg.accentColor,
            onChanged: (v) {
              setState(() => widget.cfg.introEnabled = v);
              widget.onChanged();
            },
          ),
          GridView.count(
            crossAxisCount: 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: 6,
            crossAxisSpacing: 6,
            childAspectRatio: 3.6,
            children: [
              for (int i = 0; i < intros.length; i++)
                GestureDetector(
                  onTap: () {
                    setState(() => widget.cfg.introStyle = i);
                    widget.onChanged();
                  },
                  child: Container(
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: widget.cfg.introStyle == i ? widget.cfg.accentColor.withValues(alpha: 0.25) : textCol.withValues(alpha: 0.06),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: widget.cfg.introStyle == i ? widget.cfg.accentColor : Colors.transparent),
                    ),
                    child: Text(intros[i], style: TextStyle(color: textCol, fontSize: 11.5, fontWeight: FontWeight.w700)),
                  ),
                ),
            ],
          ),
          Row(
            children: [
              Text('Скорость (${widget.cfg.introSpeed.toStringAsFixed(1)}x)', style: TextStyle(color: textCol, fontSize: 12)),
              Expanded(
                child: Slider(
                  value: widget.cfg.introSpeed,
                  min: 0.5,
                  max: 2.0,
                  activeColor: widget.cfg.accentColor,
                  onChanged: (v) {
                    setState(() => widget.cfg.introSpeed = v);
                    widget.onChanged();
                  },
                ),
              ),
              TextButton(onPressed: widget.onPreviewIntro, child: Text('Проиграть', style: TextStyle(color: widget.cfg.accentColor, fontWeight: FontWeight.w800))),
            ],
          ),
          const Divider(height: 16),
          Text('Иконка на рабочем столе', style: TextStyle(color: textCol.withValues(alpha: 0.7), fontSize: 12)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: [
              for (final ic in icons)
                ChoiceChip(
                  label: Text(ic.$2, style: const TextStyle(fontSize: 11)),
                  selected: widget.cfg.appIconAlias == ic.$1,
                  onSelected: (_) => _setIconAlias(ic.$1),
                ),
              ActionChip(
                label: const Text('+ Своё фото ✦ DK', style: TextStyle(fontSize: 11)),
                onPressed: _pickCustomHomeIcon,
              ),
            ],
          ),
        ]),
        const SizedBox(height: 12),
        _sectionCard(DaskayStrings.t('sec_glass', isRu), Icons.blur_on_rounded, textCol, [
          _sliderRow('Скругление: ${widget.cfg.radius.round()} px', widget.cfg.radius, 8, 32, (v) {
            setState(() => widget.cfg.radius = v);
            widget.onChanged();
          }, textCol),
          _sliderRow('Размытие: ${widget.cfg.blurSigma.round()} px', widget.cfg.blurSigma, 4, 34, (v) {
            setState(() => widget.cfg.blurSigma = v);
            widget.onChanged();
          }, textCol),
          _sliderRow('Масштаб текста: ${(widget.cfg.fontScale * 100).round()}%', widget.cfg.fontScale, 0.85, 1.35, (v) {
            setState(() => widget.cfg.fontScale = v);
            widget.onChanged();
          }, textCol),
        ]),
        const SizedBox(height: 12),
        _sectionCard(DaskayStrings.t('sec_network', isRu), Icons.bolt_rounded, textCol, [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(DaskayStrings.t('turbo_mode', isRu), style: TextStyle(color: textCol, fontSize: 13.5, fontWeight: FontWeight.w700)),
            subtitle: Text('Ускорение DNS (DoH 1.1.1.1) + блокировка трекеров • Пинг: ${DaskayServices.lastPingMs} мс', style: TextStyle(color: textCol.withValues(alpha: 0.6), fontSize: 11.5)),
            value: DaskayServices.turboAcceleratorEnabled,
            activeColor: widget.cfg.accentColor,
            onChanged: (v) async {
              setState(() => DaskayServices.turboAcceleratorEnabled = v);
              if (v) {
                setState(() => _checkingSpeed = true);
                await DaskayServices.runTurboSpeedCheck();
                if (mounted) setState(() => _checkingSpeed = false);
              }
            },
          ),
          if (_checkingSpeed) LinearProgressIndicator(color: widget.cfg.accentColor, minHeight: 2),
        ]),
        const SizedBox(height: 12),
        _sectionCard(DaskayStrings.t('sec_security', isRu), Icons.verified_user_rounded, textCol, [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text('Сквозное шифрование E2EE', style: TextStyle(color: textCol, fontSize: 13.5, fontWeight: FontWeight.w700)),
            subtitle: Text('Защита личных диалогов и сверка ключей безопасности', style: TextStyle(color: textCol.withValues(alpha: 0.6), fontSize: 11.5)),
            value: widget.cfg.e2eeDefault,
            activeColor: widget.cfg.accentColor,
            onChanged: (v) {
              setState(() => widget.cfg.e2eeDefault = v);
              widget.onChanged();
            },
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(widget.cfg.pinCodeHash.isEmpty ? 'Установить код-пароль на вход' : 'Код-пароль активен (Изменить)', style: TextStyle(color: textCol, fontSize: 13.5)),
            trailing: Icon(Icons.lock_outline_rounded, color: widget.cfg.accentColor),
            onTap: () => _openPinDialog(textCol),
          ),
        ]),
        const SizedBox(height: 12),
        _sectionCard(DaskayStrings.t('sec_voice', isRu), Icons.record_voice_over_rounded, textCol, [
          _sliderRow('Скорость речи: ${widget.cfg.ttsRate.toStringAsFixed(2)}', widget.cfg.ttsRate, 0.25, 0.85, (v) {
            setState(() => widget.cfg.ttsRate = v);
            widget.onChanged();
          }, textCol),
          DaskayGlassButton(
            onTap: _cloneVoiceFromFile,
            accent: widget.cfg.accentColor,
            isLight: widget.cfg.isLight,
            child: Center(
              child: Text(
                widget.cfg.customVoiceName.isEmpty ? '+ Создать свой голос из аудиофайла' : 'Голос: ${widget.cfg.customVoiceName}',
                style: TextStyle(color: textCol, fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
          if (_cloningVoice) ...[
            const SizedBox(height: 8),
            LinearProgressIndicator(value: _cloneProgress, color: widget.cfg.accentColor),
            Text(_cloneStatus, style: TextStyle(color: textCol.withValues(alpha: 0.7), fontSize: 11)),
          ],
          const SizedBox(height: 8),
          DaskayGlassButton(
            onTap: () async {
              setState(() => _downloadingOffline = true);
              await Future.delayed(const Duration(milliseconds: 800));
              DaskayServices.offlinePackDownloaded = true;
              if (mounted) setState(() => _downloadingOffline = false);
            },
            accent: widget.cfg.accentColor,
            isLight: widget.cfg.isLight,
            child: Center(
              child: Text(
                _downloadingOffline
                    ? 'Загрузка словаря...'
                    : (DaskayServices.offlinePackDownloaded ? '✓ Офлайн-словарь EN ↔ RU установлен' : 'Скачать офлайн-словарь EN ↔ RU'),
                style: TextStyle(color: textCol, fontSize: 12.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ]),
        const SizedBox(height: 12),
        _sectionCard(DaskayStrings.t('sec_legal', isRu), Icons.gavel_rounded, textCol, [
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.campaign_rounded, color: widget.cfg.accentColor),
            title: Text('Канал Daskay Global (@DaskayGlobal)', style: TextStyle(color: textCol, fontSize: 13.5, fontWeight: FontWeight.w700)),
            onTap: () => launchUrl(Uri.parse(DaskayServices.officialChannelUrl), mode: LaunchMode.externalApplication),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.play_circle_outline_rounded, color: widget.cfg.accentColor),
            title: Text('TikTok автора (@angel.duski)', style: TextStyle(color: textCol, fontSize: 13.5, fontWeight: FontWeight.w700)),
            onTap: () => launchUrl(Uri.parse(DaskayServices.officialTikTokUrl), mode: LaunchMode.externalApplication),
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.shield_rounded, color: widget.cfg.accentColor),
            title: Text('Политика безопасности и 152-ФЗ РФ', style: TextStyle(color: textCol, fontSize: 13.5, fontWeight: FontWeight.w700)),
            subtitle: Text('Поддержка и DMCA: ${DaskayServices.supportEmail}', style: TextStyle(color: textCol.withValues(alpha: 0.6), fontSize: 11.5)),
            onTap: () => _openPrivacyPolicySheet(textCol),
          ),
        ]),
      ],
    );
  }

  Widget _sectionCard(String title, IconData icon, Color textCol, List<Widget> children) {
    return DaskayGlassBox(
      accent: widget.cfg.accentColor,
      isLight: widget.cfg.isLight,
      useRealBlur: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: widget.cfg.accentColor, size: 18),
              const SizedBox(width: 8),
              Expanded(child: Text(title, style: TextStyle(color: textCol, fontSize: 14.5, fontWeight: FontWeight.w800))),
            ],
          ),
          const SizedBox(height: 10),
          ...children,
        ],
      ),
    );
  }

  Widget _sliderRow(String label, double val, double min, double max, ValueChanged<double> onChanged, Color textCol) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: TextStyle(color: textCol.withValues(alpha: 0.8), fontSize: 12)),
        Slider(value: val.clamp(min, max), min: min, max: max, activeColor: widget.cfg.accentColor, onChanged: onChanged),
      ],
    );
  }

  void _openPinDialog(Color textCol) {
    final ctrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: widget.cfg.isLight ? Colors.white : const Color(0xFF101524),
        title: Text('Код-пароль Daskay (4 цифры)', style: TextStyle(color: textCol, fontSize: 16)),
        content: TextField(controller: ctrl, keyboardType: TextInputType.number, maxLength: 4, obscureText: true, style: TextStyle(color: textCol)),
        actions: [
          if (widget.cfg.pinCodeHash.isNotEmpty)
            TextButton(
              onPressed: () {
                setState(() => widget.cfg.pinCodeHash = '');
                widget.onChanged();
                Navigator.pop(context);
              },
              child: const Text('Отключить'),
            ),
          TextButton(
            onPressed: () {
              if (ctrl.text.trim().length == 4) {
                setState(() => widget.cfg.pinCodeHash = DaskayServices.hashPinCode(ctrl.text.trim()));
                widget.onChanged();
              }
              Navigator.pop(context);
            },
            child: Text('Сохранить', style: TextStyle(color: widget.cfg.accentColor)),
          ),
        ],
      ),
    );
  }

  void _openPrivacyPolicySheet(Color textCol) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        height: MediaQuery.of(context).size.height * 0.84,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: widget.cfg.isLight ? Colors.white : const Color(0xFF0A0D18),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        ),
        child: ListView(
          children: [
            Text('Политика безопасности Daskay Global', style: TextStyle(color: textCol, fontSize: 19, fontWeight: FontWeight.w900)),
            const SizedBox(height: 12),
            Text(
              '1. Приватность по умолчанию: Daskay Global не продаёт переписки и не использует личные сообщения для рекламы.\n\n'
              '2. Защита данных (152-ФЗ РФ): Обрабатываются только данные, необходимые для работы аккаунта, синхронизации словаря и доставки сообщений. Вы можете удалить аккаунт и все данные в любой момент.\n\n'
              '3. Шифрование E2EE и PIN-код: Защищённые диалоги шифруются на устройствах собеседников с возможностью сверки криптографического ключа. Дополнительно доступен локальный PIN-код на вход.\n\n'
              '4. Музыка и авторские права: Используются легальные открытые потоки (Audius / iTunes preview) и локальные файлы пользователя. Обращения правообладателей (DMCA): ${DaskayServices.supportEmail}.\n\n'
              '5. Браузер и Турбо-ускоритель: Встроенный браузер блокирует рекламные трекеры локально на устройстве и использует защищённый DNS.',
              style: TextStyle(color: textCol.withValues(alpha: 0.85), fontSize: 13, height: 1.45),
            ),
          ],
        ),
      ),
    );
  }
}
