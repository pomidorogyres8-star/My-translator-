import 'package:flutter/material.dart';
import 'models.dart';

class DictTab extends StatefulWidget {
  final Color topColor;
  final double cornerRadius;
  final List<ChatMessage> favorites;
  final String notes;
  final int totalMessages;
  final int totalWords;
  final int totalCalls;
  final bool isRu;
  final Function(String text, bool isEn) onSpeak;
  final Function(String id) onRemoveFavorite;
  final Function(String id) onTogglePin;
  final Function(String newNotes) onSaveNotes;

  const DictTab({
    super.key,
    required this.topColor,
    required this.cornerRadius,
    required this.favorites,
    required this.notes,
    required this.totalMessages,
    required this.totalWords,
    required this.totalCalls,
    required this.isRu,
    required this.onSpeak,
    required this.onRemoveFavorite,
    required this.onTogglePin,
    required this.onSaveNotes,
  });

  @override
  State<DictTab> createState() => _DictTabState();
}

class _DictTabState extends State<DictTab> {
  late TextEditingController _notesCtrl;

  @override
  void initState() {
    super.initState();
    _notesCtrl = TextEditingController(text: widget.notes);
  }

  @override
  Widget build(BuildContext context) {
    final ru = widget.isRu;
    final sorted = [...widget.favorites]
      ..sort((a, b) => (b.pinned ? 1 : 0).compareTo(a.pinned ? 1 : 0));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        Text(
          ru ? 'Статистика общения' : 'Activity Stats',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        Row(
          children: [
            _statCard(ru ? 'Фраз' : 'Phrases', '${widget.totalMessages}'),
            const SizedBox(width: 8),
            _statCard(ru ? 'Слов' : 'Words', '${widget.totalWords}'),
            const SizedBox(width: 8),
            _statCard(ru ? 'Звонков' : 'Calls', '${widget.totalCalls}'),
          ],
        ),
        const SizedBox(height: 18),
        Text(
          ru ? 'Личные заметки' : 'Personal Notes',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        TextField(
          controller: _notesCtrl,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: ru
                ? 'Запишите важные адреса, слова или номера...'
                : 'Save important addresses, words or numbers...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(widget.cornerRadius)),
          ),
          onChanged: widget.onSaveNotes,
        ),
        const SizedBox(height: 18),
        Text(
          ru ? 'Личный словарик' : 'Saved Dictionary',
          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold),
        ),
        const SizedBox(height: 8),
        if (sorted.isEmpty)
          Text(
            ru
                ? 'Нажмите звёздочку на любом сообщении в чате, чтобы сохранить и закрепить его здесь.'
                : 'Tap the star on any chat message to save and pin it here.',
            style: const TextStyle(color: Colors.grey),
          )
        else
          ...sorted.map((m) => Card(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(widget.cornerRadius),
                  side: m.pinned ? BorderSide(color: widget.topColor, width: 1.5) : BorderSide.none,
                ),
                child: ListTile(
                  leading: IconButton(
                    icon: Icon(
                      m.pinned ? Icons.push_pin : Icons.push_pin_outlined,
                      color: m.pinned ? widget.topColor : Colors.grey,
                      size: 20,
                    ),
                    tooltip: ru ? 'Закрепить сверху' : 'Pin to top',
                    onPressed: () => widget.onTogglePin(m.id),
                  ),
                  title: Text(m.orig, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text(m.trans),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        icon: Icon(Icons.volume_up, color: widget.topColor),
                        onPressed: () => widget.onSpeak(m.trans, !m.isEn),
                      ),
                      IconButton(
                        icon: Icon(Icons.delete_outline, color: widget.topColor.withValues(alpha: 0.7)),
                        onPressed: () => widget.onRemoveFavorite(m.id),
                      ),
                    ],
                  ),
                ),
              )),
      ],
    );
  }

  Widget _statCard(String label, String val) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          color: widget.topColor.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(widget.cornerRadius),
        ),
        child: Column(
          children: [
            Text(val, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: widget.topColor)),
            Text(label, style: const TextStyle(fontSize: 12)),
          ],
        ),
      ),
    );
  }
}
