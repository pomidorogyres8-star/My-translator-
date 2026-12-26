import 'dart:math';
import 'package:flutter/material.dart';
import 'models.dart';
import 'stickers_rewards.dart';

class _LessonItem {
  final String en;
  final String ru;
  final int level; // 0=Beginner, 1=Intermediate, 2=Expert
  const _LessonItem(this.en, this.ru, this.level);
}

const List<_LessonItem> _daskayCurriculum = [
  _LessonItem('Hello! How are you?', 'Привет! Как дела?', 0),
  _LessonItem('Thank you very much', 'Большое спасибо', 0),
  _LessonItem('Where is the station?', 'Где находится вокзал?', 0),
  _LessonItem('I would like a coffee', 'Я бы хотел кофе', 0),
  _LessonItem('Nice to meet you', 'Приятно познакомиться', 0),
  _LessonItem('Catch you later!', 'Увидимся позже!', 1),
  _LessonItem('That sounds awesome to me', 'Для меня это звучит круто', 1),
  _LessonItem('I am running a bit late', 'Я немного опаздываю', 1),
  _LessonItem('Let us grab a bite', 'Давай перекусим', 1),
  _LessonItem('No worries at all', 'Вообще не переживай', 1),
  _LessonItem('To be on the same page', 'Быть на одной волне', 2),
  _LessonItem('It is a piece of cake', 'Это проще простого', 2),
  _LessonItem('Break a leg tonight!', 'Ни пуха ни пера сегодня!', 2),
  _LessonItem('Hit the nail on the head', 'Попасть в самую точку', 2),
  _LessonItem('Once in a blue moon', 'Раз в сто лет (очень редко)', 2),
];

class DictTab extends StatefulWidget {
  final Color topColor;
  final bool isLight;
  final int surfaceMaterial;
  final List<ChatMessage> favorites;
  final String notes;
  final int totalMessages;
  final int totalWords;
  final bool isRu;
  final Function(String, bool) onSpeak;
  final Function(String) onRemoveFavorite;
  final Function(String) onSaveNotes;

  const DictTab({
    super.key,
    required this.topColor,
    this.isLight = false,
    this.surfaceMaterial = 0,
    required this.favorites,
    required this.notes,
    required this.totalMessages,
    required this.totalWords,
    required this.isRu,
    required this.onSpeak,
    required this.onRemoveFavorite,
    required this.onSaveNotes,
  });

  @override
  State<DictTab> createState() => _DictTabState();
}

class _DictTabState extends State<DictTab> {
  late TextEditingController _notesCtrl;
  bool _studyMode = false;
  bool _targetIsEn = true; // true = учить Английский, false = Learn Russian
  int _selectedLevel = 0; // 0=Начинающий, 1=Продвинутый, 2=Эксперт
  int _stepCount = 0;
  int _combo = 0;
  int _currentIdx = 0;
  final List<int> _spacedReviewQueue = [];
  String _feedback = '';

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

  void _startCourse(bool learnEnglish) {
    setState(() {
      _studyMode = true;
      _targetIsEn = learnEnglish;
      _stepCount = 0;
      _combo = 0;
      _feedback = '';
      _spacedReviewQueue.clear();
      _pickNextCard();
    });
  }

  void _pickNextCard() {
    if (_spacedReviewQueue.isNotEmpty && _stepCount > 0 && _stepCount % 4 == 0) {
      _currentIdx = _spacedReviewQueue.removeAt(0);
      return;
    }
    final pool = <int>[];
    for (int i = 0; i < _daskayCurriculum.length; i++) {
      if (_daskayCurriculum[i].level == _selectedLevel) pool.add(i);
    }
    if (pool.isEmpty) pool.add(0);
    _currentIdx = pool[Random().nextInt(pool.length)];
  }
  void _answerQuiz(String chosen) {
    final item = _daskayCurriculum[_currentIdx];
    final correct = _targetIsEn ? item.ru : item.en;
    setState(() {
      _stepCount++;
      if (chosen == correct) {
        _combo++;
        _feedback = widget.isRu ? '✦ Верно! Серия x$_combo' : '✦ Correct! Combo x$_combo';
        _spacedReviewQueue.add(_currentIdx);
        if (_combo >= 4 && _selectedLevel < 2) {
          _selectedLevel++;
          _feedback = widget.isRu ? '✦ Уровень повышен! Стало сложнее' : '✦ Level up! Difficulty increased';
        }
      } else {
        _combo = 0;
        _feedback = '${widget.isRu ? "Правильно:" : "Correct:"} $correct';
        _spacedReviewQueue.insert(0, _currentIdx);
      }
      _pickNextCard();
    });
  }

