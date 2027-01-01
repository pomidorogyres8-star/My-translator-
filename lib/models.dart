import 'package:flutter/material.dart';

class ChatMessage {
  final String id;
  final String chatId;
  final String orig;
  final String trans;
  final bool isEn;
  final String type;
  final String? extra;
  final int? unlockAt;
  final String? replyToOrig;
  final String? replyToSender;
  final String senderTag;
  final String senderName;
  bool pinned;
  String? reaction;

  ChatMessage({
    required this.id,
    this.chatId = 'translator',
    required this.orig,
    required this.trans,
    required this.isEn,
    this.type = 'text',
    this.extra,
    this.unlockAt,
    this.replyToOrig,
    this.replyToSender,
    this.senderTag = '@me',
    this.senderName = 'Me',
    this.pinned = false,
    this.reaction,
  });

  bool get isLockedCapsule => unlockAt != null && DateTime.now().millisecondsSinceEpoch < unlockAt!;

  Map<String, dynamic> toJson() => {
        'id': id,
        'chatId': chatId,
        'orig': orig,
        'trans': trans,
        'isEn': isEn,
        'type': type,
        'extra': extra,
        'unlockAt': unlockAt,
        'replyToOrig': replyToOrig,
        'replyToSender': replyToSender,
        'senderTag': senderTag,
        'senderName': senderName,
        'pinned': pinned,
        'reaction': reaction,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'] ?? '',
        chatId: j['chatId'] ?? 'translator',
        orig: j['orig'] ?? '',
        trans: j['trans'] ?? '',
        isEn: j['isEn'] ?? false,
        type: j['type'] ?? 'text',
        extra: j['extra'],
        unlockAt: j['unlockAt'],
        replyToOrig: j['replyToOrig'],
        replyToSender: j['replyToSender'],
        senderTag: j['senderTag'] ?? '@me',
        senderName: j['senderName'] ?? 'Me',
        pinned: j['pinned'] ?? false,
        reaction: j['reaction'],
      );
}

class DaskayChatThread {
  final String id;
  final String title;
  final String tag;
  String subtitle;
  final int avatarPreset;
  final int avatarTint;
  final int frameStyle;
  final String kind;
  final String? ownerTag;
  bool isPinned;
  bool isSecretE2EE;
  int selfDestructSec;
  int subscribersCount;
  int streakDays;

  DaskayChatThread({
    required this.id,
    required this.title,
    required this.tag,
    this.subtitle = '',
    this.avatarPreset = 0,
    this.avatarTint = 0,
    this.frameStyle = 0,
    this.kind = 'direct',
    this.ownerTag,
    this.isPinned = false,
    this.isSecretE2EE = false,
    this.selfDestructSec = 0,
    this.subscribersCount = 1,
    this.streakDays = 0,
  });

  bool get isChannel => kind == 'channel';
  bool get isGroup => kind == 'group';
}

class DaskayStory {
  final String id;
  final String authorName;
  final String authorTag;
  final int avatarPreset;
  final int avatarTint;
  final String captionOrig;
  final String captionTrans;
  final String? mediaPath;
  final bool isVideo;
  final int filterIndex;
  final Color cardAccent;
  final int expiresAt;
  bool viewed;

  DaskayStory({
    required this.id,
    required this.authorName,
    required this.authorTag,
    this.avatarPreset = 0,
    this.avatarTint = 0,
    required this.captionOrig,
    this.captionTrans = '',
    this.mediaPath,
    this.isVideo = false,
    this.filterIndex = 0,
    required this.cardAccent,
    required this.expiresAt,
    this.viewed = false,
  });
}

class DaskayTrack {
  final String id;
  final String title;
  final String artist;
  final String streamUrl;
  final String? artworkUrl;
  final bool isLocalFile;
  final String qualityLabel;
  final int durationSec;

  const DaskayTrack({
    required this.id,
    required this.title,
    required this.artist,
    required this.streamUrl,
    this.artworkUrl,
    this.isLocalFile = false,
    this.qualityLabel = '320',
    this.durationSec = 111,
  });
}

class LrcLine {
  final Duration time;
  final String orig;
  String? trans;

  LrcLine({required this.time, required this.orig, this.trans});
}

