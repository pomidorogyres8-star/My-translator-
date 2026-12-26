import 'package:flutter/material.dart';
import 'models.dart';
import 'stickers_rewards.dart';
import 'dialogs.dart';

class DictTab extends StatefulWidget {
  final Color topColor;
  final double cornerRadius;
  final List<ChatMessage> favorites;
  final String notes;
  final int totalMessages;
  final int totalWords;
  final int totalCalls;
  final int streakDays;
  final bool isRu;
  final Function(String, bool) onSpeak;
  final Function(String) onRemoveFavorite;
  final Function(String) onTogglePin;
  final Function(String) onSaveNotes;

  const DictTab({
    super.key,
    required this.topColor,
    required this.cornerRadius,
    required this.favorites,
    required this.notes,
    required this.totalMessages,
    required this.totalWords,
    required this.totalCalls,
    required this.streakDays,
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
  String _query = '';

  @override
  void initState() {
    super.initState();
    _notesCtrl = TextEditingController(text: widget.notes);
  }

  @override
  void dispose() {
    _notesCtrl.dispose();
    super.dispose();
  }

  void _openFlashcards() {
    if (widget.favorites.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isRu
              ? 'Добавьте фразы в словарь звёздочкой в чате'
              : 'Star some phrases in chat first'),
        ),
      );
      return;
    }
    int idx = 0;
    bool showBack = false;
    showDaskayGlassDialog(
      context: context,
      child: StatefulBuilder(
        builder: (ctx, setLocal) {
          final item = widget.favorites[idx % widget.favorites.length];
          return Material(
            color: Colors.transparent,
            child: DaskayGlassBox(
              accent: widget.topColor,
              glow: true,
              margin: const EdgeInsets.all(20),
              padding: const EdgeInsets.all(22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text('FLASHCARDS ✦ ${idx + 1}/${widget.favorites.length}', style: TextStyle(color: widget.topColor, fontSize: 11, fontWeight: FontWeight.bold)),
                      IconButton(
                        icon: const Icon(Icons.close, color: Colors.white70),
                        onPressed: () => Navigator.pop(ctx),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  GestureDetector(
                    onTap: () => setLocal(() => showBack = !showBack),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 240),
                      padding: const EdgeInsets.all(24),
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.06),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: widget.topColor.withValues(alpha: 0.5)),
                      ),
                      child: Column(
                        children: [
                          Text(
                            showBack ? item.trans : item.orig,
                            textAlign: TextAlign.center,
                            style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 10),
                          Text(
                            widget.isRu ? 'Нажми на карточку, чтобы перевернуть' : 'Tap card to flip',
                            style: const TextStyle(color: Colors.white38, fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      IconButton.filled(
                        style: IconButton.styleFrom(backgroundColor: Colors.white12),
                        icon: Icon(Icons.volume_up_rounded, color: widget.topColor),
                        onPressed: () => widget.onSpeak(item.trans, !item.isEn),
                      ),
                      FilledButton(
                        style: FilledButton.styleFrom(backgroundColor: widget.topColor),
                        onPressed: () => setLocal(() {
                          idx++;
                          showBack = false;
                        }),
                        child: Text(widget.isRu ? 'Следующая ✦' : 'Next ✦'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final sorted = [...widget.favorites]..sort((a, b) => (b.pinned ? 1 : 0).compareTo(a.pinned ? 1 : 0));
    final list = sorted
        .where((m) => m.orig.toLowerCase().contains(_query.toLowerCase()) || m.trans.toLowerCase().contains(_query.toLowerCase()))
        .toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 100),
      children: [
        DaskayGlassBox(
          accent: widget.topColor,
          glow: true,
          padding: const EdgeInsets.all(14),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _stat('${widget.streakDays}d ✦', widget.isRu ? 'Серия' : 'Streak'),
                  _stat('${widget.totalWords}', widget.isRu ? 'Слов' : 'Words'),
                  _stat('${widget.favorites.length}', widget.isRu ? 'Словарь' : 'Saved'),
                  _stat('${widget.totalCalls}', widget.isRu ? 'Пати' : 'Calls'),
                ],
              ),
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  style: FilledButton.styleFrom(backgroundColor: widget.topColor),
                  onPressed: _openFlashcards,
                  icon: const Icon(Icons.style_rounded, size: 18),
                  label: Text(widget.isRu ? 'Тренировка карточек (Flashcards ✦)' : 'Practice Flashcards ✦'),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        TextField(
          style: const TextStyle(color: Colors.white, fontSize: 13),
          decoration: InputDecoration(
            hintText: widget.isRu ? 'Поиск в словаре...' : 'Search dictionary...',
            hintStyle: const TextStyle(color: Colors.white38),
            prefixIcon: Icon(Icons.search_rounded, color: widget.topColor),
            filled: true,
            fillColor: Colors.white.withValues(alpha: 0.06),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none),
          ),
          onChanged: (v) => setState(() => _query = v),
        ),
        const SizedBox(height: 10),
        if (list.isEmpty)
          Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Text(
                widget.isRu ? 'Нажми звёздочку на фразе в чате' : 'Tap star on a phrase in chat',
                style: const TextStyle(color: Colors.white54),
              ),
            ),
          )
        else
          ...list.map(
            (m) => DaskayGlassBox(
              accent: widget.topColor,
              glow: m.pinned,
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(m.orig, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                        const SizedBox(height: 2),
                        Text(m.trans, style: TextStyle(color: widget.topColor, fontSize: 13)),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: Icon(m.pinned ? Icons.push_pin_rounded : Icons.push_pin_outlined, color: widget.topColor, size: 19),
                    onPressed: () => widget.onTogglePin(m.id),
                  ),
                  IconButton(
                    icon: Icon(Icons.volume_up_rounded, color: widget.topColor, size: 19),
                    onPressed: () => widget.onSpeak(m.trans, !m.isEn),
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete_outline_rounded, color: Colors.white54, size: 19),
                    onPressed: () => widget.onRemoveFavorite(m.id),
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 12),
        DaskayGlassBox(
          accent: widget.topColor,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.isRu ? 'Личные заметки' : 'Personal Notes', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              const SizedBox(height: 8),
              TextField(
                controller: _notesCtrl,
                maxLines: 3,
                style: const TextStyle(color: Colors.white, fontSize: 13),
                decoration: InputDecoration(
                  hintText: widget.isRu ? 'Запиши новые слова или идеи...' : 'Write new words or ideas...',
                  hintStyle: const TextStyle(color: Colors.white38),
                  filled: true,
                  fillColor: Colors.white.withValues(alpha: 0.05),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                ),
                onChanged: widget.onSaveNotes,
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stat(String val, String lbl) => Column(
        children: [
          Text(val, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: widget.topColor)),
          Text(lbl, style: const TextStyle(fontSize: 11, color: Colors.white60)),
        ],
      );
}
