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
  final Function(String text, bool isEn) onSpeak;
  final Function(String id) onRemoveFavorite;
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
    required this.onSpeak,
    required this.onRemoveFavorite,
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
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text('Статистика общения 📊', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Row(
          children: [
            _statCard('Фраз', '${widget.totalMessages}'),
            const SizedBox(width: 8),
            _statCard('Слов', '${widget.totalWords}'),
            const SizedBox(width: 8),
            _statCard('Звонков', '${widget.totalCalls}'),
          ],
        ),
        const SizedBox(height: 18),
        const Text('Личные заметки 📝', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        TextField(
          controller: _notesCtrl,
          maxLines: 3,
          decoration: InputDecoration(
            hintText: 'Запишите важные адреса, слова или номера...',
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(widget.cornerRadius)),
          ),
          onChanged: widget.onSaveNotes,
        ),
        const SizedBox(height: 18),
        const Text('Личный словарик ⭐', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (widget.favorites.isEmpty)
          const Text('Нажмите звёздочку ⭐ на любом сообщении в чате, чтобы сохранить его сюда.', style: TextStyle(color: Colors.grey))
        else
          ...widget.favorites.map((m) => Card(
                child: ListTile(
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
                        icon: const Icon(Icons.delete_outline, color: Colors.red),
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