class DaskayThemePreset {
  final String name;
  final String ruName;
  final Color bg;
  final Color enBubble;
  final Color ruBubble;
  final Color accent;
  final int wallpaperStyle;
  final double radius;
  final double blurSigma;
  final double glassOpacity;
  final double borderWidth;
  final double rimStrength;
  final double glowStrength;
  final bool isLight;

  const DaskayThemePreset({
    required this.name,
    required this.ruName,
    required this.bg,
    required this.enBubble,
    required this.ruBubble,
    required this.accent,
    this.wallpaperStyle = 0,
    this.radius = 22.0,
    this.blurSigma = 18.0,
    this.glassOpacity = 0.085,
    this.borderWidth = 1.25,
    this.rimStrength = 1.0,
    this.glowStrength = 0.22,
    this.isLight = false,
  });
}
const List<DaskayThemePreset> daskayBuiltInThemes = [
  DaskayThemePreset(name: 'Obsidian', ruName: 'Обсидиан', bg: Color(0xFF07060D), enBubble: Color(0xFF141122), ruBubble: Color(0xFF211838), accent: Color(0xFFC4B5FD), wallpaperStyle: 0, radius: 20, blurSigma: 20, glassOpacity: 0.08, borderWidth: 1.3, rimStrength: 1.05, glowStrength: 0.18),
  DaskayThemePreset(name: 'Winter Frost', ruName: 'Зимний иней', bg: Color(0xFF060E1C), enBubble: Color(0xFF0F213B), ruBubble: Color(0xFF18365C), accent: Color(0xFFBAE6FD), wallpaperStyle: 10, radius: 22, blurSigma: 22, glassOpacity: 0.10, borderWidth: 1.35, rimStrength: 1.25, glowStrength: 0.28),
  DaskayThemePreset(name: 'Frosted Mist', ruName: 'Туманный эфир', bg: Color(0xFF0D111A), enBubble: Color(0xFF1A2234), ruBubble: Color(0xFF243049), accent: Color(0xFF93C5FD), wallpaperStyle: 6, radius: 26, blurSigma: 28, glassOpacity: 0.11, borderWidth: 0.65, rimStrength: 0.70, glowStrength: 0.16),
  DaskayThemePreset(name: 'Cyber Neon', ruName: 'Ночной Неон', bg: Color(0xFF040509), enBubble: Color(0xFF0D1322), ruBubble: Color(0xFF1D1030), accent: Color(0xFF00F5D4), wallpaperStyle: 4, radius: 22, blurSigma: 18, glassOpacity: 0.075, borderWidth: 1.45, rimStrength: 1.25, glowStrength: 0.42),
  DaskayThemePreset(name: 'Glacier', ruName: 'Ледяной ледник', bg: Color(0xFF050E17), enBubble: Color(0xFF0C2236), ruBubble: Color(0xFF143552), accent: Color(0xFF7CE8FF), wallpaperStyle: 5, radius: 10, blurSigma: 16, glassOpacity: 0.095, borderWidth: 1.4, rimStrength: 1.3, glowStrength: 0.25),
  DaskayThemePreset(name: 'Warm January', ruName: 'Тёплый январь', bg: Color(0xFF0B192C), enBubble: Color(0xFF142B47), ruBubble: Color(0xFF3A2824), accent: Color(0xFFFDBA74), wallpaperStyle: 8, radius: 22, blurSigma: 14, glassOpacity: 0.07, borderWidth: 0.9, rimStrength: 0.55, glowStrength: 0.15),
  DaskayThemePreset(name: 'Aurora Borealis', ruName: 'Северное сияние', bg: Color(0xFF03060C), enBubble: Color(0xFF0C1E2B), ruBubble: Color(0xFF1A1738), accent: Color(0xFF34D399), wallpaperStyle: 3, radius: 24, blurSigma: 20, glassOpacity: 0.08, borderWidth: 1.2, rimStrength: 1.0, glowStrength: 0.30),
  DaskayThemePreset(name: 'Velvet Rose', ruName: 'Шёлковый кварц', bg: Color(0xFF0E0814), enBubble: Color(0xFF1E122B), ruBubble: Color(0xFF331B36), accent: Color(0xFFF4A6C1), wallpaperStyle: 7, radius: 24, blurSigma: 22, glassOpacity: 0.09, borderWidth: 1.1, rimStrength: 0.85, glowStrength: 0.22),
  DaskayThemePreset(name: 'Crystal Day', ruName: 'Светлый хрусталь', bg: Color(0xFFEEF2F7), enBubble: Color(0xFFFFFFFF), ruBubble: Color(0xFFD9EEFF), accent: Color(0xFF0088CC), wallpaperStyle: 9, radius: 22, blurSigma: 20, glassOpacity: 0.58, borderWidth: 1.15, rimStrength: 1.0, glowStrength: 0.14, isLight: true),
  DaskayThemePreset(name: 'Cyberpunk 2099', ruName: 'Киберпанк 2099', bg: Color(0xFF090412), enBubble: Color(0xFF1A0B2E), ruBubble: Color(0xFF2B0E3B), accent: Color(0xFFFF2A85), wallpaperStyle: 14, radius: 16, blurSigma: 20, glassOpacity: 0.09, borderWidth: 1.5, rimStrength: 1.35, glowStrength: 0.45),
  DaskayThemePreset(name: 'Sahara Gold', ruName: 'Золото Сахары', bg: Color(0xFF0D0A06), enBubble: Color(0xFF1F180E), ruBubble: Color(0xFF332512), accent: Color(0xFFFBBF24), wallpaperStyle: 15, radius: 22, blurSigma: 18, glassOpacity: 0.085, borderWidth: 1.25, rimStrength: 1.15, glowStrength: 0.28),
  DaskayThemePreset(name: 'Emerald Abyss', ruName: 'Изумрудная бездна', bg: Color(0xFF030D0A), enBubble: Color(0xFF0A241C), ruBubble: Color(0xFF11382B), accent: Color(0xFF10B981), wallpaperStyle: 13, radius: 24, blurSigma: 22, glassOpacity: 0.09, borderWidth: 1.2, rimStrength: 1.1, glowStrength: 0.25),
  DaskayThemePreset(name: 'Crimson Eclipse', ruName: 'Кровавая луна', bg: Color(0xFF0F0407), enBubble: Color(0xFF240A11), ruBubble: Color(0xFF3B101C), accent: Color(0xFFFB7185), wallpaperStyle: 11, radius: 20, blurSigma: 20, glassOpacity: 0.085, borderWidth: 1.3, rimStrength: 1.2, glowStrength: 0.32),
  DaskayThemePreset(name: 'Amethyst Fog', ruName: 'Аметистовый туман', bg: Color(0xFF0A0614), enBubble: Color(0xFF18102E), ruBubble: Color(0xFF28194A), accent: Color(0xFFE879F9), wallpaperStyle: 12, radius: 26, blurSigma: 24, glassOpacity: 0.10, borderWidth: 1.15, rimStrength: 1.05, glowStrength: 0.26),
  DaskayThemePreset(name: 'Liquid Chrome', ruName: 'Жидкий хром', bg: Color(0xFF080A0F), enBubble: Color(0xFF151922), ruBubble: Color(0xFF222836), accent: Color(0xFFE2E8F0), wallpaperStyle: 12, radius: 24, blurSigma: 24, glassOpacity: 0.11, borderWidth: 1.4, rimStrength: 1.4, glowStrength: 0.22),
];

