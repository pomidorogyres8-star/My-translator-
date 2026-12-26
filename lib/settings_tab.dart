import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'models.dart';
import 'dialogs.dart';
import 'services.dart';
import 'stickers_rewards.dart';

class SettingsTab extends StatefulWidget {
  final Color bgColor;
  final Color enBubble;
  final Color ruBubble;
  final Color topColor;
  final Color textColor;
  final String? wallpaperPath;
  final int wallpaperPattern;
  final double cornerRadius;
  final double fontSize;
  final int cardStyle;
  final bool translationFirst;
  final bool doNotDisturb;
  final bool textOnlyMode;
  final bool isRu;
  final String pinCode;

  final String userName;
  final String userTag;
  final String userStatus;
  final String? avatarPath;
  final int avatarPreset;
  final int avatarTint;
  final bool visibleInSearch;
  final List<String> blockedTags;
  final List<DaskayThemePreset> customThemes;
  final String rankTitle;

  final List<Map<String, String>> enVoices;
  final List<Map<String, String>> ruVoices;
  final String? selectedEnVoice;
  final String? selectedRuVoice;
  final double enRate;
  final double ruRate;

  final String? localVoiceName;
  final bool useLocalVoice;
  final bool offlineDownloaded;
  final bool isDownloadingOffline;
  final String offlineProgressText;

  final Function(Color bg, Color en, Color ru, Color top, Color txt) onColorsChanged;
  final Function(String? path, int pattern) onWallpaperChanged;
  final Function(double radius, double font, int style, bool transFirst) onStyleChanged;
  final Function(bool dnd, bool textOnly, String pin, bool ruLang) onPrivacyChanged;
  final Function(String name, String tag, String status, String? avatar, int preset, int tint) onProfileChanged;
  final Function(bool visible, List<String> blocked) onSocialPrivacyChanged;
  final Function(List<DaskayThemePreset> list) onCustomThemesChanged;
  final Function(String? enV, String? ruV, double enR, double ruR) onVoicesChanged;
  final Function(String? name, double pitch, double rate, bool use) onLocalVoiceChanged;
  final VoidCallback onDownloadOffline;
  final VoidCallback onStartDragMode;
  final VoidCallback onExportBackup;
  final VoidCallback onResetAll;

  const SettingsTab({
    super.key,
    required this.bgColor,
    required this.enBubble,
    required this.ruBubble,
    required this.topColor,
    required this.textColor,
    required this.wallpaperPath,
    required this.wallpaperPattern,
    required this.cornerRadius,
    required this.fontSize,
    required this.cardStyle,
    required this.translationFirst,
    required this.doNotDisturb,
    required this.textOnlyMode,
    required this.isRu,
    required this.pinCode,
    required this.userName,
    required this.userTag,
    required this.userStatus,
    required this.avatarPath,
    required this.avatarPreset,
    required this.avatarTint,
    required this.visibleInSearch,
    required this.blockedTags,
    required this.customThemes,
    required this.rankTitle,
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
    required this.onSocialPrivacyChanged,
    required this.onCustomThemesChanged,
    required this.onVoicesChanged,
    required this.onLocalVoiceChanged,
    required this.onDownloadOffline,
    required this.onStartDragMode,
    required this.onExportBackup,
    required this.onResetAll,
  });

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}
class _SettingsTabState extends State<SettingsTab> {
  int _cat = 0;
  late TextEditingController _pinCtrl;
  late TextEditingController _nameCtrl;
  late TextEditingController _tagCtrl;
  final TextEditingController _blockCtrl = TextEditingController();
  String _statusMsg = '';

  @override
  void initState() {
    super.initState();
    _pinCtrl = TextEditingController(text: widget.pinCode);
    _nameCtrl = TextEditingController(text: widget.userName);
    _tagCtrl = TextEditingController(text: widget.userTag);
  }

