import 'package:flutter/material.dart';

class ChatMessage {
  final String id;
  final String orig;
  final String trans;
  final bool isEn;
  final String? naturalTrans;
  final String type; // text, image, videonote, voice, sticker, emoji_anim, track, poll, capsule, canvas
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
  final int textStyleMode;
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
        'id': id, 'orig': orig, 'trans': trans, 'isEn': isEn, 'naturalTrans': naturalTrans,
        'type': type, 'extra': extra, 'chatId': chatId, 'replyToId': replyToId, 'replyToText': replyToText,
        'senderTag': senderTag, 'senderName': senderName, 'expireAt': expireAt, 'unlockAt': unlockAt,
        'isWhisper': isWhisper, 'circleShape': circleShape, 'circleFilter': circleFilter,
        'textStyleMode': textStyleMode, 'whisperRevealed': whisperRevealed, 'pinned': pinned, 'reaction': reaction,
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
class DaskayTrack {
  final String id;
  final String title;
  final String artist;
  final String sourceType; // 'ambient', 'audius'
  final String streamUrl;
  final String qualityLabel;
  final int durationSec;

  const DaskayTrack({
    required this.id,
    required this.title,
    required this.artist,
    required this.sourceType,
    required this.streamUrl,
    this.qualityLabel = 'HQ 320',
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
  const TrackComment({required this.id, required this.trackId, required this.author, required this.timecode, required this.orig, this.trans = ''});
}

class DaskayUserCard {
  final String tag;
  final String name;
  final String bio;
  final String status;
  final int avatarPreset;
  final int avatarTint;
  final int frameStyle;
  final String activeBadge;
  final bool isOrigin;
  final bool isChannel;

  const DaskayUserCard({
    required this.tag,
    required this.name,
    this.bio = '',
    this.status = 'Online',
    this.avatarPreset = 0,
    this.avatarTint = 0,
    this.frameStyle = 0,
    this.activeBadge = '',
    this.isOrigin = false,
    this.isChannel = false,
  });
}

class CallRecord {
  final String id;
  final String room;
  final String title;
  final String type; // 'audio', 'video', 'world'
  final String date;
  const CallRecord({required this.id, required this.room, required this.title, required this.type, required this.date});
}

class DaskayThemePreset {
  final String name;
  final Color bg;
  final Color enBubble;
  final Color ruBubble;
  final Color accent;
  final Color text;
  final bool isLight;
  const DaskayThemePreset({
    required this.name,
    required this.bg,
    required this.enBubble,
    required this.ruBubble,
    required this.accent,
    this.text = Colors.white,
    this.isLight = false,
  });
}

const List<DaskayThemePreset> daskayBuiltInThemes = [
  DaskayThemePreset(name: 'Obsidian Violet', bg: Color(0xFF0A0912), enBubble: Color(0xFF161426), ruBubble: Color(0xFF231D3D), accent: Color(0xFF9B6BFF)),
  DaskayThemePreset(name: 'TG Night Blue', bg: Color(0xFF17212B), enBubble: Color(0xFF182533), ruBubble: Color(0xFF2B5278), accent: Color(0xFF5288C1)),
  DaskayThemePreset(name: 'TG Tinted Dark', bg: Color(0xFF141D26), enBubble: Color(0xFF1B2733), ruBubble: Color(0xFF223A4A), accent: Color(0xFF38B2AC)),
  DaskayThemePreset(name: 'TG Pure AMOLED', bg: Color(0xFF000000), enBubble: Color(0xFF121216), ruBubble: Color(0xFF1E1E28), accent: Color(0xFFE2E8F0)),
  DaskayThemePreset(name: 'TG Arctic Slate', bg: Color(0xFF1C242B), enBubble: Color(0xFF242F38), ruBubble: Color(0xFF2E4356), accent: Color(0xFF64B5F6)),
  DaskayThemePreset(name: 'Midnight Tokyo', bg: Color(0xFF0D0814), enBubble: Color(0xFF1C1026), ruBubble: Color(0xFF32143B), accent: Color(0xFFF43F5E)),
  DaskayThemePreset(name: 'Cyber Emerald', bg: Color(0xFF071110), enBubble: Color(0xFF102220), ruBubble: Color(0xFF163530), accent: Color(0xFF34D399)),
  DaskayThemePreset(name: 'Abyssal Sapphire', bg: Color(0xFF070D1A), enBubble: Color(0xFF101D36), ruBubble: Color(0xFF172C52), accent: Color(0xFF38BDF8)),
  DaskayThemePreset(name: 'Crimson Velvet', bg: Color(0xFF12080C), enBubble: Color(0xFF241118), ruBubble: Color(0xFF3A1825), accent: Color(0xFFFB7185)),
  DaskayThemePreset(name: 'Solar Eclipse', bg: Color(0xFF0E0C08), enBubble: Color(0xFF1F1A10), ruBubble: Color(0xFF332914), accent: Color(0xFFFBBF24)),
  DaskayThemePreset(name: 'Aurora Borealis', bg: Color(0xFF071216), enBubble: Color(0xFF0E242B), ruBubble: Color(0xFF153842), accent: Color(0xFF2DD4BF)),
  DaskayThemePreset(name: 'Phantom Rose', bg: Color(0xFF130E14), enBubble: Color(0xFF241B26), ruBubble: Color(0xFF38273B), accent: Color(0xFFE879F9)),
  DaskayThemePreset(name: 'TG Classic Day', bg: Color(0xFFF0F4F8), enBubble: Color(0xFFFFFFFF), ruBubble: Color(0xFFD9EEFF), accent: Color(0xFF3390EC), text: Color(0xFF11131C), isLight: true),
  DaskayThemePreset(name: 'TG Warm Sand', bg: Color(0xFFF7F5F0), enBubble: Color(0xFFFFFFFF), ruBubble: Color(0xFFE8EFEA), accent: Color(0xFF4A6B5D), text: Color(0xFF1C211E), isLight: true),
  DaskayThemePreset(name: 'Pearl Mist', bg: Color(0xFFF4F6FB), enBubble: Color(0xFFFFFFFF), ruBubble: Color(0xFFE6ECFF), accent: Color(0xFF5B6CFF), text: Color(0xFF11131C), isLight: true),
  DaskayThemePreset(name: 'Mint Breeze', bg: Color(0xFFF0F9F6), enBubble: Color(0xFFFFFFFF), ruBubble: Color(0xFFD7F3EA), accent: Color(0xFF10B981), text: Color(0xFF0F241E), isLight: true),
];