  @override
  Widget build(BuildContext context) {
    final txt = widget.isLight ? const Color(0xFF11131C) : Colors.white;
    final item = _daskayCurriculum[_currentIdx];
    final promptText = _targetIsEn ? item.en : item.ru;
    final correctAns = _targetIsEn ? item.ru : item.en;
    final options = <String>[correctAns];
    for (final other in _daskayCurriculum) {
      final candidate = _targetIsEn ? other.ru : other.en;
      if (!options.contains(candidate)) options.add(candidate);
      if (options.length == 4) break;
    }
    options.shuffle(Random(_currentIdx + _stepCount));

    final levels = widget.isRu ? ['Начинающий', 'Продвинутый', 'Эксперт'] : ['Beginner', 'Intermediate', 'Expert'];

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 110),
      children: [
        Text(widget.isRu ? 'Словарик и Обучение ✦' : 'Dictionary & Study ✦', style: TextStyle(color: txt, fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: GestureDetector(
                onTap: () => _startCourse(true),
                child: DaskayGlassBox(
                  accent: widget.topColor,
                  isLight: widget.isLight,
                  surfaceMaterial: widget.surfaceMaterial,
                  glow: _studyMode && _targetIsEn,
                  child: Center(
                    child: Text(widget.isRu ? 'Изучить Английский ✦' : 'Study English ✦', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: GestureDetector(
                onTap: () => _startCourse(false),
                child: DaskayGlassBox(
                  accent: const Color(0xFF34D399),
                  isLight: widget.isLight,
                  surfaceMaterial: widget.surfaceMaterial,
                  glow: _studyMode && !_targetIsEn,
                  child: Center(
                    child: Text('Learn Russian ✦', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 12)),
                  ),
                ),
              ),
            ),
          ],
        ),
        if (_studyMode) ...[
          const SizedBox(height: 12),
          DaskayGlassBox(
            accent: widget.topColor,
            isLight: widget.isLight,
            surfaceMaterial: widget.surfaceMaterial,
            glow: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Wrap(
                      spacing: 6,
                      children: List.generate(3, (lvl) => ChoiceChip(
                        label: Text(levels[lvl], style: const TextStyle(fontSize: 10)),
                        selected: _selectedLevel == lvl,
                        onSelected: (_) => setState(() {
                          _selectedLevel = lvl;
                          _pickNextCard();
                        }),
                      )),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded, color: txt.withValues(alpha: 0.6), size: 18),
                      onPressed: () => setState(() => _studyMode = false),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                Row(
                  children: [
                    Expanded(child: Text(promptText, style: TextStyle(color: txt, fontSize: 18, fontWeight: FontWeight.bold))),
                    IconButton(
                      icon: Icon(Icons.volume_up_rounded, color: widget.topColor),
                      onPressed: () => widget.onSpeak(promptText, _targetIsEn),
                    ),
                  ],
                ),
                if (_feedback.isNotEmpty) ...[
                  Text(_feedback, style: TextStyle(color: widget.topColor, fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                ],
                const SizedBox(height: 8),
                ...options.map((opt) => Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        foregroundColor: txt,
                        side: BorderSide(color: widget.topColor.withValues(alpha: 0.35)),
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      ),
                      onPressed: () => _answerQuiz(opt),
                      child: Text(opt, style: const TextStyle(fontSize: 13)),
                    ),
                  ),
                )),
              ],
            ),
          ),
        ],
        const SizedBox(height: 14),
        DaskayGlassBox(
          accent: widget.topColor,
          isLight: widget.isLight,
          surfaceMaterial: widget.surfaceMaterial,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(widget.isRu ? 'Заметки и идеи ☆' : 'Notes & Ideas ☆', style: TextStyle(color: txt, fontWeight: FontWeight.bold)),
              const SizedBox(height: 6),
              TextField(
                controller: _notesCtrl,
                maxLines: 3,
                autocorrect: true,
                enableSuggestions: true,
                style: TextStyle(color: txt, fontSize: 13),
                decoration: InputDecoration(
                  hintText: widget.isRu ? 'Запиши новые слова или мысли...' : 'Write new words or notes...',
                  hintStyle: TextStyle(color: txt.withValues(alpha: 0.4), fontSize: 12),
                  border: InputBorder.none,
                ),
                onChanged: widget.onSaveNotes,
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Text('${widget.isRu ? "Избранные переводы" : "Saved Translations"} (${widget.favorites.length})', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 14)),
        const SizedBox(height: 8),
        ...widget.favorites.map((m) => DaskayGlassBox(
          accent: widget.topColor,
          isLight: widget.isLight,
          surfaceMaterial: widget.surfaceMaterial,
          margin: const EdgeInsets.only(bottom: 8),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(m.orig, style: TextStyle(color: txt.withValues(alpha: 0.65), fontSize: 12)),
                    Text(m.trans, style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 14)),
                  ],
                ),
              ),
              IconButton(icon: Icon(Icons.volume_up_rounded, color: widget.topColor, size: 19), onPressed: () => widget.onSpeak(m.trans, !m.isEn)),
              IconButton(icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent, size: 19), onPressed: () => widget.onRemoveFavorite(m.id)),
            ],
          ),
        )),
      ],
    );
  }
}

