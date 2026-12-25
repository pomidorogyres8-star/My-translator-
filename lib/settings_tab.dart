import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'models.dart';
import 'dialogs.dart';
import 'services.dart';

class SettingsTab extends StatefulWidget {
  final Color bgColor;
  final Color enBubble;
  final Color ruBubble;
  final Color topColor;
  final double cornerRadius;
  final double fontSize;
  final int cardStyle;
  final bool translationFirst;
  final bool doNotDisturb;
  final bool textOnlyMode;
  final String pinCode;

  final List<Map<String, String>> enVoices;
  final List<Map<String, String>> ruVoices;
  final String? selectedEnVoice;
  final String? selectedRuVoice;
  final double enRate;
  final double ruRate;

  final String elevenApiKey;
  final String? clonedVoiceId;
  final bool useClonedVoice;
  final bool offlineDownloaded;
  final bool isDownloadingOffline;

  final Function(Color bg, Color en, Color ru, Color top) onColorsChanged;
  final Function(double radius, double font, int style, bool transFirst) onStyleChanged;
  final Function(bool dnd, bool textOnly, String pin) onPrivacyChanged;
  final Function(String? enV, String? ruV, double enR, double ruR) onVoicesChanged;
  final Function(String key, String? cloneId, bool useClone) onCloneChanged;
  final VoidCallback onDownloadOffline;
  final VoidCallback onStartDragMode;
  final VoidCallback onExportBackup;
  final VoidCallback onClearChat;
  final Function(String text, bool isEn) onTestSpeak;

  const SettingsTab({
    super.key,
    required this.bgColor,
    required this.enBubble,
    required this.ruBubble,
    required this.topColor,
    required this.cornerRadius,
    required this.fontSize,
    required this.cardStyle,
    required this.translationFirst,
    required this.doNotDisturb,
    required this.textOnlyMode,
    required this.pinCode,
    required this.enVoices,
    required this.ruVoices,
    required this.selectedEnVoice,
    required this.selectedRuVoice,
    required this.enRate,
    required this.ruRate,
    required this.elevenApiKey,
    required this.clonedVoiceId,
    required this.useClonedVoice,
    required this.offlineDownloaded,
    required this.isDownloadingOffline,
    required this.onColorsChanged,
    required this.onStyleChanged,
    required this.onPrivacyChanged,
    required this.onVoicesChanged,
    required this.onCloneChanged,
    required this.onDownloadOffline,
    required this.onStartDragMode,
    required this.onExportBackup,
    required this.onClearChat,
    required this.onTestSpeak,
  });

  @override
  State<SettingsTab> createState() => _SettingsTabState();
}

class _SettingsTabState extends State<SettingsTab> {
  late TextEditingController _keyCtrl;
  late TextEditingController _pinCtrl;
  bool _isCloning = false;
  String _statusMsg = '';

  @override
  void initState() {
    super.initState();
    _keyCtrl = TextEditingController(text: widget.elevenApiKey);
    _pinCtrl = TextEditingController(text: widget.pinCode);
  }

