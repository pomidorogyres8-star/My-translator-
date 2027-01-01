import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'models.dart';
import 'stickers_rewards.dart';

class DaskayDictionaryBookTab extends StatefulWidget {
  final List<ChatMessage> pinnedWords;
  final Color accent;
  final bool isLight;
  final int streakDays;
  final ValueChanged<String> onSpeak;
  final ValueChanged<ChatMessage> onRemoveWord;
  final void Function(String orig, String trans, bool isEn) onAddManualWord;
  final VoidCallback onLessonCompleted;

  const DaskayDictionaryBookTab({
    super.key,
    required this.pinnedWords,
    required this.accent,
    required this.isLight,
    required this.streakDays,
    required this.onSpeak,
    required this.onRemoveWord,
    required this.onAddManualWord,
    required this.onLessonCompleted,
  });

  @override
  State<DaskayDictionaryBookTab> createState() => _DaskayDictionaryBookTabState();
}

class _DaskayDictionaryBookTabState extends State<DaskayDictionaryBookTab> {
  bool _bookOpened = false;
  int _pageIndex = 0;
  int _trainMode = 0; // 0 = Страницы, 1 = Карточки, 2 = Тест
  int _cardIdx = 0;
  bool _cardFlipped = false;
  int _quizIdx = 0;
  int _xpEarned = 0;

  static const List<(String, String)> _starterWords = [
    ('Beyond the horizon', 'За горизонтом'),
    ('Keep the rhythm', 'Держи ритм'),
    ('Liquid clarity', 'Жидкая чистота'),
    ('Midnight resonance', 'Ночной резонанс'),
    ('Stay fearless', 'Оставайся бесстрашным'),
    ('Crystal silence', 'Кристальная тишина'),
  ];

