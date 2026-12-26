import 'package:flutter/material.dart';

class ChatMessage {
  final String id;
  final String orig;
  final String trans;
  final bool isEn;
  final String? naturalTrans;
  final String type; // text, image, videonote, sticker, track, capsule, canvas
  final String? extra;
  final String chatId;
  final String? replyToId;
  final String? replyToText;
  final String? senderTag;
  final String? senderName;
  final int? expireAt;
  final int? unlockAt;
  final bool isWhisper;
  final int circleShape;
  final int circleFilter;
  final int textStyleMode; // 0=Sans, 1=Wide, 2=Italic, 3=Handwritten
  bool whisperRevealed;
  bool pinned;
  String? reaction;

  ChatMessage({
    required this.id,
    required this.orig,
    required this.trans,
    required this.isEn,
    this.naturalTrans,
    this.type = 'text',
    this.extra,
    this.chatId = 'guide',
    this.replyToId,
    this.replyToText,
    this.senderTag,
    this.senderName,
    this.expireAt,
    this.unlockAt,
    this.isWhisper = false,
    this.circleShape = 0,
    this.circleFilter = 0,
    this.textStyleMode = 0,
    this.whisperRevealed = false,
    this.pinned = false,
    this.reaction,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'orig': orig,
        'trans': trans,
        'isEn': isEn,
        'naturalTrans': naturalTrans,
        'type': type,
        'extra': extra,
        'chatId': chatId,
        'replyToId': replyToId,
        'replyToText': replyToText,
        'senderTag': senderTag,
        'senderName': senderName,
        'expireAt': expireAt,
        'unlockAt': unlockAt,
        'isWhisper': isWhisper,
        'circleShape': circleShape,
        'circleFilter': circleFilter,
        'textStyleMode': textStyleMode,
        'whisperRevealed': whisperRevealed,
        'pinned': pinned,
        'reaction': reaction,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id']?.toString() ?? DateTime.now().millisecondsSinceEpoch.toString(),
        orig: j['orig']?.toString() ?? '',
        trans: j['trans']?.toString() ?? '',
        isEn: j['isEn'] == true,
        naturalTrans: j['naturalTrans']?.toString(),
        type: j['type']?.toString() ?? 'text',
        extra: j['extra']?.toString(),
        chatId: j['chatId']?.toString() ?? 'saved',
        replyToId: j['replyToId']?.toString(),
        replyToText: j['replyToText']?.toString(),
        senderTag: j['senderTag']?.toString(),
        senderName: j['senderName']?.toString(),
        expireAt: j['expireAt'] is int ? j['expireAt'] : null,
        unlockAt: j['unlockAt'] is int ? j['unlockAt'] : null,
        isWhisper: j['isWhisper'] == true,
        circleShape: j['circleShape'] is int ? j['circleShape'] : 0,
        circleFilter: j['circleFilter'] is int ? j['circleFilter'] : 0,
        textStyleMode: j['textStyleMode'] is int ? j['textStyleMode'] : 0,
        whisperRevealed: j['whisperRevealed'] == true,
        pinned: j['pinned'] == true,
        reaction: j['reaction']?.toString(),
      );
}
class DaskayChatThread {
  final String id;
  String title;
  String tag;
  String subtitle;
  int avatarPreset;
  int avatarTint;
  int frameStyle;
  bool isPinned;
  bool isBot;
  String botType; // none, guide, alter, alex_ny
  int mutedUntil; // 0 = sound on, -1 = forever, >0 = timestamp ms

  DaskayChatThread({
    required this.id,
    required this.title,
    this.tag = '',
    this.subtitle = '',
    this.avatarPreset = 0,
    this.avatarTint = 0,
    this.frameStyle = 0,
    this.isPinned = false,
    this.isBot = false,
    this.botType = 'none',
    this.mutedUntil = 0,
  });

  bool get isMuted => mutedUntil == -1 || mutedUntil > DateTime.now().millisecondsSinceEpoch;

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'tag': tag,
        'subtitle': subtitle,
        'avatarPreset': avatarPreset,
        'avatarTint': avatarTint,
        'frameStyle': frameStyle,
        'isPinned': isPinned,
        'isBot': isBot,
        'botType': botType,
        'mutedUntil': mutedUntil,
      };

  factory DaskayChatThread.fromJson(Map<String, dynamic> j) => DaskayChatThread(
        id: j['id']?.toString() ?? 'saved',
        title: j['title']?.toString() ?? 'Chat',
        tag: j['tag']?.toString() ?? '',
        subtitle: j['subtitle']?.toString() ?? '',
        avatarPreset: j['avatarPreset'] is int ? j['avatarPreset'] : 0,
        avatarTint: j['avatarTint'] is int ? j['avatarTint'] : 0,
        frameStyle: j['frameStyle'] is int ? j['frameStyle'] : 0,
        isPinned: j['isPinned'] == true,
        isBot: j['isBot'] == true,
        botType: j['botType']?.toString() ?? 'none',
        mutedUntil: j['mutedUntil'] is int ? j['mutedUntil'] : 0,
      );
}

