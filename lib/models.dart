import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ChatMessage {
  final String id;
  final String orig;
  final String trans;
  final bool isEn;
  final String type;
  final String? extra;
  final int timestamp;
  final String? replyToId;
  final String? replyToText;
  String? reaction;
  final int? expireAt;
  bool pinned;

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
    this.reaction,
    this.expireAt,
    this.pinned = false,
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
        'reaction': reaction,
        'expireAt': expireAt,
        'pinned': pinned,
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
        reaction: j['reaction']?.toString(),
        expireAt: j['expireAt'] is int ? j['expireAt'] : null,
        pinned: j['pinned'] == true,
      );
}

class CallRecord {
  final String roomCode;
  final bool isVideo;
  final String date;

  CallRecord({required this.roomCode, required this.isVideo, required this.date});

  Map<String, dynamic> toJson() => {'roomCode': roomCode, 'isVideo': isVideo, 'date': date};

  factory CallRecord.fromJson(Map<String, dynamic> j) => CallRecord(
        roomCode: j['roomCode'].toString(),
        isVideo: j['isVideo'] == true,
        date: j['date'].toString(),
      );
}
class DaskayUserCard {
  final String tag;
  final String name;
  final String status;
  final bool isEn;
  final int avatarPreset;
  final int avatarTint;
  final String rank;

  DaskayUserCard({
    required this.tag,
    required this.name,
    required this.status,
    required this.isEn,
    this.avatarPreset = 0,
    this.avatarTint = 0,
    this.rank = 'Novice',
  });

  Map<String, dynamic> toJson() => {
        'tag': tag,
        'name': name,
        'status': status,
        'isEn': isEn,
        'avatarPreset': avatarPreset,
        'avatarTint': avatarTint,
        'rank': rank,
      };

  factory DaskayUserCard.fromJson(Map<String, dynamic> j) => DaskayUserCard(
        tag: j['tag']?.toString() ?? '@user',
        name: j['name']?.toString() ?? 'Daskay User',
        status: j['status']?.toString() ?? '🟢 Online',
        isEn: j['isEn'] == true,
        avatarPreset: j['avatarPreset'] is int ? j['avatarPreset'] : 0,
        avatarTint: j['avatarTint'] is int ? j['avatarTint'] : 0,
        rank: j['rank']?.toString() ?? 'Novice',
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
  final Color color;
  final double radius;
  final EdgeInsetsGeometry? padding;

  const BouncyButton({
    super.key,
    required this.child,
    required this.onTap,
    required this.color,
    this.radius = 16,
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
      onTapCancel: () => setState(() => _pressed = false),
      child: AnimatedScale(
        scale: _pressed ? 0.94 : 1.0,
        duration: const Duration(milliseconds: 90),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 90),
          padding: widget.padding ?? const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(widget.radius),
            boxShadow: _pressed
                ? []
                : [
                    BoxShadow(
                      color: widget.color.withValues(alpha: 0.32),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
          ),
          child: widget.child,
        ),
      ),
    );
  }
}
