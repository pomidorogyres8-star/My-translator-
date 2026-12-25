import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:url_launcher/url_launcher.dart';
import 'models.dart';
import 'dialogs.dart';
import 'services.dart';

class SettingsTab extends StatefulWidget {
  final Color bgColor;
  final Color enBubble;
  final Color ruBubble;
  final Color topColor;
  final Color textColor;
  final String? wallpaperPath;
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
  final String? avatarPath;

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

  final Function(Color bg, Color en, Color ru, Color top, Color txt) onColorsChanged;
  final Function(String? path) onWallpaperChanged;
  final Function(double radius, double font, int style, bool transFirst) onStyleChanged;
  final Function(bool dnd, bool textOnly, String pin, bool ruLang) onPrivacyChanged;
  final Function(String name, String tag, String? avatar) onProfileChanged;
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
    required this.avatarPath,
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
    required this.onColorsChanged,
    required this.onWallpaperChanged,
    required this.onStyleChanged,
    required this.onPrivacyChanged,
    required this.onProfileChanged,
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
  late TextEditingController _pinCtrl;
  late TextEditingController _nameCtrl;
  late TextEditingController _tagCtrl;
  String _statusMsg = '';

  @override
  void initState() {
    super.initState();
    _pinCtrl = TextEditingController(text: widget.pinCode);
    _nameCtrl = TextEditingController(text: widget.userName);
    _tagCtrl = TextEditingController(text: widget.userTag);
  }
  void _showPrivacyPolicy() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(widget.isRu ? 'Политика конфиденциальности' : 'Privacy Policy'),
        content: SingleChildScrollView(
          child: Text(
            widget.isRu
                ? '1. Приложение Duskay обрабатывает голосовые и текстовые сообщения исключительно для выполнения перевода.\n\n'
                    '2. История переписок, профиль, словарик, заметки и настройки сохраняются локально в памяти вашего устройства.\n\n'
                    '3. Геолокация передаётся собеседнику только после вашего явного нажатия кнопки отправки координат.\n\n'
                    '4. Аудио- и видеозвонки проходят через защищённые комнаты WebRTC без сохранения записей на сервере.'
                : '1. Duskay processes voice and text messages strictly for translation.\n\n'
                    '2. Chat history, profile, dictionary, notes and settings are stored locally on your device.\n\n'
                    '3. Location is shared only when you explicitly tap the send location button.\n\n'
                    '4. Audio and video calls run through encrypted WebRTC rooms without server recording.',
          ),
        ),
        actions: [
          ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('OK')),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ru = widget.isRu;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Профиль пользователя
        Text(ru ? 'Мой профиль 👤' : 'My Profile 👤', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Row(
          children: [
            GestureDetector(
              onTap: () async {
                final res = await FilePicker.platform.pickFiles(type: FileType.image);
                if (res != null && res.files.single.path != null) {
                  widget.onProfileChanged(widget.userName, widget.userTag, res.files.single.path);
                }
              },
              child: CircleAvatar(
                radius: 32,
                backgroundColor: widget.topColor,
                backgroundImage: (widget.avatarPath != null && File(widget.avatarPath!).existsSync())
                    ? FileImage(File(widget.avatarPath!))
                    : null,
                child: (widget.avatarPath == null || !File(widget.avatarPath!).existsSync())
                    ? const Icon(Icons.camera_alt, color: Colors.white)
                    : null,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                children: [
                  TextField(
                    controller: _nameCtrl,
                    decoration: InputDecoration(labelText: ru ? 'Имя / Ник' : 'Display Name', isDense: true),
                    onChanged: (v) => widget.onProfileChanged(v, widget.userTag, widget.avatarPath),
                  ),
                  TextField(
                    controller: _tagCtrl,
                    decoration: const InputDecoration(labelText: '@username', isDense: true),
                    onChanged: (v) => widget.onProfileChanged(widget.userName, v, widget.avatarPath),
                  ),
                ],
              ),
            ),
          ],
        ),
        const Divider(height: 24),

        // Язык интерфейса и приватность
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(ru ? 'Язык интерфейса: Русский (выкл = English)' : 'Interface Language: English (on = Русский)'),
          value: ru,
          onChanged: (v) => widget.onPrivacyChanged(widget.doNotDisturb, widget.textOnlyMode, widget.pinCode, v),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(ru ? 'Не беспокоить (без звука)' : 'Do Not Disturb (Mute)'),
          value: widget.doNotDisturb,
          onChanged: (v) => widget.onPrivacyChanged(v, widget.textOnlyMode, widget.pinCode, ru),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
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
          ),
          onChanged: (v) => widget.onPrivacyChanged(widget.doNotDisturb, widget.textOnlyMode, v.trim(), ru),
        ),
        const Divider(),

        // Дизайн в стиле Telegram, обои и цвет текста
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(ru ? 'Темы и Обои 🎨' : 'Themes & Wallpaper 🎨', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            BouncyButton(
              color: widget.topColor,
              radius: widget.cornerRadius,
              onTap: widget.onStartDragMode,
              child: Text(ru ? 'Подвинуть кнопки ✥' : 'Move Buttons ✥', style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          children: [
            ActionChip(
              label: const Text('TG Classic'),
              onPressed: () => widget.onColorsChanged(const Color(0xFFE7EBF0), const Color(0xFFFFFFFF), const Color(0xFFEEFFDE), const Color(0xFF517DA2), const Color(0xFF111827)),
            ),
            ActionChip(
              label: const Text('TG Night'),
              onPressed: () => widget.onColorsChanged(const Color(0xFF0E1621), const Color(0xFF182533), const Color(0xFF2B5278), const Color(0xFF17212B), const Color(0xFFFFFFFF)),
            ),
            ActionChip(
              label: const Text('Tinted Dark'),
              onPressed: () => widget.onColorsChanged(const Color(0xFF12101A), const Color(0xFF1F1B2E), const Color(0xFF3B286D), const Color(0xFF6D28D9), const Color(0xFFF3F4F6)),
            ),
            ActionChip(
              label: const Text('Mint'),
              onPressed: () => widget.onColorsChanged(const Color(0xFFECFDF5), const Color(0xFFFFFFFF), const Color(0xFFA7F3D0), const Color(0xFF059669), const Color(0xFF064E3B)),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => showColorWheelDialog(
                  context: context,
                  title: ru ? 'Цвет фона' : 'Background Color',
                  current: widget.bgColor,
                  onApply: (c) => widget.onColorsChanged(c, widget.enBubble, widget.ruBubble, widget.topColor, widget.textColor),
                ),
                child: Text(ru ? 'Круг: Фон' : 'Wheel: BG'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () => showColorWheelDialog(
                  context: context,
                  title: ru ? 'Цвет текста' : 'Text Color',
                  current: widget.textColor,
                  onApply: (c) => widget.onColorsChanged(widget.bgColor, widget.enBubble, widget.ruBubble, widget.topColor, c),
                ),
                child: Text(ru ? 'Круг: Текст' : 'Wheel: Text'),
              ),
            ),
          ],
        ),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => showColorWheelDialog(
                  context: context,
                  title: ru ? 'Карточка Англ' : 'EN Bubble',
                  current: widget.enBubble,
                  onApply: (c) => widget.onColorsChanged(widget.bgColor, c, widget.ruBubble, widget.topColor, widget.textColor),
                ),
                child: Text(ru ? 'Круг: Англ' : 'Wheel: EN'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () => showColorWheelDialog(
                  context: context,
                  title: ru ? 'Карточка Русс' : 'RU Bubble',
                  current: widget.ruBubble,
                  onApply: (c) => widget.onColorsChanged(widget.bgColor, widget.enBubble, c, widget.topColor, widget.textColor),
                ),
                child: Text(ru ? 'Круг: Русс' : 'Wheel: RU'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.wallpaper),
                label: Text(ru ? 'Свои обои из галереи' : 'Gallery Wallpaper'),
                onPressed: () async {
                  final res = await FilePicker.platform.pickFiles(type: FileType.image);
                  if (res != null && res.files.single.path != null) {
                    widget.onWallpaperChanged(res.files.single.path);
                  }
                },
              ),
            ),
            if (widget.wallpaperPath != null)
              IconButton(
                icon: const Icon(Icons.close, color: Colors.red),
                onPressed: () => widget.onWallpaperChanged(null),
              ),
          ],
        ),
        const SizedBox(height: 8),
        Wrap(
          spacing: 6,
          children: [
            ChoiceChip(label: Text(ru ? 'Заливка' : 'Solid'), selected: widget.cardStyle == 0, onSelected: (_) => widget.onStyleChanged(widget.cornerRadius, widget.fontSize, 0, widget.translationFirst)),
            ChoiceChip(label: Text(ru ? 'Стекло' : 'Glass'), selected: widget.cardStyle == 1, onSelected: (_) => widget.onStyleChanged(widget.cornerRadius, widget.fontSize, 1, widget.translationFirst)),
            ChoiceChip(label: Text(ru ? 'Неон-контур' : 'Neon'), selected: widget.cardStyle == 2, onSelected: (_) => widget.onStyleChanged(widget.cornerRadius, widget.fontSize, 2, widget.translationFirst)),
            ChoiceChip(label: Text(ru ? 'Градиент' : 'Gradient'), selected: widget.cardStyle == 3, onSelected: (_) => widget.onStyleChanged(widget.cornerRadius, widget.fontSize, 3, widget.translationFirst)),
            ChoiceChip(label: Text(ru ? 'Полоса' : 'Minimal'), selected: widget.cardStyle == 4, onSelected: (_) => widget.onStyleChanged(widget.cornerRadius, widget.fontSize, 4, widget.translationFirst)),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: Text(ru ? 'Перевод сверху (крупно)' : 'Translation on top'),
          value: widget.translationFirst,
          onChanged: (v) => widget.onStyleChanged(widget.cornerRadius, widget.fontSize, widget.cardStyle, v),
        ),
        Text('${ru ? "Углы" : "Radius"}: ${widget.cornerRadius.round()} • ${ru ? "Шрифт" : "Font"}: ${widget.fontSize.round()}'),
        Slider(value: widget.cornerRadius, min: 2, max: 32, onChanged: (v) => widget.onStyleChanged(v, widget.fontSize, widget.cardStyle, widget.translationFirst)),
        Slider(value: widget.fontSize, min: 13, max: 24, onChanged: (v) => widget.onStyleChanged(widget.cornerRadius, v, widget.cardStyle, widget.translationFirst)),
        const Divider(),

        // Голоса с именами и пресет из файла БЕЗ API-ключа
        Text(ru ? 'Голоса и Офлайн-база 🎙' : 'Voices & Offline 🎙', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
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
        const SizedBox(height: 8),
        BouncyButton(
          color: widget.topColor,
          radius: widget.cornerRadius,
          onTap: () async {
            final picked = await FilePicker.platform.pickFiles(type: FileType.any);
            if (picked == null || picked.files.single.path == null) return;
            final profile = await DuskayServices.createLocalVoiceProfile(picked.files.single.path!);
            if (profile != null) {
              setState(() => _statusMsg = '${ru ? "Создан пресет голоса" : "Voice preset created"}: ${profile['name']}');
              widget.onLocalVoiceChanged(profile['name'], profile['pitch'], profile['rate'], true);
            }
          },
          child: Center(
            child: Text(
              widget.localVoiceName != null
                  ? '${ru ? "Мой голос" : "My Voice"}: ${widget.localVoiceName} ✔'
                  : (ru ? 'Загрузить файл голоса (без API-ключа)' : 'Load Voice File (No API Key)'),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        if (_statusMsg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_statusMsg, style: TextStyle(color: widget.topColor, fontSize: 12))),
        if (widget.localVoiceName != null)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: Text(ru ? 'Использовать тембр из файла' : 'Use file voice preset'),
            value: widget.useLocalVoice,
            onChanged: (v) => widget.onLocalVoiceChanged(widget.localVoiceName, 1.0, 0.5, v),
          ),
        const SizedBox(height: 10),
        BouncyButton(
          color: widget.offlineDownloaded ? Colors.green : widget.topColor,
          radius: widget.cornerRadius,
          onTap: widget.onDownloadOffline,
          child: Center(
            child: Text(
              widget.isDownloadingOffline
                  ? (ru ? 'Скачиваю базу (~60 МБ)...' : 'Downloading (~60 MB)...')
                  : (widget.offlineDownloaded ? (ru ? 'Офлайн-база EN/RU готова ✔' : 'Offline EN/RU Ready ✔') : (ru ? 'Скачать офлайн-базу EN/RU' : 'Download Offline EN/RU')),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const Divider(),

        // Бэкап, сброс настроек, политика и письмо автору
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
                icon: const Icon(Icons.restore, color: Colors.red),
                label: Text(ru ? 'Сброс настроек' : 'Reset All', style: const TextStyle(color: Colors.red)),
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
            launchUrl(Uri.parse('mailto:$mail?subject=Duskay%20Feedback'));
          },
        ),
        TextButton(onPressed: _showPrivacyPolicy, child: Text(ru ? 'Политика конфиденциальности' : 'Privacy Policy')),
      ],
    );
  }
}