  List<(String, String, ChatMessage?)> get _allEntries {
    final list = <(String, String, ChatMessage?)>[];
    for (final m in widget.pinnedWords) {
      list.add((m.orig, m.trans, m));
    }
    for (final s in _starterWords) {
      list.add((s.$1, s.$2, null));
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final textCol = widget.isLight ? const Color(0xFF0F172A) : Colors.white;
    final topPad = MediaQuery.of(context).padding.top + 74;

    if (!_bookOpened) {
      return Center(
        child: Padding(
          padding: EdgeInsets.fromLTRB(28, topPad, 28, 125),
          child: GestureDetector(
            onTap: () {
              HapticFeedback.mediumImpact();
              setState(() => _bookOpened = true);
            },
            child: DaskayGlassBox(
              accent: widget.accent,
              isLight: widget.isLight,
              radius: 28,
              glow: true,
              padding: const EdgeInsets.all(24),
              child: AspectRatio(
                aspectRatio: 0.74,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('🔥 ${widget.streakDays} дн.', style: TextStyle(color: textCol, fontWeight: FontWeight.w800, fontSize: 14)),
                        Text('${_allEntries.length} слов', style: TextStyle(color: widget.accent, fontWeight: FontWeight.w700, fontSize: 13)),
                      ],
                    ),
                    Column(
                      children: [
                        Icon(Icons.auto_stories_rounded, color: widget.accent, size: 64),
                        const SizedBox(height: 14),
                        Text('Книга Словаря', style: TextStyle(color: textCol, fontSize: 22, fontWeight: FontWeight.w800)),
                        const SizedBox(height: 6),
                        Text('Daskay Language Codex', style: TextStyle(color: textCol.withValues(alpha: 0.6), fontSize: 12.5)),
                      ],
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                      decoration: BoxDecoration(
                        color: widget.accent.withValues(alpha: 0.24),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: widget.accent),
                      ),
                      child: Text('Нажмите, чтобы открыть', style: TextStyle(color: textCol, fontWeight: FontWeight.w700, fontSize: 13)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
    }

    return Padding(
      padding: EdgeInsets.fromLTRB(16, topPad, 16, 130),
      child: Column(
        children: [
          Row(
            children: [
              IconButton(
                visualDensity: VisualDensity.compact,
                icon: Icon(Icons.menu_book_rounded, color: widget.accent),
                onPressed: () => setState(() => _bookOpened = false),
              ),
              Expanded(
                child: SingleChildScrollView(
                  scrollDirection: Axis.horizontal,
                  child: Row(
                    children: [
                      _modePill('Страницы', 0, textCol),
                      const SizedBox(width: 6),
                      _modePill('Карточки', 1, textCol),
                      const SizedBox(width: 6),
                      _modePill('Тест', 2, textCol),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 10),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: widget.accent.withValues(alpha: 0.18),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text('+$_xpEarned XP', style: TextStyle(color: widget.accent, fontWeight: FontWeight.w800, fontSize: 12)),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              child: _trainMode == 0
                  ? _buildPagesView(textCol)
                  : (_trainMode == 1 ? _buildFlashcardsView(textCol) : _buildQuizView(textCol)),
            ),
          ),
        ],
      ),
    );
  }
  Widget _modePill(String label, int idx, Color textCol) {
    final sel = _trainMode == idx;
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _trainMode = idx);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 6),
        decoration: BoxDecoration(
          color: sel ? widget.accent.withValues(alpha: 0.25) : textCol.withValues(alpha: 0.06),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: sel ? widget.accent : Colors.transparent),
        ),
        child: Text(label, style: TextStyle(color: textCol, fontSize: 12, fontWeight: FontWeight.w700)),
      ),
    );
  }

  Widget _buildPagesView(Color textCol) {
    final entries = _allEntries;
    const perPage = 4;
    final totalPages = max(1, (entries.length / perPage).ceil());
    final safePage = _pageIndex.clamp(0, totalPages - 1);
    final pageItems = entries.skip(safePage * perPage).take(perPage).toList();

    return Column(
      key: const ValueKey('mode_pages'),
      children: [
        Expanded(
          child: GestureDetector(
            onHorizontalDragEnd: (d) {
              if ((d.primaryVelocity ?? 0) < -180 && safePage < totalPages - 1) {
                HapticFeedback.lightImpact();
                setState(() => _pageIndex = safePage + 1);
              } else if ((d.primaryVelocity ?? 0) > 180 && safePage > 0) {
                HapticFeedback.lightImpact();
                setState(() => _pageIndex = safePage - 1);
              }
            },
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 320),
              transitionBuilder: (child, anim) => FadeTransition(
                opacity: anim,
                child: ScaleTransition(scale: Tween<double>(begin: 0.96, end: 1.0).animate(anim), child: child),
              ),
              child: DaskayGlassBox(
                key: ValueKey('page_$safePage'),
                accent: widget.accent,
                isLight: widget.isLight,
                useRealBlur: false,
                child: ListView(
                  padding: EdgeInsets.zero,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('Страница ${safePage + 1} из $totalPages', style: TextStyle(color: textCol.withValues(alpha: 0.6), fontSize: 12)),
                        TextButton.icon(
                          onPressed: () => _openAddWordDialog(textCol),
                          icon: Icon(Icons.add, size: 16, color: widget.accent),
                          label: Text('Добавить', style: TextStyle(color: widget.accent, fontSize: 12)),
                        ),
                      ],
                    ),
                    for (final item in pageItems)
                      Container(
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: textCol.withValues(alpha: 0.05),
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(item.$1, style: TextStyle(color: textCol, fontWeight: FontWeight.w700, fontSize: 14)),
                                  Text(item.$2, style: TextStyle(color: widget.accent, fontSize: 12.5)),
                                ],
                              ),
                            ),
                            IconButton(
                              icon: Icon(Icons.volume_up_rounded, color: textCol, size: 20),
                              onPressed: () => widget.onSpeak(item.$1),
                            ),
                            if (item.$3 != null)
                              IconButton(
                                icon: Icon(Icons.delete_outline_rounded, color: textCol.withValues(alpha: 0.5), size: 19),
                                onPressed: () => widget.onRemoveWord(item.$3!),
                              ),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 10),
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            IconButton(
              icon: Icon(Icons.chevron_left_rounded, color: textCol),
              onPressed: safePage > 0 ? () => setState(() => _pageIndex = safePage - 1) : null,
            ),
            for (int p = 0; p < totalPages; p++)
              GestureDetector(
                onTap: () => setState(() => _pageIndex = p),
                child: Container(
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                    color: p == safePage ? widget.accent : textCol.withValues(alpha: 0.08),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text('${p + 1}', style: TextStyle(color: p == safePage ? Colors.black : textCol, fontWeight: FontWeight.w700, fontSize: 12)),
                ),
              ),
            IconButton(
              icon: Icon(Icons.chevron_right_rounded, color: textCol),
              onPressed: safePage < totalPages - 1 ? () => setState(() => _pageIndex = safePage + 1) : null,
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildFlashcardsView(Color textCol) {
    final entries = _allEntries;
    final item = entries[_cardIdx % entries.length];
    return Column(
      key: const ValueKey('mode_cards'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        GestureDetector(
          onTap: () {
            HapticFeedback.lightImpact();
            setState(() => _cardFlipped = !_cardFlipped);
          },
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 280),
            transitionBuilder: (child, anim) => ScaleTransition(scale: anim, child: FadeTransition(opacity: anim, child: child)),
            child: DaskayGlassBox(
              key: ValueKey('card_${_cardIdx}_$_cardFlipped'),
              accent: widget.accent,
              isLight: widget.isLight,
              padding: const EdgeInsets.all(28),
              child: SizedBox(
                width: double.infinity,
                height: 180,
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(_cardFlipped ? 'ПЕРЕВОД' : 'ФРАЗА (нажми, чтобы перевернуть)', style: TextStyle(color: textCol.withValues(alpha: 0.55), fontSize: 11)),
                    const SizedBox(height: 14),
                    Text(_cardFlipped ? item.$2 : item.$1, textAlign: TextAlign.center, style: TextStyle(color: textCol, fontSize: 20, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceEvenly,
          children: [
            DaskayGlassButton(
              onTap: () => setState(() {
                _cardFlipped = false;
                _cardIdx++;
              }),
              accent: widget.accent,
              isLight: widget.isLight,
              child: Text('Повторить', style: TextStyle(color: textCol, fontWeight: FontWeight.w700)),
            ),
            DaskayGlassButton(
              onTap: () {
                setState(() {
                  _xpEarned += 15;
                  _cardFlipped = false;
                  _cardIdx++;
                });
                widget.onLessonCompleted();
              },
              accent: widget.accent,
              isLight: widget.isLight,
              filled: true,
              child: Text('Знаю (+15 XP)', style: TextStyle(color: textCol, fontWeight: FontWeight.w700)),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildQuizView(Color textCol) {
    final entries = _allEntries;
    final cur = entries[_quizIdx % entries.length];
    final options = <String>{cur.$2};
    int k = 1;
    while (options.length < min(4, entries.length)) {
      options.add(entries[(_quizIdx + k) % entries.length].$2);
      k++;
    }
    final shuffled = options.toList()..sort();

    return Column(
      key: const ValueKey('mode_quiz'),
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Text('Выбери точный перевод:', style: TextStyle(color: textCol.withValues(alpha: 0.65), fontSize: 12.5)),
        const SizedBox(height: 8),
        Text(cur.$1, textAlign: TextAlign.center, style: TextStyle(color: textCol, fontSize: 21, fontWeight: FontWeight.w800)),
        const SizedBox(height: 18),
        for (final opt in shuffled)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: SizedBox(
              width: double.infinity,
              child: DaskayGlassButton(
                onTap: () {
                  if (opt == cur.$2) {
                    setState(() {
                      _xpEarned += 20;
                      _quizIdx++;
                    });
                    widget.onLessonCompleted();
                  } else {
                    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Почти! Попробуй другой вариант')));
                  }
                },
                accent: widget.accent,
                isLight: widget.isLight,
                child: Text(opt, textAlign: TextAlign.center, style: TextStyle(color: textCol, fontWeight: FontWeight.w700)),
              ),
            ),
          ),
      ],
    );
  }

  void _openAddWordDialog(Color textCol) {
    final oCtrl = TextEditingController();
    final tCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: widget.isLight ? Colors.white : const Color(0xFF101524),
        title: Text('Новое слово в Книгу', style: TextStyle(color: textCol)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: oCtrl, style: TextStyle(color: textCol), decoration: const InputDecoration(hintText: 'Слово или фраза')),
            const SizedBox(height: 8),
            TextField(controller: tCtrl, style: TextStyle(color: textCol), decoration: const InputDecoration(hintText: 'Перевод')),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () {
              if (oCtrl.text.trim().isNotEmpty && tCtrl.text.trim().isNotEmpty) {
                widget.onAddManualWord(oCtrl.text.trim(), tCtrl.text.trim(), true);
              }
              Navigator.pop(context);
            },
            child: Text('Сохранить', style: TextStyle(color: widget.accent, fontWeight: FontWeight.w700)),
          ),
        ],
      ),
    );
  }
}

