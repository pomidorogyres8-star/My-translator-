import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class ChatMessage {
  final String id;
  final String orig;
  final String trans;
  final bool isEn;
  final String type; // 'text', 'location', 'file', 'sticker'
  final String? extra; // ссылка на карту или имя файла
  final int timestamp;

  ChatMessage({
    required this.id,
    required this.orig,
    required this.trans,
    required this.isEn,
    this.type = 'text',
    this.extra,
    int? timestamp,
  }) : timestamp = timestamp ?? DateTime.now().millisecondsSinceEpoch;

  Map<String, dynamic> toJson() => {
        'id': id,
        'orig': orig,
        'trans': trans,
        'isEn': isEn,
        'type': type,
        'extra': extra,
        'timestamp': timestamp,
      };

  factory ChatMessage.fromJson(Map<String, dynamic> j) => ChatMessage(
        id: j['id'].toString(),
        orig: j['orig'].toString(),
        trans: j['trans'].toString(),
        isEn: j['isEn'] == true,
        type: j['type']?.toString() ?? 'text',
        extra: j['extra']?.toString(),
        timestamp: j['timestamp'] is int ? j['timestamp'] : DateTime.now().millisecondsSinceEpoch,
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

class BouncyButton extends StatefulWidget {
  final Widget child;
  final VoidCallback onTap;
  final Color color;
  final double radius;

  const BouncyButton({
    super.key,
    required this.child,
    required this.onTap,
    required this.color,
    this.radius = 16,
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
        scale: _pressed ? 0.93 : 1.0,
        duration: const Duration(milliseconds: 80),
        curve: Curves.easeOut,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 80),
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
          decoration: BoxDecoration(
            color: widget.color,
            borderRadius: BorderRadius.circular(widget.radius),
            boxShadow: _pressed
                ? []
                : [
                    BoxShadow(
                      color: widget.color.withValues(alpha: 0.35),
                      blurRadius: 8,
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
