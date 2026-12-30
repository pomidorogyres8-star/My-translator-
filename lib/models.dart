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
    this.senderTag = '@me',
    this.senderName = 'Me',
    this.pinned = false,
    this.reaction,
  });

  bool get isLockedCapsule => unlockAt != null && DateTime.now().millisecondsSinceEpoch < unlockAt!;

  Map<String, dynamic> toJson() => {
        'id': id, 'chatId': chatId, 'orig': orig, 'trans': trans, 'isEn': isEn,
        'type': type, 'extra': extra, 'unlockAt': unlockAt,
        'senderTag': senderTag, 'senderName': senderName,
        'pinned': pinned, 'reaction': reaction,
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
  final String? botType;
  bool isPinned;
  bool isSubscribed;
  bool notificationsEnabled;
  int subscribersCount;
  int streakDays;
  int lastStreakDayKey;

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
    this.botType,
    this.isPinned = false,
    this.isSubscribed = true,
    this.notificationsEnabled = true,
    this.subscribersCount = 1,
    this.streakDays = 0,
    this.lastStreakDayKey = 0,
  });

  bool get isChannel => kind == 'channel';
  bool get isGroup => kind == 'group';
  bool get isBot => kind == 'bot';

  Map<String, dynamic> toJson() => {
        'id': id, 'title': title, 'tag': tag, 'subtitle': subtitle,
        'avatarPreset': avatarPreset, 'avatarTint': avatarTint, 'frameStyle': frameStyle,
        'kind': kind, 'ownerTag': ownerTag, 'botType': botType, 'isPinned': isPinned,
        'isSubscribed': isSubscribed, 'notificationsEnabled': notificationsEnabled,
        'subscribersCount': subscribersCount, 'streakDays': streakDays, 'lastStreakDayKey': lastStreakDayKey,
      };

  factory DaskayChatThread.fromJson(Map<String, dynamic> j) => DaskayChatThread(
        id: j['id'] ?? '',
        title: j['title'] ?? '',
        tag: j['tag'] ?? '',
        subtitle: j['subtitle'] ?? '',
        avatarPreset: j['avatarPreset'] ?? 0,
        avatarTint: j['avatarTint'] ?? 0,
        frameStyle: j['frameStyle'] ?? 0,
        kind: j['kind'] ?? 'direct',
        ownerTag: j['ownerTag'],
        botType: j['botType'],
        isPinned: j['isPinned'] ?? false,
        isSubscribed: j['isSubscribed'] ?? true,
        notificationsEnabled: j['notificationsEnabled'] ?? true,
        subscribersCount: j['subscribersCount'] ?? 1,
        streakDays: j['streakDays'] ?? 0,
        lastStreakDayKey: j['lastStreakDayKey'] ?? 0,
      );
}

class DaskayStory {
  final String id;
  final String authorName;
  final String authorTag;
  final int avatarPreset;
  final int avatarTint;
  final String captionOrig;
  final String captionTrans;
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
    required this.cardAccent,
    required this.expiresAt,
    this.viewed = false,
  });
}

class DaskayUserCard {
  final String tag;
  final String name;
  final String bio;
  final String status;
  final String badge;
  final String activeBadge;
  final int avatarPreset;
  final int avatarTint;
  final int frameStyle;
  final bool isChannel;
  final bool isOrigin;

  const DaskayUserCard({
    required this.tag,
    required this.name,
    this.bio = '',
    this.status = 'Online',
    this.badge = '',
    this.activeBadge = '',
    this.avatarPreset = 0,
    this.avatarTint = 0,
    this.frameStyle = 0,
    this.isChannel = false,
    this.isOrigin = false,
  });
}

class DaskayTrack {
  final String id;
  final String title;
  final String artist;
  final String streamUrl;
  final String sourceType;
  final String qualityLabel;
  final int durationSec;

  const DaskayTrack({
    required this.id,
    required this.title,
    required this.artist,
    required this.streamUrl,
    this.sourceType = 'ambient',
    this.qualityLabel = '24-Bit Studio',
    this.durationSec = 180,
  });
}

class TrackComment {
  final String id;
  final String trackId;
  final String author;
  final String timecode;
  final String orig;
  final String trans;