const List<String> daskayWallpaperNamesRu = [
  'Размытый Обсидиан',
  'Звездопад',
  'Потоки Ветра',
  'Северное Сияние',
  'Кибер-Дождь',
  'Ледяные Грани',
  'Глубокий Расфокус',
  'Светлячки',
  'Пульс Горизонта',
  'Чистый Минимал',
  'Мягкий Снегопад',
  'Чёрная Дыра',
  'Жидкая Ртуть',
  'Нейросеть',
  'Матрица Эфира',
  'Магма и Пепел',
];

const List<String> daskayWallpaperNamesEn = [
  'Blurred Obsidian',
  'Meteor Shower',
  'Silk Wind',
  'Aurora Ribbons',
  'Neon Rain',
  'Glacier Prisms',
  'Deep Bokeh Mist',
  'Firefly Drift',
  'Horizon Wave',
  'Clean Minimal',
  'Soft Snowfall',
  'Event Horizon',
  'Liquid Mercury',
  'Neural Constellation',
  'Ether Matrix',
  'Magma & Ember',
];

class DaskayStrings {
  static String t(String key, bool isRu) {
    final map = isRu ? _ru : _en;
    return map[key] ?? _ru[key] ?? key;
  }

  static const Map<String, String> _ru = {
    'tab_chats': 'Чаты',
    'tab_music': 'Музыка',
    'tab_book': 'Книга',
    'tab_rewards': 'Награды',
    'tab_studio': 'Студия',
    'translator': 'Переводчик',
    'chats': 'Чаты',
    'phrase_hint': 'Фраза для перевода...',
    'msg_hint': 'Сообщение...',
    'tone_casual': 'Разговорный',
    'tone_formal': 'Деловой',
    'tone_literal': 'Точный',
    'tone_chat': 'Для чата',
    'photo_translate': 'Перевод по фото',
    'invite_friend': '+ Пригласить друга в Daskay',
    'wave_title': 'Звуки вашей ночи',
    'wave_tab': 'Волна',
    'search_tab': 'Поиск',
    'library_tab': 'Медиатека',
    'recently_played': 'Недавно слушали',
    'fav_artists': 'Любимые исполнители',
    'book_title': 'Книга Словаря',
    'tap_to_open': 'Нажмите, чтобы открыть',
    'pages': 'Страницы',
    'cards': 'Карточки',
    'quiz': 'Тест',
    'progress_line': 'Линия прогресса',
    'secret_packs': 'Секретные стикерпаки',
    'studio_title': 'Студия Daskay',
    'sec_appearance': 'Внешний вид и Обои',
    'sec_glass': 'Физика жидкого стекла',
    'sec_intro': 'Заставка входа и Иконка',
    'sec_network': 'Сеть и Турбо-ускоритель',
    'sec_security': 'Приватность и Шифрование',
    'sec_voice': 'Голос (TTS) и Офлайн-пакеты',
    'sec_legal': 'Правовой центр и Сообщество',
    'turbo_mode': 'Турбо-ускоритель Daskay',
    'e2ee_active': 'Сквозное шифрование E2EE активно',
    'pin_lock': 'Код-пароль на вход',
    'delete_account': 'Удалить аккаунт и данные',
    'browser_title': 'Браузер Daskay',
    'translate_page': 'Перевести страницу',
    'phone_login': 'Войти по номеру телефона',
    'google_login': 'Продолжить через Google',
  };

