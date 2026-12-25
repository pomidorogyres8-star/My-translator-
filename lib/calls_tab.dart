import 'package:flutter/material.dart';
import 'models.dart';
import 'services.dart';

class CallsTab extends StatefulWidget {
  final Color topColor;
  final double cornerRadius;
  final String? roomCode;
  final bool iAmEnglishSide;
  final String peerStatus;
  final List<CallRecord> callHistory;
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

  void _startCall(bool isVideo) {
    final code = _codeCtrl.text.trim();
    if (code.isEmpty) return;
    final now = DateTime.now();
    final dateStr = '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
    widget.onAddCall(CallRecord(roomCode: code, isVideo: isVideo, date: dateStr));
    DuskayServices.launchCallRoom(code, isVideo);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: widget.topColor.withValues(alpha: 0.1),
            borderRadius: BorderRadius.circular(widget.cornerRadius),
            border: Border.all(color: widget.topColor.withValues(alpha: 0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text('Комната связи 🌐', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  Chip(
                    label: Text(widget.peerStatus, style: const TextStyle(fontSize: 12)),
                    backgroundColor: Colors.green.withValues(alpha: 0.2),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              TextField(
                controller: _codeCtrl,
                keyboardType: TextInputType.number,
                decoration: InputDecoration(
                  hintText: 'Введите 4-значный код (напр. 7492)',
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(widget.cornerRadius)),
                ),
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(_chooseEn ? 'Я говорю на Английском' : 'Я говорю на Русском'),
                value: _chooseEn,
                onChanged: (v) => setState(() => _chooseEn = v),
              ),
              const SizedBox(height: 8),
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
                          widget.roomCode == null ? 'Войти в чат' : 'Обновить',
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
                      onTap: () => _startCall(false),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.call, color: Colors.white, size: 20),
                          SizedBox(width: 6),
                          Text('Аудиозвонок', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BouncyButton(
                      color: const Color(0xFF16A34A),
                      radius: widget.cornerRadius,
                      onTap: () => _startCall(true),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.videocam, color: Colors.white, size: 20),
                          SizedBox(width: 6),
                          Text('Видеозвонок', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
        const Text('История звонков 📞', style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (widget.callHistory.isEmpty)
          const Text('Звонков пока не было', style: TextStyle(color: Colors.grey))
        else
          ...widget.callHistory.reversed.map((c) => Card(
                child: ListTile(
                  leading: Icon(c.isVideo ? Icons.videocam : Icons.call, color: widget.topColor),
                  title: Text('${c.isVideo ? "Видеозвонок" : "Аудиозвонок"} • Комната ${c.roomCode}'),
                  subtitle: Text(c.date),
                  trailing: IconButton(
                    icon: const Icon(Icons.redo),
                    onPressed: () {
                      _codeCtrl.text = c.roomCode;
                      _startCall(c.isVideo);
                    },
                  ),
                ),
              )),
      ],
    );
  }
}
