import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ChatMessage {
  final String id;
  final String orig;
  final String trans;
  final bool isEn;
  final String type; // text, image, file, location, sticker, track, videonote, voicenote
  final String? extra;
  final int timestamp;
  final String? replyToId;
  final String? replyToText;
  final String? senderTag;
  final String? senderName;
  final String? chatId;
  String? reaction;
  final int? expireAt;
  bool pinned;
  bool isWhisper;
  bool whisperRevealed;
  final int circleShape;
  final int circleFilter;

  ChatMessage({
    required this.id,
    required this.orig,
    required this.trans,
    required this.isEn,
    this.type = 'text',
    this.extra,
    int? timestamp,
    this.replyToId,
    this.replyToText,
    this.senderTag,
    this.senderName,
    this.chatId,
    this.reaction,
    this.expireAt,
    this.pinned = false,
    this.isWhisper = false,
    this.whisperRevealed = false,
    this.circleShape = 0,
    this.circleFilter = 0,
  }) : timestamp = timestamp ?? DateTime.now().millisecondsSinceEpoch;

  Map<String, dynamic> toJson() => {
        'id': id,
        'orig': orig,
        'trans': trans,
        'isEn': isEn,
        'type': type,
        'extra': extra,
        'timestamp': timestamp,
        'replyToId': replyToId,
        'replyToText': replyToText,
        'senderTag': senderTag,
        'senderName': senderName,
        'chatId': chatId,
        'reaction': reaction,
        'expireAt': expireAt,
        'pinned': pinned,
        'isWhisper': isWhisper,
        'circleShape': circleShape,
        'circleFilter': circleFilter,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'].toString(),
        orig: j['orig'].toString(),
        trans: j['trans'].toString(),
        isEn: j['isEn'] == true,
        type: j['type']?.toString() ?? 'text',
        extra: j['extra']?.toString(),
        timestamp: j['timestamp'] is int ? j['timestamp'] : DateTime.now().millisecondsSinceEpoch,
        replyToId: j['replyToId']?.toString(),
        replyToText: j['replyToText']?.toString(),
        senderTag: j['senderTag']?.toString(),
        senderName: j['senderName']?.toString(),
        chatId: j['chatId']?.toString(),
        reaction: j['reaction']?.toString(),
        expireAt: j['expireAt'] is int ? j['expireAt'] : null,
        pinned: j['pinned'] == true,
        isWhisper: j['isWhisper'] == true,
        circleShape: j['circleShape'] is int ? j['circleShape'] : 0,
        circleFilter: j['circleFilter'] is int ? j['circleFilter'] : 0,
      );
}

class DaskayTrack {
  final String id;
  final String title;
  final String artist;
  final String sourceType; // spotify, soundcloud, radio, ambient, local
  final String sourceValue;

  const DaskayTrack({
    required this.id,
    required this.title,
    required this.artist,
    required this.sourceType,
    required this.sourceValue,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'artist': artist,
        'sourceType': sourceType,
        'sourceValue': sourceValue,
      };

  factory DaskayTrack.fromJson(Map<String, dynamic> j) => DaskayTrack(
        id: j['id'].toString(),
        title: j['title'].toString(),
        artist: j['artist']?.toString() ?? 'Daskay Chill',
        sourceType: j['sourceType']?.toString() ?? 'ambient',
        sourceValue: j['sourceValue']?.toString() ?? '0',
      );
}

class DaskayPlaylist {
  final String id;
  String name;
  List<DaskayTrack> tracks;

  DaskayPlaylist({
    required this.id,
    required this.name,
    required this.tracks,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'tracks': tracks.map((t) => t.toJson()).toList(),
      };

  factory DaskayPlaylist.fromJson(Map<String, dynamic> j) => DaskayPlaylist(
        id: j['id'].toString(),
        name: j['name'].toString(),
        tracks: (j['tracks'] as List? ?? []).map((e) => DaskayTrack.fromJson(e)).toList(),
      );
}

class CallRecord {
  final String roomCode;
  final bool isVideo;
  final String date;
  final int participants;

  CallRecord({
    required this.roomCode,
    required this.isVideo,
    required this.date,
    this.participants = 2,
  });

  Map<String, dynamic> toJson() => {
        'roomCode': roomCode,
        'isVideo': isVideo,
        'date': date,
        'participants': participants,
      };

