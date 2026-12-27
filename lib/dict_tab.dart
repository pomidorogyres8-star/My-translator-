import 'dart:math';
import 'package:flutter/material.dart';
import 'models.dart';
import 'stickers_rewards.dart';

class DictLessonCard {
  final String level; // 'basic', 'chat', 'slang'
  final String en;
  final String transcription;
  final String ru;
  final String hint;
  final String exampleEn;
  final String exampleRu;

  const DictLessonCard({
    required this.level,
    required this.en,
    required this.transcription,
    required this.ru,
    required this.hint,
    required this.exampleEn,
    required this.exampleRu,
  });
}

const List<DictLessonCard> daskayCurriculum = [
  DictLessonCard(level: 'basic', en: 'Hello / Hey there', transcription: '[хэ-ло́у / хэй зэр]', ru: 'Привет / Приветствую', hint: 'Базовое приветствие на каждый день', exampleEn: 'Hey there, glad to see you!', exampleRu: 'Привет, рад тебя видеть!'),
  DictLessonCard(level: 'basic', en: 'Thank you so much', transcription: '[сэнк ю со́у мач]', ru: 'Огромное спасибо', hint: 'Усиливает обычное «Thank you»', exampleEn: 'Thank you so much for your help.', exampleRu: 'Огромное спасибо за твою помощь.'),
  DictLessonCard(level: 'basic', en: 'Excuse me / Sorry', transcription: '[икс-кью́з ми / со́ри]', ru: 'Извините / Прости', hint: 'Excuse me — привлечь внимание, Sorry — извиниться', exampleEn: 'Excuse me, where is the exit?', exampleRu: 'Извините, где выход?'),
  DictLessonCard(level: 'basic', en: 'Water / Coffee', transcription: '[во́тэр / ко́фи]', ru: 'Вода / Кофе', hint: 'Самые частые слова в кафе и дороге', exampleEn: 'Can I get a cup of coffee, please?', exampleRu: 'Можно мне чашку кофе, пожалуйста?'),
  DictLessonCard(level: 'basic', en: 'Time / Today / Tomorrow', transcription: '[тайм / ту-дэ́й / ту-мо́роу]', ru: 'Время / Сегодня / Завтра', hint: 'Три главных слова для планов', exampleEn: 'See you tomorrow at the same time.', exampleRu: 'Увидимся завтра в то же время.'),
  DictLessonCard(level: 'basic', en: 'I understand / Got it', transcription: '[ай ан-дэр-стэ́нд / гот ит]', ru: 'Я понимаю / Понял', hint: 'Короткое «Got it» звучит очень естественно', exampleEn: 'Got it, I will do it right now.', exampleRu: 'Понял, сделаю прямо сейчас.'),
  DictLessonCard(level: 'basic', en: 'How much is it?', transcription: '[ха́у мач из ит]', ru: 'Сколько это стоит?', hint: 'Используй в любом магазине или такси', exampleEn: 'How much is this jacket?', exampleRu: 'Сколько стоит эта куртка?'),
  DictLessonCard(level: 'basic', en: 'Help me please', transcription: '[хэлп ми плиз]', ru: 'Помоги мне, пожалуйста', hint: 'Прямая и вежливая просьба о помощи', exampleEn: 'Could you help me with this bag?', exampleRu: 'Не мог бы ты помочь мне с этой сумкой?'),
  DictLessonCard(level: 'chat', en: 'What have you been up to?', transcription: '[вот хэв ю бин ап ту]', ru: 'Чем занимался в последнее время?', hint: 'Лучше, чем школьное «How are you»', exampleEn: 'Long time no see! What have you been up to?', exampleRu: 'Давно не виделись! Чем занимался?'),
  DictLessonCard(level: 'chat', en: 'Sounds like a plan!', transcription: '[са́ундз лайк э плэн]', ru: 'Отличный план, договорились!', hint: 'Идеальный ответ, когда согласен на встречу', exampleEn: 'Meet at seven? Sounds like a plan!', exampleRu: 'Встретимся в семь? Договорились!'),
  DictLessonCard(level: 'chat', en: 'Take your time', transcription: '[тэйк ёр тайм]', ru: 'Не торопись, делай спокойно', hint: 'Означает «у тебя есть время, не спеши»', exampleEn: 'No rush at all, take your time.', exampleRu: 'Вообще без спешки, не торопись.'),
  DictLessonCard(level: 'chat', en: 'It makes sense', transcription: '[ит мэйкс сэнс]', ru: 'В этом есть смысл / Логично', hint: 'Говори, когда объяснение собеседника понятно', exampleEn: 'Yeah, that actually makes total sense.', exampleRu: 'Да, в этом действительно есть полный смысл.'),
  DictLessonCard(level: 'chat', en: 'I am on my way', transcription: '[ай эм он май вэй]', ru: 'Я уже в пути / Выезжаю', hint: 'В переписке часто пишут сокращённо OMW', exampleEn: 'Wait five minutes, I am on my way.', exampleRu: 'Подожди пять минут, я уже еду.'),
  DictLessonCard(level: 'chat', en: 'Let me know when you are free', transcription: '[лэт ми но́у вэн ю ар фри]', ru: 'Дай знать, когда освободишься', hint: 'Мягкий способ договориться о созвоне', exampleEn: 'Let me know when you are free to talk.', exampleRu: 'Дай знать, когда сможешь поговорить.'),
  DictLessonCard(level: 'slang', en: 'No big deal', transcription: '[но́у биг дил]', ru: 'Ничего страшного / Пустяки', hint: 'Говорят в ответ на извинения или благодарность', exampleEn: 'Don’t worry about it, no big deal!', exampleRu: 'Не переживай из-за этого, пустяки!'),
  DictLessonCard(level: 'slang', en: 'On the same page', transcription: '[он зэ сэйм пэйдж]', ru: 'На одной волне / Понимаем друг друга', hint: 'Буквально «на одной странице»', exampleEn: 'Glad we are on the same page here.', exampleRu: 'Рад, что мы здесь на одной волне.'),
  DictLessonCard(level: 'slang', en: 'Breathtaking', transcription: '[брэ́т-тэйкинг]', ru: 'Захватывающий дух / Невероятный', hint: 'Про вид, музыку или мощный дизайн', exampleEn: 'The night view from the roof is breathtaking.', exampleRu: 'Ночной вид с крыши просто захватывает дух.'),
  DictLessonCard(level: 'slang', en: 'Nail it', transcription: '[нэйл ит]', ru: 'Сделать блестяще / Попасть в точку', hint: 'Похвала за крутой результат', exampleEn: 'You totally nailed that presentation!', exampleRu: 'Ты просто блестяще провёл презентацию!'),
  DictLessonCard(level: 'slang', en: 'Vibe check', transcription: '[вайб чэк]', ru: 'Проверка атмосферы и настроения', hint: 'Популярный молодёжный сленг', exampleEn: 'This new track passes the vibe check.', exampleRu: 'Этот новый трек точно попадает в вайб.'),
  DictLessonCard(level: 'slang', en: 'Keep me posted', transcription: '[кип ми по́устид]', ru: 'Держи меня в курсе', hint: 'Просьба сообщать новости по делу', exampleEn: 'Keep me posted on how the launch goes.', exampleRu: 'Держи меня в курсе, как идёт запуск.'),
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
  final Function(String text, bool isEn) onSpeak;
  final ValueChanged<String> onRemoveFavorite;
  final ValueChanged<String> onSaveNotes;

  const DictTab({
    super.key,
    required this.topColor,
    required this.isLight,
    required this.surfaceMaterial,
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
  int _mode = 0; // 0: Самоучитель, 1: Тренажёр (Тест + Сборка фраз), 2: Избранное и Заметки
  String _levelFilter = 'all';
  final Set<int> _revealedHints = {};
  final Set<String> _learnedWords = {};
  int _quizIndex = 0;
  int _quizScore = 0;
  int _quizSubMode = 0; // 0: 4 варианта, 1: Сборка фразы по словам
  final List<String> _builtPhrase = [];
  late TextEditingController _notesCtrl;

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

  @override
  Widget build(BuildContext context) {
    final txt = widget.isLight ? const Color(0xFF11131C) : Colors.white;
    final filtered = _levelFilter == 'all'
        ? daskayCurriculum
        : daskayCurriculum.where((c) => c.level == _levelFilter).toList();

    final rank = widget.totalWords >= 250
        ? (widget.isRu ? 'Носитель' : 'Native')
        : (widget.totalWords >= 80
            ? (widget.isRu ? 'Полиглот' : 'Polyglot')
            : (widget.isRu ? 'Собеседник' : 'Explorer'));

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 108),
      children: [
        DaskayGlassBox(
          accent: widget.topColor,
          isLight: widget.isLight,
          surfaceMaterial: widget.surfaceMaterial,
          glow: true,
          child: Row(
            children: [
              DaskayLiveSymbol(symbolType: 'star', color: widget.topColor, size: 28),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(widget.isRu ? 'Академия языка • $rank' : 'Language Hub • $rank', style: TextStyle(color: txt, fontSize: 16, fontWeight: FontWeight.bold)),
                    Text(
                      widget.isRu
                          ? 'Выучено карточек: ${_learnedWords.length} / ${daskayCurriculum.length} • Слов в чатах: ${widget.totalWords}'
                          : 'Mastered: ${_learnedWords.length} / ${daskayCurriculum.length} • Chat words: ${widget.totalWords}',
                      style: TextStyle(color: txt.withValues(alpha: 0.65), fontSize: 11),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: DaskayButton(
                accent: widget.topColor,
                primary: _mode == 0,
                padding: const EdgeInsets.symmetric(vertical: 10),
                onTap: () => setState(() => _mode = 0),
                child: Center(child: Text(widget.isRu ? 'Самоучитель' : 'Lessons', style: const TextStyle(fontSize: 12))),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: DaskayButton(
                accent: widget.topColor,
                primary: _mode == 1,
                padding: const EdgeInsets.symmetric(vertical: 10),
                onTap: () => setState(() => _mode = 1),
                child: Center(child: Text(widget.isRu ? 'Тренажёр' : 'Practice', style: const TextStyle(fontSize: 12))),
              ),
            ),
            const SizedBox(width: 6),
            Expanded(
              child: DaskayButton(
                accent: widget.topColor,
                primary: _mode == 2,
                padding: const EdgeInsets.symmetric(vertical: 10),
                onTap: () => setState(() => _mode = 2),
                child: Center(child: Text(widget.isRu ? 'Мои слова' : 'Saved', style: const TextStyle(fontSize: 12))),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        if (_mode == 0) ...[
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                ('all', widget.isRu ? 'Все темы' : 'All'),
                ('basic', widget.isRu ? 'Новичок (База)' : 'Beginner'),
                ('chat', widget.isRu ? 'Разговорный' : 'Conversational'),
                ('slang', widget.isRu ? 'Сленг и Идиомы' : 'Slang & Idioms'),
              ].map((lv) => Padding(
                padding: const EdgeInsets.only(right: 6),
                child: DaskayButton(
                  accent: widget.topColor,
                  primary: _levelFilter == lv.$1,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
                  onTap: () => setState(() => _levelFilter = lv.$1),
                  child: Text(lv.$2, style: const TextStyle(fontSize: 11)),
                ),
              )).toList(),
            ),
          ),
          const SizedBox(height: 10),
          ...List.generate(filtered.length, (idx) {
            final item = filtered[idx];
            final hintOpen = _revealedHints.contains(idx);
            final learned = _learnedWords.contains(item.en);
            return DaskayGlassBox(
              accent: widget.topColor,
              isLight: widget.isLight,
              surfaceMaterial: widget.surfaceMaterial,
              glow: learned,
              margin: const EdgeInsets.only(bottom: 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(child: Text(item.en, style: TextStyle(color: txt, fontSize: 16, fontWeight: FontWeight.bold))),
                      IconButton(
                        icon: Icon(Icons.volume_up_rounded, color: widget.topColor, size: 20),
                        onPressed: () => widget.onSpeak(item.en, true),
                      ),
                    ],
                  ),
                  Text(item.transcription, style: TextStyle(color: widget.topColor, fontSize: 12, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 4),
                  Text(item.ru, style: TextStyle(color: txt.withValues(alpha: 0.85), fontSize: 14)),
                  const SizedBox(height: 8),
                  if (hintOpen)
                    Container(
                      padding: const EdgeInsets.all(10),
                      margin: const EdgeInsets.only(bottom: 8),
                      decoration: BoxDecoration(color: widget.topColor.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('${widget.isRu ? 'Подсказка' : 'Hint'}: ${item.hint}', style: TextStyle(color: txt, fontSize: 12, fontWeight: FontWeight.w600)),
                          const SizedBox(height: 4),
                          Text('${item.exampleEn} — ${item.exampleRu}', style: TextStyle(color: txt.withValues(alpha: 0.72), fontSize: 11)),
                        ],
                      ),
                    ),
                  Row(
                    children: [
                      DaskayButton(
                        accent: widget.topColor,
                        primary: false,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        onTap: () => setState(() {
                          if (hintOpen) _revealedHints.remove(idx); else _revealedHints.add(idx);
                        }),
                        child: Text(hintOpen ? (widget.isRu ? 'Скрыть подсказку' : 'Hide Hint') : (widget.isRu ? 'Подсказка' : 'Hint'), style: const TextStyle(fontSize: 11)),
                      ),
                      const SizedBox(width: 8),
                      DaskayButton(
                        accent: widget.topColor,
                        primary: learned,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                        onTap: () => setState(() {
                          if (learned) _learnedWords.remove(item.en); else _learnedWords.add(item.en);
                        }),
                        child: Text(learned ? (widget.isRu ? 'Выучено' : 'Mastered') : (widget.isRu ? 'Отметить выученным' : 'Mark Learned'), style: const TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                ],
              ),
            );
          }),
        ] else if (_mode == 1) ...[
          Row(
            children: [
              Expanded(
                child: DaskayButton(
                  accent: widget.topColor,
                  primary: _quizSubMode == 0,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  onTap: () => setState(() => _quizSubMode = 0),
                  child: Center(child: Text(widget.isRu ? 'Тест (4 варианта)' : '4-Choice Quiz', style: const TextStyle(fontSize: 11))),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: DaskayButton(
                  accent: widget.topColor,
                  primary: _quizSubMode == 1,
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  onTap: () => setState(() { _quizSubMode = 1; _builtPhrase.clear(); }),
                  child: Center(child: Text(widget.isRu ? 'Собери фразу' : 'Build Sentence', style: const TextStyle(fontSize: 11))),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Builder(builder: (ctx) {
            final q = daskayCurriculum[_quizIndex % daskayCurriculum.length];
            if (_quizSubMode == 1) {
              final words = q.exampleEn.replaceAll(RegExp(r'[!?.,]'), '').split(' ');
              final shuffled = [...words]..shuffle(Random(_quizIndex + 5));
              final userSentence = _builtPhrase.join(' ');
              final isDone = userSentence.toLowerCase() == words.join(' ').toLowerCase();
              return DaskayGlassBox(
                accent: widget.topColor,
                isLight: widget.isLight,
                surfaceMaterial: widget.surfaceMaterial,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('${widget.isRu ? 'Соберите перевод' : 'Translate'}: «${q.exampleRu}»', style: TextStyle(color: txt, fontSize: 15, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      constraints: const BoxConstraints(minHeight: 46),
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(color: widget.topColor.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(14)),
                      child: Text(userSentence.isEmpty ? (widget.isRu ? 'Нажимайте на слова ниже...' : 'Tap words below...') : userSentence, style: TextStyle(color: txt, fontSize: 14, fontWeight: FontWeight.w600)),
                    ),
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: shuffled.map((w) => DaskayButton(
                        accent: widget.topColor,
                        primary: false,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                        onTap: () => setState(() => _builtPhrase.add(w)),
                        child: Text(w, style: const TextStyle(fontSize: 12)),
                      )).toList(),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        DaskayButton(
                          accent: widget.topColor,
                          primary: false,
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                          onTap: () => setState(() => _builtPhrase.clear()),
                          child: Text(widget.isRu ? 'Сброс' : 'Clear', style: const TextStyle(fontSize: 12)),
                        ),
                        const SizedBox(width: 8),
                        if (isDone)
                          DaskayButton(
                            accent: widget.topColor,
                            primary: true,
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                            onTap: () {
                              widget.onSpeak(q.exampleEn, true);
                              setState(() {
                                _quizScore++;
                                _quizIndex++;
                                _builtPhrase.clear();
                              });
                            },
                            child: Text(widget.isRu ? 'Верно! Дальше' : 'Correct! Next', style: const TextStyle(fontSize: 12)),
                          ),
                      ],
                    ),
                  ],
                ),
              );
            }

            final options = [
              q.ru,
              daskayCurriculum[(_quizIndex + 3) % daskayCurriculum.length].ru,
              daskayCurriculum[(_quizIndex + 7) % daskayCurriculum.length].ru,
              daskayCurriculum[(_quizIndex + 11) % daskayCurriculum.length].ru,
            ]..shuffle(Random(_quizIndex + 1));

            return DaskayGlassBox(
              accent: widget.topColor,
              isLight: widget.isLight,
              surfaceMaterial: widget.surfaceMaterial,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('${widget.isRu ? 'Счёт серии' : 'Streak Score'}: $_quizScore', style: TextStyle(color: widget.topColor, fontWeight: FontWeight.bold, fontSize: 12)),
                  const SizedBox(height: 6),
                  Text(q.en, style: TextStyle(color: txt, fontSize: 20, fontWeight: FontWeight.bold)),
                  Text(q.transcription, style: TextStyle(color: txt.withValues(alpha: 0.6), fontSize: 12)),
                  const SizedBox(height: 12),
                  ...options.map((opt) => Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: SizedBox(
                      width: double.infinity,
                      child: DaskayButton(
                        accent: widget.topColor,
                        primary: false,
                        onTap: () {
                          if (opt == q.ru) {
                            widget.onSpeak(q.en, true);
                            setState(() {
                              _quizScore++;
                              _quizIndex++;
                            });
                          }
                        },
                        child: Text(opt, style: const TextStyle(fontSize: 13)),
                      ),
                    ),
                  )),
                ],
              ),
            );
          }),
        ] else ...[
          DaskayGlassBox(
            accent: widget.topColor,
            isLight: widget.isLight,
            surfaceMaterial: widget.surfaceMaterial,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(widget.isRu ? 'Личные заметки и конспект' : 'Personal Study Notes', style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 15)),
                const SizedBox(height: 8),
                TextField(
                  controller: _notesCtrl,
                  maxLines: 4,
                  style: TextStyle(color: txt, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: widget.isRu ? 'Запишите важные правила или фразы...' : 'Write rules or phrases...',
                    hintStyle: TextStyle(color: txt.withValues(alpha: 0.4)),
                    border: InputBorder.none,
                  ),
                  onChanged: widget.onSaveNotes,
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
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
                      Text(m.orig, style: TextStyle(color: txt, fontWeight: FontWeight.bold, fontSize: 14)),
                      Text(m.trans, style: TextStyle(color: widget.topColor, fontSize: 13)),
                    ],
                  ),
                ),
                IconButton(icon: Icon(Icons.volume_up_rounded, color: widget.topColor), onPressed: () => widget.onSpeak(m.orig, m.isEn)),
                IconButton(icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent), onPressed: () => widget.onRemoveFavorite(m.id)),
              ],
            ),
          )),
        ],
      ],
    );
  }
}