  void _showPrivacyPolicy() {
    final ru = widget.isRu;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          ru ? 'Политика и Правила Daskay (16+)' : 'Daskay Policy & Terms (16+)',
          style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
        ),
        content: SingleChildScrollView(
          child: Text(
            ru
                ? '1. Приложение Daskay предназначено для пользователей старше 16 лет.\n\n'
                    '2. Голосовые и текстовые сообщения обрабатываются исключительно для перевода и синхронизации вашей комнаты.\n\n'
                    '3. При включении видимости по @username ваша публичная визитка (ник, тег, статус, аватар) доступна для поиска другим пользователям. Вы можете скрыть её или полностью удалить с сервера в разделе Приватность.\n\n'
                    '4. Запрещены спам, оскорбления и выдача себя за других лиц. Используйте Чёрный список для блокировки нежелательных контактов.\n\n'
                    '5. Звонки проходят через защищённые комнаты WebRTC без записи на сервере.'
                : '1. Daskay is intended for users aged 16 and older.\n\n'
                    '2. Voice and text messages are processed strictly for translation and room sync.\n\n'
                    '3. When @username search visibility is enabled, your public card (name, tag, status, avatar) can be found by others. You can hide or permanently delete it in Privacy settings.\n\n'
                    '4. Spam, abuse, and impersonation are prohibited. Use the Blocklist to stop unwanted invites.\n\n'
                    '5. Calls run via encrypted WebRTC rooms without server recording.',
          ),
        ),
        actions: [
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: widget.topColor),
            onPressed: () => Navigator.pop(ctx),
            child: const Text('OK'),
          ),
        ],
      ),
    );
  }

  void _saveCustomThemeDialog() {
    final ctrl = TextEditingController();
    final ru = widget.isRu;
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(ru ? 'Сохранить свою тему' : 'Save Custom Theme', style: const TextStyle(fontSize: 18)),
        content: TextField(
          controller: ctrl,
          decoration: InputDecoration(hintText: ru ? 'Название темы...' : 'Theme name...'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ru ? 'Отмена' : 'Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: widget.topColor),
            onPressed: () {
              final name = ctrl.text.trim().isEmpty ? 'My Theme' : ctrl.text.trim();
              final preset = DaskayThemePreset(
                id: DateTime.now().millisecondsSinceEpoch.toString(),
                name: name,
                bg: widget.bgColor,
                enBubble: widget.enBubble,
                ruBubble: widget.ruBubble,
                top: widget.topColor,
                text: widget.textColor,
                patternIndex: widget.wallpaperPattern,
              );
              widget.onCustomThemesChanged([...widget.customThemes, preset]);
              Navigator.pop(ctx);
            },
            child: Text(ru ? 'Сохранить' : 'Save'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ru = widget.isRu;
    final statuses = ru
        ? ['🟢 В сети', '🎧 На чилле', '✈️ В дороге', '⚡ Перевожу', '🌙 Сплю']
        : ['🟢 Online', '🎧 Chilling', '✈️ Traveling', '⚡ Translating', '🌙 Sleeping'];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 96),
      children: [
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [widget.topColor, widget.topColor.withValues(alpha: 0.78)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(widget.cornerRadius),
          ),
          child: Row(
            children: [
              GestureDetector(
                onTap: () async {
                  final img = await ImagePicker().pickImage(source: ImageSource.gallery);
                  if (img != null) {
                    widget.onProfileChanged(widget.userName, widget.userTag, widget.userStatus, img.path, widget.avatarPreset, widget.avatarTint);
                  }
                },
                child: DaskayMascotAvatar(
                  filePath: widget.avatarPath,
                  presetIndex: widget.avatarPreset,
                  tintIndex: widget.avatarTint,
                  radius: 36,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.userName, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                    Text(widget.userTag, style: const TextStyle(color: Colors.white70, fontSize: 13)),
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(color: Colors.black26, borderRadius: BorderRadius.circular(10)),
                      child: Text(
                        '${widget.userStatus} • ${widget.rankTitle}',
                        style: const TextStyle(color: Colors.white, fontSize: 11),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              _catChip(0, Icons.person, ru ? 'Профиль' : 'Profile'),
              const SizedBox(width: 6),
              _catChip(1, Icons.palette, ru ? 'Темы и Обои' : 'Themes'),
              const SizedBox(width: 6),
              _catChip(2, Icons.mic, ru ? 'Голос и Офлайн' : 'Voice & Offline'),
              const SizedBox(width: 6),
              _catChip(3, Icons.shield, ru ? 'Приватность' : 'Privacy'),
            ],
          ),
        ),
        const SizedBox(height: 14),
        if (_cat == 0) ...[
          TextField(
            controller: _nameCtrl,
            decoration: InputDecoration(labelText: ru ? 'Имя / Ник' : 'Display Name', border: OutlineInputBorder(borderRadius: BorderRadius.circular(widget.cornerRadius)), isDense: true),
            onChanged: (v) => widget.onProfileChanged(v, widget.userTag, widget.userStatus, widget.avatarPath, widget.avatarPreset, widget.avatarTint),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _tagCtrl,
            decoration: InputDecoration(labelText: '@username', border: OutlineInputBorder(borderRadius: BorderRadius.circular(widget.cornerRadius)), isDense: true),
            onChanged: (v) => widget.onProfileChanged(widget.userName, v, widget.userStatus, widget.avatarPath, widget.avatarPreset, widget.avatarTint),
          ),
          const SizedBox(height: 12),
          Text(ru ? 'Статус активности:' : 'Activity Status:', style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: statuses.map((st) => ChoiceChip(
                  label: Text(st, style: const TextStyle(fontSize: 12)),
                  selected: widget.userStatus == st,
                  selectedColor: widget.topColor.withValues(alpha: 0.25),
                  onSelected: (_) => widget.onProfileChanged(widget.userName, widget.userTag, st, widget.avatarPath, widget.avatarPreset, widget.avatarTint),
                )).toList(),
          ),
          const SizedBox(height: 12),
          Text(ru ? 'Авторские аватарки Daskay:' : 'Daskay Avatars:', style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          SizedBox(
            height: 62,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              itemCount: 6,
              separatorBuilder: (_, __) => const SizedBox(width: 10),
              itemBuilder: (_, idx) => GestureDetector(
                onTap: () => widget.onProfileChanged(widget.userName, widget.userTag, widget.userStatus, null, idx, widget.avatarTint),
                child: Container(
                  padding: const EdgeInsets.all(2),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: (widget.avatarPath == null && widget.avatarPreset == idx) ? widget.topColor : Colors.transparent,
                      width: 2.5,
                    ),
                  ),
                  child: DaskayMascotAvatar(presetIndex: idx, tintIndex: widget.avatarTint, radius: 26),
                ),
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(ru ? 'Цветовой фильтр аватарки:' : 'Avatar Color Style:', style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: List.generate(daskayAvatarFilters.length, (i) {
              final f = daskayAvatarFilters[i];
              return ChoiceChip(
                label: Text(ru ? f.nameRu : f.nameEn, style: const TextStyle(fontSize: 11)),
                selected: widget.avatarTint == i,
                selectedColor: f.borderColor.withValues(alpha: 0.3),
                onSelected: (_) => widget.onProfileChanged(widget.userName, widget.userTag, widget.userStatus, widget.avatarPath, widget.avatarPreset, i),
              );
            }),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            icon: const Icon(Icons.photo_library),
            label: Text(ru ? 'Выбрать фото из галереи' : 'Pick Photo from Gallery'),
            onPressed: () async {
              final img = await ImagePicker().pickImage(source: ImageSource.gallery);
              if (img != null) {
                widget.onProfileChanged(widget.userName, widget.userTag, widget.userStatus, img.path, widget.avatarPreset, widget.avatarTint);
              }
            },
          ),
        ],

        if (_cat == 1) ...[
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(ru ? 'Темы оформления' : 'Themes', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              BouncyButton(
                color: widget.topColor,
                radius: widget.cornerRadius,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                onTap: widget.onStartDragMode,
                child: Text(ru ? 'Конструктор кнопок' : 'Edit Buttons', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 6,
            runSpacing: 6,
            children: [
              ActionChip(label: const Text('TG Classic'), onPressed: () => widget.onColorsChanged(const Color(0xFFE7EBF0), const Color(0xFFFFFFFF), const Color(0xFFEEFFDE), const Color(0xFF517DA2), const Color(0xFF111827))),
              ActionChip(label: const Text('TG Night'), onPressed: () => widget.onColorsChanged(const Color(0xFF0E1621), const Color(0xFF182533), const Color(0xFF2B5278), const Color(0xFF17212B), const Color(0xFFFFFFFF))),
              ActionChip(label: const Text('Daskay Abyss'), onPressed: () => widget.onColorsChanged(const Color(0xFF0F0E17), const Color(0xFF1A1829), const Color(0xFF2E234E), const Color(0xFF7C3AED), const Color(0xFFF8FAFC))),
              ActionChip(label: const Text('Graphite'), onPressed: () => widget.onColorsChanged(const Color(0xFF18181B), const Color(0xFF27272A), const Color(0xFF3F3F46), const Color(0xFF52525B), const Color(0xFFFAFAFA))),
              ActionChip(label: const Text('Emerald'), onPressed: () => widget.onColorsChanged(const Color(0xFFECFDF5), const Color(0xFFFFFFFF), const Color(0xFFA7F3D0), const Color(0xFF059669), const Color(0xFF064E3B))),
            

               
              ...widget.customThemes.map((DaskayThemePreset t) => InputChip(
                    label: Text(t.name),
                    onPressed: () {
                      widget.onColorsChanged(t.bg, t.enBubble, t.ruBubble, t.top, t.text);
                      widget.onWallpaperChanged(widget.wallpaperPath, t.patternIndex);
                    },
                    onDeleted: () => widget.onCustomThemesChanged(widget.customThemes.where((DaskayThemePreset x) => x.id != t.id).toList()),
                  )),
              ActionChip(

                avatar: const Icon(Icons.add, size: 16),
                label: Text(ru ? 'Сохранить свою' : 'Save Mine'),
                onPressed: _saveCustomThemeDialog,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: OutlinedButton(onPressed: () => showColorWheelDialog(context: context, title: ru ? 'Фон' : 'BG', current: widget.bgColor, onApply: (c) => widget.onColorsChanged(c, widget.enBubble, widget.ruBubble, widget.topColor, widget.textColor)), child: Text(ru ? 'Круг: Фон' : 'BG'))),
              const SizedBox(width: 6),
              Expanded(child: OutlinedButton(onPressed: () => showColorWheelDialog(context: context, title: ru ? 'Шапка' : 'Accent', current: widget.topColor, onApply: (c) => widget.onColorsChanged(widget.bgColor, widget.enBubble, widget.ruBubble, c, widget.textColor)), child: Text(ru ? 'Круг: Акцент' : 'Accent'))),
            ],
          ),
          Row(
            children: [
              Expanded(child: OutlinedButton(onPressed: () => showColorWheelDialog(context: context, title: 'EN', current: widget.enBubble, onApply: (c) => widget.onColorsChanged(widget.bgColor, c, widget.ruBubble, widget.topColor, widget.textColor)), child: const Text('EN Bubble'))),
              const SizedBox(width: 6),
              Expanded(child: OutlinedButton(onPressed: () => showColorWheelDialog(context: context, title: 'RU', current: widget.ruBubble, onApply: (c) => widget.onColorsChanged(widget.bgColor, widget.enBubble, c, widget.topColor, widget.textColor)), child: const Text('RU Bubble'))),
            ],
          ),
          const SizedBox(height: 10),
          Text(ru ? 'Узор обоев:' : 'Wallpaper Pattern:', style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 6),
          Wrap(
            spacing: 6,
            children: [
              ChoiceChip(label: Text(ru ? 'Нет' : 'None'), selected: widget.wallpaperPattern == 0, onSelected: (_) => widget.onWallpaperChanged(widget.wallpaperPath, 0)),
              ChoiceChip(label: const Text('Daskay Doodles'), selected: widget.wallpaperPattern == 1, onSelected: (_) => widget.onWallpaperChanged(widget.wallpaperPath, 1)),
              ChoiceChip(label: Text(ru ? 'Звёзды' : 'Stars'), selected: widget.wallpaperPattern == 2, onSelected: (_) => widget.onWallpaperChanged(widget.wallpaperPath, 2)),
              ChoiceChip(label: Text(ru ? 'Геометрия' : 'Grid'), selected: widget.wallpaperPattern == 3, onSelected: (_) => widget.onWallpaperChanged(widget.wallpaperPath, 3)),
              ChoiceChip(label: Text(ru ? 'Волны' : 'Waves'), selected: widget.wallpaperPattern == 4, onSelected: (_) => widget.onWallpaperChanged(widget.wallpaperPath, 4)),
            ],
          ),
          const SizedBox(height: 6),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.wallpaper),
                  label: Text(ru ? 'Фото-обои из галереи' : 'Gallery Wallpaper'),
                  onPressed: () async {
                    final img = await ImagePicker().pickImage(source: ImageSource.gallery);
                    if (img != null) widget.onWallpaperChanged(img.path, widget.wallpaperPattern);
                  },
                ),
              ),
              if (widget.wallpaperPath != null)
                IconButton(icon: const Icon(Icons.close), onPressed: () => widget.onWallpaperChanged(null, widget.wallpaperPattern)),
            ],
          ),
          const SizedBox(height: 6),
          Text('${ru ? "Углы" : "Radius"}: ${widget.cornerRadius.round()} • ${ru ? "Шрифт" : "Font"}: ${widget.fontSize.round()}'),
          Slider(activeColor: widget.topColor, value: widget.cornerRadius, min: 4, max: 30, onChanged: (v) => widget.onStyleChanged(v, widget.fontSize, widget.cardStyle, widget.translationFirst)),
          Slider(activeColor: widget.topColor, value: widget.fontSize, min: 13, max: 23, onChanged: (v) => widget.onStyleChanged(widget.cornerRadius, v, widget.cardStyle, widget.translationFirst)),
        ],
        if (_cat == 2) ...[
          Text(ru ? 'Голоса озвучки и Офлайн-база' : 'TTS Voices & Offline Base', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (widget.enVoices.isNotEmpty)
            DropdownButton<String>(
              isExpanded: true,
              value: widget.enVoices.any((v) => v['name'] == widget.selectedEnVoice) ? widget.selectedEnVoice : widget.enVoices.first['name'],
              items: widget.enVoices.map((v) => DropdownMenuItem(value: v['name'], child: Text(v['label'] ?? 'EN'))).toList(),
              onChanged: (val) => widget.onVoicesChanged(val, widget.selectedRuVoice, widget.enRate, widget.ruRate),
            ),
          if (widget.ruVoices.isNotEmpty)
            DropdownButton<String>(
              isExpanded: true,
              value: widget.ruVoices.any((v) => v['name'] == widget.selectedRuVoice) ? widget.selectedRuVoice : widget.ruVoices.first['name'],
              items: widget.ruVoices.map((v) => DropdownMenuItem(value: v['name'], child: Text(v['label'] ?? 'RU'))).toList(),
              onChanged: (val) => widget.onVoicesChanged(widget.selectedEnVoice, val, widget.enRate, widget.ruRate),
            ),
          const SizedBox(height: 10),
          BouncyButton(
            color: widget.topColor,
            radius: widget.cornerRadius,
            onTap: () async {
              final picked = await FilePicker.pickFiles(type: FileType.audio);
              if (picked.isEmpty || picked.first.path == null) return;
              final profile = await DaskayServices.createLocalVoiceProfile(picked.first.path!);
              if (profile != null) {
                setState(() => _statusMsg = '${ru ? "Создан пресет" : "Preset created"}: ${profile['name']}');
                widget.onLocalVoiceChanged(profile['name'], profile['pitch'], profile['rate'], true);
              }
            },
            child: Center(
              child: Text(
                widget.localVoiceName != null
                    ? '${ru ? "Мой голос" : "My Voice"}: ${widget.localVoiceName}'
                    : (ru ? 'Клонировать тембр из аудиофайла' : 'Voice Preset from Audio File'),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          if (_statusMsg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_statusMsg, style: TextStyle(color: widget.topColor, fontSize: 12))),
          if (widget.localVoiceName != null)
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              activeThumbColor: widget.topColor,
              title: Text(ru ? 'Использовать тембр из файла' : 'Use file voice preset'),
              value: widget.useLocalVoice,
              onChanged: (v) => widget.onLocalVoiceChanged(widget.localVoiceName, 1.0, 0.5, v),
            ),
          const SizedBox(height: 12),
          BouncyButton(
            color: widget.topColor,
            radius: widget.cornerRadius,
            onTap: widget.onDownloadOffline,
            child: Center(
              child: Text(
                widget.isDownloadingOffline
                    ? widget.offlineProgressText
                    : (widget.offlineDownloaded
                        ? (ru ? 'Офлайн-база EN/RU готова' : 'Offline EN/RU Ready')
                        : (ru ? 'Скачать офлайн-базу EN/RU (~60 МБ)' : 'Download Offline EN/RU (~60 MB)')),
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          if (widget.offlineProgressText.isNotEmpty && !widget.isDownloadingOffline)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(widget.offlineProgressText, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ),
        ],

        if (_cat == 3) ...[
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: widget.topColor,
            title: Text(ru ? 'Язык интерфейса: Русский (выкл = English)' : 'Language: English (on = Русский)'),
            value: ru,
            onChanged: (v) => widget.onPrivacyChanged(widget.doNotDisturb, widget.textOnlyMode, widget.pinCode, v),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: widget.topColor,
            title: Text(ru ? 'Видимость в поиске по @username' : 'Discoverable by @username'),
            value: widget.visibleInSearch,
            onChanged: (v) => widget.onSocialPrivacyChanged(v, widget.blockedTags),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: widget.topColor,
            title: Text(ru ? 'Не беспокоить (без звука)' : 'Do Not Disturb (Mute)'),
            value: widget.doNotDisturb,
            onChanged: (v) => widget.onPrivacyChanged(v, widget.textOnlyMode, widget.pinCode, ru),
          ),
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            activeThumbColor: widget.topColor,
            title: Text(ru ? 'Только текст (скрыть микрофоны)' : 'Text Only Mode'),
            value: widget.textOnlyMode,
            onChanged: (v) => widget.onPrivacyChanged(widget.doNotDisturb, v, widget.pinCode, ru),
          ),
          TextField(
            controller: _pinCtrl,
            keyboardType: TextInputType.number,
            maxLength: 4,
            decoration: InputDecoration(
              labelText: ru ? 'PIN-код на вход (пусто = выкл)' : 'App PIN Lock (empty = off)',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(widget.cornerRadius)),
              isDense: true,
            ),
            onChanged: (v) => widget.onPrivacyChanged(widget.doNotDisturb, widget.textOnlyMode, v.trim(), ru),
          ),
          const SizedBox(height: 8),
          Text(ru ? 'Чёрный список (@username):' : 'Blocked Users:', style: const TextStyle(fontWeight: FontWeight.bold)),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _blockCtrl,
                  decoration: InputDecoration(hintText: '@spammer', isDense: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(widget.cornerRadius))),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(
                onPressed: () {
                  if (_blockCtrl.text.trim().isEmpty) return;
                  final clean = DaskayServices.cleanTag(_blockCtrl.text);
                  _blockCtrl.clear();
                  widget.onSocialPrivacyChanged(widget.visibleInSearch, {...widget.blockedTags, clean}.toList());
                },
                child: Text(ru ? 'В ЧС' : 'Block'),
              ),
            ],
          ),
          Wrap(
            spacing: 6,
            children: widget.blockedTags.map((b) => Chip(
                  label: Text(b, style: const TextStyle(fontSize: 12)),
                  onDeleted: () => widget.onSocialPrivacyChanged(widget.visibleInSearch, widget.blockedTags.where((x) => x != b).toList()),
                )).toList(),
          ),
          const Divider(height: 24),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.backup),
                  label: Text(ru ? 'Бэкап чата' : 'Backup'),
                  onPressed: widget.onExportBackup,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  icon: const Icon(Icons.delete_forever),
                  label: Text(ru ? 'Удалить аккаунт' : 'Delete Data'),
                  onPressed: widget.onResetAll,
                ),
              ),
            ],
          ),
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Icon(Icons.mail_outline, color: widget.topColor),
            title: Text(ru ? 'Написать автору' : 'Email Author'),
            subtitle: const Text('marat.shakirow@mail.ru'),
            onTap: () {
              final mail = ['marat.shakirow', 'mail.ru'].join('@');
              launchUrl(Uri.parse('mailto:$mail?subject=Daskay%20Feedback'));
            },
          ),
          TextButton(
            onPressed: _showPrivacyPolicy,
            child: Text(ru ? 'Политика и Правила (16+)' : 'Policy & Terms (16+)'),
          ),
        ],
      ],
    );
  }

  Widget _catChip(int index, IconData icon, String label) {
    final sel = _cat == index;
    return ChoiceChip(
      avatar: Icon(icon, size: 16, color: sel ? Colors.white : widget.topColor),
      label: Text(
        label,
        style: TextStyle(color: sel ? Colors.white : null, fontWeight: FontWeight.bold, fontSize: 12),
      ),
      selected: sel,
      selectedColor: widget.topColor,
      onSelected: (_) => setState(() => _cat = index),
    );
  }
}