  void _showPrivacyPolicy() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Политика конфиденциальности'),
        content: const SingleChildScrollView(
          child: Text(
            '1. Приложение Duskay обрабатывает голосовые и текстовые сообщения исключительно для выполнения перевода.\n\n'
            '2. История переписок, личный словарик, заметки и настройки сохраняются локально в памяти вашего устройства.\n\n'
            '3. Геолокация передаётся собеседнику только после вашего явного нажатия кнопки отправки координат.\n\n'
            '4. Аудио- и видеозвонки проходят через защищённые комнаты WebRTC без сохранения записей на сервере.',
          ),
        ),
        actions: [
          ElevatedButton(onPressed: () => Navigator.pop(ctx), child: const Text('Понятно')),
        ],
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Режимы и Приватность 🔒', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Не беспокоить (без озвучки)'),
          value: widget.doNotDisturb,
          onChanged: (v) => widget.onPrivacyChanged(v, widget.textOnlyMode, widget.pinCode),
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Только текст (скрыть микрофоны)'),
          value: widget.textOnlyMode,
          onChanged: (v) => widget.onPrivacyChanged(widget.doNotDisturb, v, widget.pinCode),
        ),
        TextField(
          controller: _pinCtrl,
          keyboardType: TextInputType.number,
          maxLength: 4,
          decoration: InputDecoration(
            labelText: 'PIN-код на вход (оставьте пустым чтобы выключить)',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(widget.cornerRadius)),
          ),
          onChanged: (v) => widget.onPrivacyChanged(widget.doNotDisturb, widget.textOnlyMode, v.trim()),
        ),
        const Divider(),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text('Дизайн и Карточки 🎨', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
            BouncyButton(
              color: widget.topColor,
              radius: widget.cornerRadius,
              onTap: widget.onStartDragMode,
              child: const Text('Подвинуть кнопки ✥', style: TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          children: [
            ActionChip(
              label: const Text('Океан'),
              onPressed: () => widget.onColorsChanged(const Color(0xFFF4F6F9), const Color(0xFFE0F2FE), const Color(0xFFDCFCE7), const Color(0xFF0284C7)),
            ),
            ActionChip(
              label: const Text('Ночь'),
              onPressed: () => widget.onColorsChanged(const Color(0xFF0F172A), const Color(0xFF1E293B), const Color(0xFF312E81), const Color(0xFF7C3AED)),
            ),
            ActionChip(
              label: const Text('Песок'),
              onPressed: () => widget.onColorsChanged(const Color(0xFFFFFBEB), const Color(0xFFFEF3C7), const Color(0xFFFCE7F3), const Color(0xFFD97706)),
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
                  title: 'Цвет фона',
                  current: widget.bgColor,
                  onApply: (c) => widget.onColorsChanged(c, widget.enBubble, widget.ruBubble, widget.topColor),
                ),
                child: const Text('Круг: Фон'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () => showColorWheelDialog(
                  context: context,
                  title: 'Цвет шапки',
                  current: widget.topColor,
                  onApply: (c) => widget.onColorsChanged(widget.bgColor, widget.enBubble, widget.ruBubble, c),
                ),
                child: const Text('Круг: Шапка'),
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
                  title: 'Карточка Англ',
                  current: widget.enBubble,
                  onApply: (c) => widget.onColorsChanged(widget.bgColor, c, widget.ruBubble, widget.topColor),
                ),
                child: const Text('Круг: Англ'),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton(
                onPressed: () => showColorWheelDialog(
                  context: context,
                  title: 'Карточка Русс',
                  current: widget.ruBubble,
                  onApply: (c) => widget.onColorsChanged(widget.bgColor, widget.enBubble, c, widget.topColor),
                ),
                child: const Text('Круг: Русс'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            ChoiceChip(label: const Text('Заливка'), selected: widget.cardStyle == 0, onSelected: (_) => widget.onStyleChanged(widget.cornerRadius, widget.fontSize, 0, widget.translationFirst)),
            const SizedBox(width: 8),
            ChoiceChip(label: const Text('Стекло'), selected: widget.cardStyle == 1, onSelected: (_) => widget.onStyleChanged(widget.cornerRadius, widget.fontSize, 1, widget.translationFirst)),
            const SizedBox(width: 8),
            ChoiceChip(label: const Text('Контур'), selected: widget.cardStyle == 2, onSelected: (_) => widget.onStyleChanged(widget.cornerRadius, widget.fontSize, 2, widget.translationFirst)),
          ],
        ),
        SwitchListTile(
          contentPadding: EdgeInsets.zero,
          title: const Text('Перевод сверху (крупно)'),
          value: widget.translationFirst,
          onChanged: (v) => widget.onStyleChanged(widget.cornerRadius, widget.fontSize, widget.cardStyle, v),
        ),
        Text('Скругление: ${widget.cornerRadius.round()} • Шрифт: ${widget.fontSize.round()}'),
        Slider(value: widget.cornerRadius, min: 2, max: 32, onChanged: (v) => widget.onStyleChanged(v, widget.fontSize, widget.cardStyle, widget.translationFirst)),
        Slider(value: widget.fontSize, min: 13, max: 24, onChanged: (v) => widget.onStyleChanged(widget.cornerRadius, v, widget.cardStyle, widget.translationFirst)),
        const Divider(),
        const Text('Голоса и Офлайн-база 🎙', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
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
        TextField(
          controller: _keyCtrl,
          decoration: const InputDecoration(hintText: 'ElevenLabs API Key (для своего голоса)', border: OutlineInputBorder(), isDense: true),
          onChanged: (v) => widget.onCloneChanged(v.trim(), widget.clonedVoiceId, widget.useClonedVoice),
        ),
        const SizedBox(height: 8),
        BouncyButton(
          color: widget.topColor,
          radius: widget.cornerRadius,
          onTap: () async {
            if (_isCloning) return;
            final picked = await FilePicker.platform.pickFiles(type: FileType.any);
            if (picked == null || picked.files.single.path == null) return;
            if (widget.elevenApiKey.isEmpty) {
              setState(() => _statusMsg = 'Файл выбран! Введите API Key выше.');
              return;
            }
            setState(() {
              _isCloning = true;
              _statusMsg = 'Клонирую голос...';
            });
            final id = await DuskayServices.cloneVoiceFromFile(apiKey: widget.elevenApiKey, filePath: picked.files.single.path!);
            setState(() {
              _isCloning = false;
              _statusMsg = id != null ? 'Голос загружен ✔' : 'Ошибка API ключа';
            });
            if (id != null) widget.onCloneChanged(widget.elevenApiKey, id, true);
          },
          child: Center(
            child: Text(
              _isCloning ? 'Загрузка...' : (widget.clonedVoiceId != null ? 'Свой голос загружен ✔' : 'Загрузить файл голоса (MP3/WAV)'),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        if (_statusMsg.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_statusMsg, style: TextStyle(color: widget.topColor))),
        if (widget.clonedVoiceId != null)
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            title: const Text('Озвучивать моим голосом'),
            value: widget.useClonedVoice,
            onChanged: (v) => widget.onCloneChanged(widget.elevenApiKey, widget.clonedVoiceId, v),
          ),
        const SizedBox(height: 10),
        BouncyButton(
          color: widget.offlineDownloaded ? Colors.green : widget.topColor,
          radius: widget.cornerRadius,
          onTap: widget.onDownloadOffline,
          child: Center(
            child: Text(
              widget.isDownloadingOffline ? 'Скачиваю базу (~60 МБ)...' : (widget.offlineDownloaded ? 'Офлайн-база EN/RU готова ✔' : 'Скачать офлайн-базу EN/RU'),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
            ),
          ),
        ),
        const Divider(),
        Row(
          children: [
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.backup),
                label: const Text('Бэкап чата'),
                onPressed: widget.onExportBackup,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: OutlinedButton.icon(
                icon: const Icon(Icons.delete_outline, color: Colors.red),
                label: const Text('Очистить чат', style: TextStyle(color: Colors.red)),
                onPressed: widget.onClearChat,
              ),
            ),
          ],
        ),
        TextButton(onPressed: _showPrivacyPolicy, child: const Text('Политика конфиденциальности')),
      ],
    );
  }
}