  const TrackComment({
    required this.id,
    required this.trackId,
    required this.author,
    required this.timecode,
    required this.orig,
    required this.trans,
  });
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
  DaskayThemePreset(
    name: 'Obsidian',
    ruName: 'Обсидиан',
    bg: Color(0xFF07060D),
    enBubble: Color(0xFF141122),
    ruBubble: Color(0xFF211838),
    accent: Color(0xFFC4B5FD),
    wallpaperStyle: 0,
    radius: 20,
    blurSigma: 20,
    glassOpacity: 0.08,
    borderWidth: 1.3,
    rimStrength: 1.05,
    glowStrength: 0.18,
  ),
  DaskayThemePreset(
    name: 'Frosted Mist',
    ruName: 'Туманный эфир',
    bg: Color(0xFF0D111A),
    enBubble: Color(0xFF1A2234),
    ruBubble: Color(0xFF243049),
    accent: Color(0xFF93C5FD),
    wallpaperStyle: 6,
    radius: 26,
    blurSigma: 30,
    glassOpacity: 0.11,
    borderWidth: 0.6,
    rimStrength: 0.65,
    glowStrength: 0.16,
  ),
  DaskayThemePreset(
    name: 'Cyber Neon',
    ruName: 'Ночной Неон',
    bg: Color(0xFF040509),
    enBubble: Color(0xFF0D1322),
    ruBubble: Color(0xFF1D1030),
    accent: Color(0xFF00F5D4),
    wallpaperStyle: 4,
    radius: 22,
    blurSigma: 18,
    glassOpacity: 0.075,
    borderWidth: 1.45,
    rimStrength: 1.25,
    glowStrength: 0.45,
  ),
  DaskayThemePreset(
    name: 'Glacier',
    ruName: 'Ледяной ледник',
    bg: Color(0xFF050E17),
    enBubble: Color(0xFF0C2236),
    ruBubble: Color(0xFF143552),
    accent: Color(0xFF7CE8FF),
    wallpaperStyle: 5,
    radius: 10,
    blurSigma: 16,
    glassOpacity: 0.095,
    borderWidth: 1.4,
    rimStrength: 1.3,
    glowStrength: 0.25,
  ),
  DaskayThemePreset(
    name: 'Warm January',
    ruName: 'Тёплый январь',
    bg: Color(0xFF0B192C),
    enBubble: Color(0xFF142B47),
    ruBubble: Color(0xFF3A2824),
    accent: Color(0xFFFDBA74),
    wallpaperStyle: 8,
    radius: 22,
    blurSigma: 14,
    glassOpacity: 0.07,
    borderWidth: 0.9,
    rimStrength: 0.55,
    glowStrength: 0.15,
  ),
  DaskayThemePreset(
    name: 'Aurora Borealis',
    ruName: 'Северное сияние',
    bg: Color(0xFF03060C),
    enBubble: Color(0xFF0C1E2B),
    ruBubble: Color(0xFF1A1738),
    accent: Color(0xFF34D399),
    wallpaperStyle: 3,
    radius: 24,
    blurSigma: 20,
    glassOpacity: 0.08,
    borderWidth: 1.2,
    rimStrength: 1.0,
    glowStrength: 0.30,
  ),
  DaskayThemePreset(
    name: 'Velvet Rose',
    ruName: 'Шёлковый кварц',
    bg: Color(0xFF0E0814),
    enBubble: Color(0xFF1E122B),
    ruBubble: Color(0xFF331B36),
    accent: Color(0xFFF4A6C1),
    wallpaperStyle: 7,
    radius: 24,
    blurSigma: 22,
    glassOpacity: 0.09,
    borderWidth: 1.1,
    rimStrength: 0.85,
    glowStrength: 0.22,
  ),
  DaskayThemePreset(
    name: 'Crystal Day',
    ruName: 'Светлый хрусталь',
    bg: Color(0xFFEEF2F7),
    enBubble: Color(0xFFFFFFFF),
    ruBubble: Color(0xFFD9EEFF),
    accent: Color(0xFF0088CC),
    wallpaperStyle: 9,
    radius: 22,
    blurSigma: 20,
    glassOpacity: 0.58,
    borderWidth: 1.15,
    rimStrength: 1.0,
    glowStrength: 0.14,
    isLight: true,
  ),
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
];
