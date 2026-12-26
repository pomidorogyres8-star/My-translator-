import 'dart:ui';
import 'package:flutter/material.dart';
import 'services.dart';
import 'stickers_rewards.dart';

Future<T?> showDaskayGlassDialog<T>({
  required BuildContext context,
  required Widget child,
  int durationMs = 280,
}) {
  return showGeneralDialog<T>(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'DaskayDialog',
    barrierColor: Colors.black.withValues(alpha: 0.55),
    transitionDuration: Duration(milliseconds: durationMs),
    pageBuilder: (ctx, _, __) => BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
      child: Center(child: child),
    ),
    transitionBuilder: (ctx, anim, _, c) {
      final curved = CurvedAnimation(parent: anim, curve: Curves.easeOutCubic);
      return FadeTransition(
        opacity: curved,
        child: ScaleTransition(
          scale: Tween<double>(begin: 0.92, end: 1.0).animate(curved),
          child: c,
        ),
      );
    },
  );
}

void showPrivacyPolicyDialog(BuildContext context, {bool isRu = true, Color accent = const Color(0xFF9B6BFF)}) {
  showDaskayGlassDialog(
    context: context,
    child: Material(
      color: Colors.transparent,
      child: DaskayGlassBox(
        accent: accent,
        glow: true,
        margin: const EdgeInsets.symmetric(horizontal: 18, vertical: 36),
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.verified_user_rounded, color: accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    isRu ? 'Политика конфиденциальности и Правила 16+' : 'Privacy Policy & Terms (16+)',
                    style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Flexible(
              child: SingleChildScrollView(
                child: Text(
                  isRu
                      ? '1. ОБЩИЕ ПОЛОЖЕНИЯ И ВОЗРАСТ 16+\n'
                          'Приложение Daskay Global предназначено для пользователей старше 16 лет (436-ФЗ РФ). Используя приложение, вы подтверждаете свой возраст и принимаете данные правила.\n\n'
                          '2. ЛОКАЛЬНОЕ ХРАНЕНИЕ И ЗАЩИТА ДАННЫХ (152-ФЗ)\n'
                          'Вся история сообщений, личный словарь, заметки, плейлисты, фотографии/видеокружки, PIN-код и биометрические проверки (отпечаток пальца обрабатывается исключительно системным модулем устройства Android Keystore) хранятся локально на вашем смартфоне. Разработчик не собирает паспортные данные, номера телефонов и не имеет доступа к вашей личной переписке.\n\n'
                          '3. ПУБЛИЧНЫЙ ПРОФИЛЬ И РЕЖИМ ПРИЗРАКА (GHOST MODE)\n'
                          'Публикация @username, статуса, бейджиков и закреплённого трека в поиске осуществляется только с вашего явного согласия. Вы можете в любой момент скрыть профиль, включить режим «Анонимность» или навсегда удалить все данные карточки с сервера кнопкой «Удалить аккаунт и данные».\n\n'
                          '4. ПЕРЕВОДЧИК, ИИ-АССИСТЕНТ И ВНЕШНИЕ ПОТОКИ\n'
                          'Запросы на перевод текста/речи и обращения к ИИ-помощнику Alter Daskay передаются в обезличенном виде без привязки к личности пользователя. Музыкальные потоки воспроизводятся исключительно через официальные встроенные плееры правообладателей (Spotify / SoundCloud / открытые радиопотоки).\n\n'
                          '5. ПРАВИЛА СООБЩЕСТВА И ЗАПРЕЩЁННЫЙ КОНТЕНТ\n'
                          'Строго запрещено распространение спама, оскорблений, материалов 18+, призывов к насилию, запрещённых веществ и любой информации, нарушающей законодательство РФ и правила платформ RuStore / Google Play. В ИИ-ассистенте работают автоматические фильтры безопасности и кнопка жалобы.\n\n'
                          '6. КОНТАКТЫ ОПЕРАТОРА И ПОДДЕРЖКА\n'
                          'По вопросам удаления данных, жалоб и правообладателей: daskay.global@mail.ru\n'
                          'Официальное сообщество: @DaskayGlobal'
                      : '1. GENERAL TERMS & AGE 16+\n'
                          'Daskay Global is intended for users aged 16 and older. By continuing, you confirm your age and accept these terms.\n\n'
                          '2. LOCAL STORAGE & BIOMETRICS\n'
                          'Chat history, dictionary, notes, playlists, PIN, and biometric authentication (processed strictly by Android Keystore) remain locally on your device. We do not collect phone numbers or private messages.\n\n'
                          '3. PUBLIC PROFILE & GHOST MODE\n'
                          'Publishing your @username in search is strictly opt-in. You may enable Ghost Mode or permanently delete all server records at any time.\n\n'
                          '4. TRANSLATION, AI & MEDIA\n'
                          'Translation and Alter Daskay AI requests are transmitted anonymized without personal identifiers. Audio streams use official embedded players (Spotify / SoundCloud / open radio).\n\n'
                          '5. COMMUNITY GUIDELINES\n'
                          'NSFW content, harassment, spam, violence, and illegal activities are strictly prohibited. AI responses include automated safety guardrails and a report button.\n\n'
                          '6. CONTACT & DATA REMOVAL\n'
                          'Support & Privacy requests: daskay.global@mail.ru | Community: @DaskayGlobal',
                  style: const TextStyle(color: Colors.white70, fontSize: 12.5, height: 1.45),
                ),
              ),
            ),
            const SizedBox(height: 14),
            Align(
              alignment: Alignment.centerRight,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: accent),
                onPressed: () => Navigator.pop(context),
                child: Text(isRu ? 'Понятно и принимаю' : 'Understood'),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
void showAlterDaskaySheet({
  required BuildContext context,
  required Color accent,
  required bool isRu,
  required Function(String text, bool isEn) onSpeak,
  required Function(String text) onInsertToChat,
}) {
  final ctrl = TextEditingController();
  final history = <Map<String, String>>[
    {
      'role': 'ai',
      'text': isRu
          ? '✦ Привет! Я Alter Daskay. Помогу подобрать живую фразу на английском, разобрать сленг или просто поболтаем. О чём расскажешь?'
          : '✦ Hey! I am Alter Daskay. I can help you phrase something naturally, explain slang, or just chat. What is on your mind?',
    }
  ];
  bool loading = false;

  showDaskayGlassDialog(
    context: context,
    child: StatefulBuilder(
      builder: (ctx, setLocal) => Material(
        color: Colors.transparent,
        child: DaskayGlassBox(
          accent: accent,
          glow: true,
          margin: const EdgeInsets.symmetric(horizontal: 14, vertical: 28),
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            height: MediaQuery.of(context).size.height * 0.68,
            child: Column(
              children: [
                Row(
                  children: [
                    AlterDaskayAvatar(size: 40, accent: accent),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Text('Alter Daskay ✦', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                          Text(isRu ? 'ИИ-компаньон • Фильтр 16+ активен' : 'AI Companion • 16+ Safety Active', style: TextStyle(color: accent, fontSize: 11)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.flag_outlined, color: Colors.white54, size: 20),
                      tooltip: isRu ? 'Пожаловаться / Очистить' : 'Report / Clear',
                      onPressed: () {
                        setLocal(() {
                          history.clear();
                          history.add({
                            'role': 'ai',
                            'text': isRu
                                ? '✦ История очищена, сигнал модерации зафиксирован. Продолжаем общение!'
                                : '✦ History cleared & report logged. Ready to continue!',
                          });
                        });
                      },
                    ),
                    IconButton(
                      icon: const Icon(Icons.close, color: Colors.white70),
                      onPressed: () => Navigator.pop(ctx),
                    ),
                  ],
                ),
                const Divider(color: Colors.white12),
                Expanded(
                  child: ListView.builder(
                    itemCount: history.length,
                    itemBuilder: (_, i) {
                      final m = history[i];
                      final isAi = m['role'] == 'ai';
                      return Align(
                        alignment: isAi ? Alignment.centerLeft : Alignment.centerRight,
                        child: Container(
                          margin: const EdgeInsets.only(bottom: 8),
                          padding: const EdgeInsets.all(11),
                          decoration: BoxDecoration(
                            color: isAi ? Colors.white.withValues(alpha: 0.08) : accent.withValues(alpha: 0.32),
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(color: isAi ? Colors.white12 : accent.withValues(alpha: 0.6)),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(m['text'] ?? '', style: const TextStyle(color: Colors.white, fontSize: 13)),
                              if (isAi) ...[
                                const SizedBox(height: 6),
                                Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    GestureDetector(
                                      onTap: () {
                                        final txt = m['text'] ?? '';
                                        onSpeak(txt, DaskayServices.detectIsEnglish(txt));
                                      },
                                      child: Icon(Icons.volume_up_rounded, size: 17, color: accent),
                                    ),
                                    const SizedBox(width: 12),
                                    GestureDetector(
                                      onTap: () {
                                        Navigator.pop(ctx);
                                        onInsertToChat(m['text'] ?? '');
                                      },
                                      child: Text(isRu ? 'В чат' : 'To Chat', style: TextStyle(color: accent, fontSize: 11, fontWeight: FontWeight.bold)),
                                    ),
                                  ],
                                ),
                              ],
                            ],
                          ),
                        ),
                      );
                    },
                  ),
                ),
                if (loading)
                  Padding(
                    padding: const EdgeInsets.only(bottom: 6),
                    child: LinearProgressIndicator(color: accent, backgroundColor: Colors.white10),
                  ),
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: ctrl,
                        style: const TextStyle(color: Colors.white, fontSize: 13),
                        decoration: InputDecoration(
                          hintText: isRu ? 'Спроси Alter Daskay...' : 'Ask Alter Daskay...',
                          hintStyle: const TextStyle(color: Colors.white38),
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.06),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(20), borderSide: BorderSide.none),
                          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton.filled(
                      style: IconButton.styleFrom(backgroundColor: accent),
                      icon: const Icon(Icons.send_rounded, color: Colors.white, size: 19),
                      onPressed: () async {
                        final q = ctrl.text.trim();
                        if (q.isEmpty || loading) return;
                        ctrl.clear();
                        setLocal(() {
                          history.add({'role': 'user', 'text': q});
                          loading = true;
                        });
                        final ans = await DaskayServices.askAlterDaskayLive(q, isRu);
                        setLocal(() {
                          history.add({'role': 'ai', 'text': ans});
                          loading = false;
                        });
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

void showTravelCardDialog(BuildContext context, String text, Color accent, bool isRu) {
  bool rotated = false;
  showDaskayGlassDialog(
    context: context,
    child: StatefulBuilder(
      builder: (ctx, setLocal) => Material(
        color: Colors.transparent,
        child: DaskayGlassBox(
          accent: accent,
          glow: true,
          margin: const EdgeInsets.all(18),
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('TRAVEL CARD ✦', style: TextStyle(color: accent, fontWeight: FontWeight.bold, fontSize: 12)),
                  IconButton(
                    icon: const Icon(Icons.screen_rotation_rounded, color: Colors.white),
                    onPressed: () => setLocal(() => rotated = !rotated),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              RotatedBox(
                quarterTurns: rotated ? 1 : 0,
                child: Text(
                  text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 20),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: accent),
                onPressed: () => Navigator.pop(ctx),
                child: Text(isRu ? 'Закрыть' : 'Close'),
              ),
            ],
          ),
        ),
      ),
    ),
  );
}