  factory CallRecord.fromJson(Map<String, dynamic> j) => CallRecord(
        roomCode: j['roomCode'].toString(),
        isVideo: j['isVideo'] == true,
        date: j['date'].toString(),
        participants: j['participants'] is int ? j['participants'] : 2,
      );
}
class DaskayUserCard {
  final String tag;
  final String name;
  final String status;
  final bool isEn;
  final int avatarPreset;
  final int avatarTint;
  final int frameStyle;
  final String activeBadge;
  final String pinnedTrackTitle;
  final bool isSupporter;
  final int tzOffsetHours;

  DaskayUserCard({
    required this.tag,
    required this.name,
    required this.status,
    required this.isEn,
    this.avatarPreset = 0,
    this.avatarTint = 0,
    this.frameStyle = 0,
    this.activeBadge = 'novice',
    this.pinnedTrackTitle = '',
    this.isSupporter = false,
    this.tzOffsetHours = 3,
  });

  Map<String, dynamic> toJson() => {
        'tag': tag,
        'name': name,
        'status': status,
        'isEn': isEn,
        'avatarPreset': avatarPreset,
        'avatarTint': avatarTint,
        'frameStyle': frameStyle,
        'activeBadge': activeBadge,
        'pinnedTrackTitle': pinnedTrackTitle,
        'isSupporter': isSupporter,
        'tzOffsetHours': tzOffsetHours,
      };

  factory DaskayUserCard.fromJson(Map<String, dynamic> j) => DaskayUserCard(
        tag: j['tag']?.toString() ?? '@user',
        name: j['name']?.toString() ?? 'Daskay User',
        status: j['status']?.toString() ?? 'В сети',
        isEn: j['isEn'] == true,
        avatarPreset: j['avatarPreset'] is int ? j['avatarPreset'] : 0,
        avatarTint: j['avatarTint'] is int ? j['avatarTint'] : 0,
        frameStyle: j['frameStyle'] is int ? j['frameStyle'] : 0,
        activeBadge: j['activeBadge']?.toString() ?? 'novice',
        pinnedTrackTitle: j['pinnedTrackTitle']?.toString() ?? '',
        isSupporter: j['isSupporter'] == true,
        tzOffsetHours: j['tzOffsetHours'] is int ? j['tzOffsetHours'] : 3,
      );
}

class DaskayThemePreset {
  final String id;
  final String name;
  final Color bg;
  final Color enBubble;
  final Color ruBubble;
  final Color top;
  final Color text;
  final int patternIndex;

  const DaskayThemePreset({
    required this.id,
    required this.name,
    required this.bg,
    required this.enBubble,
    required this.ruBubble,
    required this.top,
    required this.text,
    this.patternIndex = 1,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'bg': bg.toARGB32(),
        'en': enBubble.toARGB32(),
        'ru': ruBubble.toARGB32(),
        'top': top.toARGB32(),
        'text': text.toARGB32(),
        'pat': patternIndex,
      };

  factory DaskayThemePreset.fromJson(Map<String, dynamic> j) => DaskayThemePreset(
        id: j['id'].toString(),
        name: j['name'].toString(),
        bg: Color(j['bg'] as int),
        enBubble: Color(j['en'] as int),
        ruBubble: Color(j['ru'] as int),
        top: Color(j['top'] as int),
        text: Color(j['text'] as int),
        patternIndex: j['pat'] is int ? j['pat'] : 1,
      );
}

class BouncyButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final Color color;
  final double radius;
  final EdgeInsetsGeometry? padding;

  const BouncyButton({
    super.key,
    required this.child,
    required this.onTap,
    this.onLongPress,
    required this.color,
    this.radius = 18,
    this.padding,
  });

  @override
  State<BouncyButton> createState() => _BouncyButtonState();
}

class _BouncyButtonState extends State<BouncyButton> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) {
        HapticFeedback.lightImpact();
        setState(() => _pressed = true);
      },
      onTapUp: (_) {
        setState(() => _pressed = false);
        widget.onTap();
      },
      onLongPress: widget.onLongPress,
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 110),
        curve: Curves.easeOutCubic,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 130),
          padding: widget.padding ?? const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(widget.radius),
            border: Border.all(color: Colors.white.withValues(alpha: 0.18), width: 1),
            boxShadow: _pressed
                ? []
                : [
                    BoxShadow(
                      color: widget.color.withValues(alpha: 0.38),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