  static const Map<String, String> _en = {
    'tab_chats': 'Chats',
    'tab_music': 'Music',
    'tab_book': 'Codex',
    'tab_rewards': 'Rewards',
    'tab_studio': 'Studio',
    'translator': 'Translator',
    'chats': 'Chats',
    'phrase_hint': 'Phrase to translate...',
    'msg_hint': 'Message...',
    'tone_casual': 'Casual',
    'tone_formal': 'Formal',
    'tone_literal': 'Exact',
    'tone_chat': 'Chat style',
    'photo_translate': 'Photo Translate',
    'invite_friend': '+ Invite a friend to Daskay',
    'wave_title': 'Sounds of Your Night',
    'wave_tab': 'Wave',
    'search_tab': 'Search',
    'library_tab': 'Library',
    'recently_played': 'Recently Played',
    'fav_artists': 'Favorite Artists',
    'book_title': 'Language Codex',
    'tap_to_open': 'Tap to open',
    'pages': 'Pages',
    'cards': 'Cards',
    'quiz': 'Quiz',
    'progress_line': 'Progress Path',
    'secret_packs': 'Secret Sticker Packs',
    'studio_title': 'Daskay Studio',
    'sec_appearance': 'Themes & Live Wallpapers',
    'sec_glass': 'Liquid Glass Physics',
    'sec_intro': 'Intro Cinema & App Icon',
    'sec_network': 'Network & Turbo Accelerator',
    'sec_security': 'Privacy & Encryption',
    'sec_voice': 'Voice (TTS) & Offline Packs',
    'sec_legal': 'Legal Center & Community',
    'turbo_mode': 'Daskay Turbo Accelerator',
    'e2ee_active': 'End-to-End Encryption Active',
    'pin_lock': 'App Passcode Lock',
    'delete_account': 'Delete Account & Data',
    'browser_title': 'Daskay Browser',
    'translate_page': 'Translate Page',
    'phone_login': 'Continue with Phone Number',
    'google_login': 'Continue with Google',
  };
}