class DaskayUserCard {
  final String tag;
  final String name;
  final String bio;
  final String status;
  final bool isEn;
  final int avatarPreset;
  final int avatarTint;
  final int frameStyle;
  final String activeBadge;
  final String pinnedTrackTitle;
  final bool isOrigin;

  const DaskayUserCard({
    required this.tag,
    required this.name,
    this.bio = '',
    this.status = 'В сети',
    this.isEn = false,
    this.avatarPreset = 0,
    this.avatarTint = 0,
    this.frameStyle = 0,
    this.activeBadge = '',
    this.pinnedTrackTitle = '',
    this.isOrigin = false,
  });

  Map<String, dynamic> toJson() => {
        'tag': tag,
        'name': name,
        'bio': bio,
        'status': status,
        'isEn': isEn,
        'avatarPreset': avatarPreset,
        'avatarTint': avatarTint,
        'frameStyle': frameStyle,
        'activeBadge': activeBadge,
        'pinnedTrackTitle': pinnedTrackTitle,
        'isOrigin': isOrigin,
      };

  factory DaskayUserCard.fromJson(Map<String, dynamic> j) => DaskayUserCard(
        tag: j['tag']?.toString() ?? '@user',
        name: j['name']?.toString() ?? 'Daskay User',
        bio: j['bio']?.toString() ?? '',
        status: j['status']?.toString() ?? 'В сети',
        isEn: j['isEn'] == true,
        avatarPreset: j['avatarPreset'] is int ? j['avatarPreset'] : 0,
        avatarTint: j['avatarTint'] is int ? j['avatarTint'] : 0,
        frameStyle: j['frameStyle'] is int ? j['frameStyle'] : 0,
        activeBadge: j['activeBadge']?.toString() ?? '',
        pinnedTrackTitle: j['pinnedTrackTitle']?.toString() ?? '',
        isOrigin: j['isOrigin'] == true,
      );
}

class DaskayTrack {
  final String id;
  final String title;
  final String artist;
  final String sourceType; // audius, ambient, local, yandex, vk, soundcloud
  final String streamUrl;
  final String coverUrl;

  const DaskayTrack({
    required this.id,
    required this.title,
    required this.artist,
    required this.sourceType,
    required this.streamUrl,
    this.coverUrl = '',
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'sourceType': sourceType,
        'streamUrl': streamUrl,
        'coverUrl': coverUrl,
      };

  factory DaskayTrack.fromJson(Map<String, dynamic> j) => DaskayTrack(
        id: j['id']?.toString() ?? '0',
        title: j['title']?.toString() ?? 'Track',
        artist: j['artist']?.toString() ?? 'Artist',
        sourceType: j['sourceType']?.toString() ?? 'ambient',
        streamUrl: j['streamUrl']?.toString() ?? '0',
        coverUrl: j['coverUrl']?.toString() ?? '',
      );
}

class DaskayPlaylist {
  final String id;
  String name;
  final List<DaskayTrack> tracks;

  DaskayPlaylist({required this.id, required this.name, required this.tracks});

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'tracks': tracks.map((t) => t.toJson()).toList(),
      };

  factory DaskayPlaylist.fromJson(Map<String, dynamic> j) => DaskayPlaylist(
        id: j['id']?.toString() ?? 'default',
        name: j['name']?.toString() ?? 'My Vibe ✦',
        tracks: (j['tracks'] as List? ?? []).map((e) => DaskayTrack.fromJson(Map<String, dynamic>.from(e))).toList(),
      );
}

class DaskayBadge {
  final String id;
  final String titleRu;
  final String titleEn;
  final String hintRu;
  final String hintEn;
  final String tier; // Common, Rare, Epic, Elite, Origin
  final Color color;
  final int glyphType; // 0..6

  const DaskayBadge({
    required this.id,
    required this.titleRu,
    required this.titleEn,
    required this.hintRu,
    required this.hintEn,
    required this.tier,
    required this.color,
    required this.glyphType,
  });
}

class DaskayThemePreset {
  final String name;
  final bool isLight;
  final Color bg;
  final Color enBubble;
  final Color ruBubble;
  final Color accent;
  final Color text;

  const DaskayThemePreset({
    required this.name,
    this.isLight = false,
    required this.bg,
    required this.enBubble,
    required this.ruBubble,
    required this.accent,
    required this.text,
  });
}

class CallRecord {
  final String roomCode;
  final bool isVideo;
  final String date;
  final int participants;

  const CallRecord({
    required this.roomCode,
    required this.isVideo,
    required this.date,
    required this.participants,
  });
}
