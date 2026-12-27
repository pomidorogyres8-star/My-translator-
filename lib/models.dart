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
  final Color bg;
  final Color enBubble;
  final Color ruBubble;
  final Color accent;
  const DaskayThemePreset({
    required this.name,
    required this.bg,
    required this.enBubble,
    required this.ruBubble,
    required this.accent,
  });
}

const List<DaskayThemePreset> daskayBuiltInThemes = [
  DaskayThemePreset(name: 'Liquid Void', bg: Color(0xFF0A0912), enBubble: Color(0xFF161426), ruBubble: Color(0xFF231D3D), accent: Color(0xFF9B6BFF)),
  DaskayThemePreset(name: 'Cyber Glacier', bg: Color(0xFF07131A), enBubble: Color(0xFF102430), ruBubble: Color(0xFF173647), accent: Color(0xFF38BDF8)),
  DaskayThemePreset(name: 'Solaris Gold', bg: Color(0xFF141008), enBubble: Color(0xFF241D10), ruBubble: Color(0xFF382C16), accent: Color(0xFFF59E0B)),
  DaskayThemePreset(name: 'Aurora Mint', bg: Color(0xFF081410), enBubble: Color(0xFF11261F), ruBubble: Color(0xFF18382D), accent: Color(0xFF10B981)),
  DaskayThemePreset(name: 'Crimson Velvet', bg: Color(0xFF14080C), enBubble: Color(0xFF261017), ruBubble: Color(0xFF3B1723), accent: Color(0xFFF43F5E)),
  DaskayThemePreset(name: 'Porcelain Day', bg: Color(0xFFF0F4F8), enBubble: Color(0xFFFFFFFF), ruBubble: Color(0xFFE2E8F0), accent: Color(0xFF6366F1)),
];
