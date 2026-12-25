import 'dart:math';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import 'models.dart';
import 'in_app_screens.dart';

class CallsTab extends StatefulWidget {
  final Color topColor;
  final double cornerRadius;
  final String? roomCode;
  final bool iAmEnglishSide;
  final String peerStatus;
  final List<CallRecord> callHistory;
  final bool isRu;
  final Function(String code, bool isEn) onJoinRoom;
  final VoidCallback onLeaveRoom;
  final Function(CallRecord rec) onAddCall;

  const CallsTab({
    super.key,
    required this.topColor,
    required this.cornerRadius,
    required this.roomCode,
    required this.iAmEnglishSide,
    required this.peerStatus,
    required this.callHistory,
    required this.isRu,
    required this.onJoinRoom,
    required this.onLeaveRoom,
    required this.onAddCall,
  });

  @override
  State<CallsTab> createState() => _CallsTabState();
}

class _CallsTabState extends State<CallsTab> {
  final TextEditingController _codeCtrl = TextEditingController();
  bool _chooseEn = false;

  @override
  void initState() {
    super.initState();
    _codeCtrl.text = widget.roomCode ?? '';
    _chooseEn = widget.iAmEnglishSide;
  }

  void _generateCode() {
    final rnd = 1000 + Random().nextInt(9000);
    setState(() => _codeCtrl.text = rnd.toString());
  }

  void _openInAppCall(bool isVideo) {
    var code = _codeCtrl.text.trim();
    if (code.isEmpty) {
      _generateCode();
      code = _codeCtrl.text;
    }
    final now = DateTime.now();
    final dateStr = '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    widget.onAddCall(CallRecord(roomCode: code, isVideo: isVideo, date: dateStr));

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => InAppCallScreen(
          roomCode: code,
          isVideo: isVideo,
          topColor: widget.topColor,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ru = widget.isRu;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: widget.topColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(widget.cornerRadius),
            border: Border.all(color: widget.topColor.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(ru ? 'Мост связи 🌐' : 'Connection Bridge 🌐', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Chip(
                    label: Text(widget.peerStatus, style: const TextStyle(fontSize: 11)),
                    backgroundColor: Colors.green.withValues(alpha: 0.2),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                ru
                    ? '1. Создайте или введите общий 4-значный код.\n2. Передайте код другу — общайтесь в чате или звоните прямо внутри Duskay!'
                    : '1. Create or enter a shared 4-digit code.\n2. Share it with a friend to chat or call inside Duskay!',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _codeCtrl,
                      keyboardType: TextInputType.number,
                      decoration: InputDecoration(
                        hintText: ru ? 'Код комнаты (напр. 7492)' : 'Room code (e.g. 7492)',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(widget.cornerRadius)),
                        isDense: true,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton(
                    icon: Icon(Icons.casino, color: widget.topColor),
                    tooltip: ru ? 'Случайный код' : 'Random code',
                    onPressed: _generateCode,
                  ),
                  IconButton(
                    icon: Icon(Icons.share, color: widget.topColor),
                    tooltip: ru ? 'Пригласить друга' : 'Invite friend',
                    onPressed: () {
                      final c = _codeCtrl.text.trim().isEmpty ? '7492' : _codeCtrl.text.trim();
                      Share.share(ru
                          ? 'Заходи в Duskay! Мой код комнаты для общения и перевода: $c'
                          : 'Join me in Duskay! My room code for live translation: $c');
                    },
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_chooseEn ? (ru ? 'Я говорю на Английском' : 'I speak English') : (ru ? 'Я говорю на Русском' : 'I speak Russian')),
                value: _chooseEn,
                onChanged: (v) => setState(() => _chooseEn = v),
              ),
              Row(
                children: [
                  Expanded(
                    child: BouncyButton(
                      color: widget.topColor,
                      radius: widget.cornerRadius,
                      onTap: () {
                        if (_codeCtrl.text.trim().isNotEmpty) {
                          widget.onJoinRoom(_codeCtrl.text.trim(), _chooseEn);
                        }
                      },
                      child: Center(
                        child: Text(
                          widget.roomCode == null ? (ru ? 'Подключить чат' : 'Connect Chat') : (ru ? 'Обновить' : 'Update'),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
                  if (widget.roomCode != null) ...[
                    const SizedBox(width: 8),
                    BouncyButton(
                      color: Colors.red,
                      radius: widget.cornerRadius,
                      onTap: widget.onLeaveRoom,
                      child: const Icon(Icons.exit_to_app, color: Colors.white),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: BouncyButton(
                      color: const Color(0xFF0284C7),
                      radius: widget.cornerRadius,
                      onTap: () => _openInAppCall(false),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.call, color: Colors.white, size: 20),
                          const SizedBox(width: 6),
                          Text(ru ? 'Аудиозвонок' : 'Audio Call', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BouncyButton(
                      color: const Color(0xFF16A34A),
                      radius: widget.cornerRadius,
                      onTap: () => _openInAppCall(true),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.videocam, color: Colors.white, size: 20),
                          const SizedBox(width: 6),
                          Text(ru ? 'Видеозвонок' : 'Video Call', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        Text(ru ? 'История звонков 📞' : 'Call History 📞', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (widget.callHistory.isEmpty)
          Text(ru ? 'Звонков пока не было' : 'No calls yet', style: const TextStyle(color: Colors.grey))
        else
          ...widget.callHistory.reversed.map((c) => Card(
                child: ListTile(
                  leading: Icon(c.isVideo ? Icons.videocam : Icons.call, color: widget.topColor),
                  title: Text('${c.isVideo ? (ru ? "Видео" : "Video") : (ru ? "Аудио" : "Audio")} • ${c.roomCode}'),
                  subtitle: Text(c.date),
                  trailing: IconButton(
                    icon: const Icon(Icons.redo),
                    onPressed: () {
                      _codeCtrl.text = c.roomCode;
                      _openInAppCall(c.isVideo);
                    },
                  ),
                ),
              )),
      ],
    );
  }
}
