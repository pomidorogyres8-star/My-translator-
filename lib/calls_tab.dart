import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'models.dart';
import 'services.dart';
import 'stickers_rewards.dart';
import 'in_app_screens.dart';

class CallsTab extends StatefulWidget {
  final Color topColor;
  final double cornerRadius;
  final String? roomCode;
  final bool iAmEnglishSide;
  final String peerStatus;
  final List<CallRecord> callHistory;
  final List<DaskayUserCard> recentContacts;
  final List<String> blockedTags;
  final String myTag;
  final String myName;
  final bool isRu;
  final Function(String code, bool isEn) onJoinRoom;
  final VoidCallback onLeaveRoom;
  final Function(CallRecord rec) onAddCall;
  final Function(DaskayUserCard user) onSaveContact;

  const CallsTab({
    super.key,
    required this.topColor,
    required this.cornerRadius,
    required this.roomCode,
    required this.iAmEnglishSide,
    required this.peerStatus,
    required this.callHistory,
    required this.recentContacts,
    required this.blockedTags,
    required this.myTag,
    required this.myName,
    required this.isRu,
    required this.onJoinRoom,
    required this.onLeaveRoom,
    required this.onAddCall,
    required this.onSaveContact,
  });

  @override
  State<CallsTab> createState() => _CallsTabState();
}

class _CallsTabState extends State<CallsTab> {
  final TextEditingController _codeCtrl = TextEditingController();
  final TextEditingController _searchCtrl = TextEditingController();
  bool _chooseEn = false;
  bool _searching = false;
  DaskayUserCard? _foundUser;
  String _searchHint = '';

  @override
  void initState() {
    super.initState();
    _codeCtrl.text = widget.roomCode ?? '';
    _chooseEn = widget.iAmEnglishSide;
  }

  String _generateCode() {
    final rnd = 100000 + Random().nextInt(900000);
    setState(() => _codeCtrl.text = rnd.toString());
    return rnd.toString();
  }

  Future<void> _searchUser() async {
    final q = _searchCtrl.text.trim();
    if (q.isEmpty) return;
    final clean = DaskayServices.cleanTag(q);
    if (widget.blockedTags.contains(clean)) {
      setState(() {
        _foundUser = null;
        _searchHint = widget.isRu ? 'Этот пользователь в чёрном списке' : 'User is blocked';
      });
      return;
    }
    setState(() {
      _searching = true;
      _searchHint = '';
    });
    final user = await DaskayServices.findUserByTag(clean);
    if (!mounted) return;
    setState(() {
      _searching = false;
      _foundUser = user;
      if (user == null) {
        _searchHint = widget.isRu
            ? 'Пользователь $clean не найден или скрыт в настройках'
            : 'User $clean not found or hidden in settings';
      }
    });
  }

  Future<void> _connectWithUser(DaskayUserCard user, {required bool startCall}) async {
    widget.onSaveContact(user);
    final code = _generateCode();
    final iAmEn = !user.isEn;
    setState(() => _chooseEn = iAmEn);

    await DaskayServices.sendRoomInvite(
      toTag: user.tag,
      fromTag: widget.myTag,
      fromName: widget.myName,
      roomCode: code,
      isCall: startCall,
    );

    widget.onJoinRoom(code, iAmEn);
    if (startCall && mounted) {
      _openInAppCall(true, overrideCode: code);
    }
  }

  void _openInAppCall(bool isVideo, {String? overrideCode}) {
    var code = overrideCode ?? _codeCtrl.text.trim();
    if (code.isEmpty) code = _generateCode();
    final now = DateTime.now();
    final dateStr =
        '${now.day.toString().padLeft(2, '0')}.${now.month.toString().padLeft(2, '0')} ${now.hour.toString().padLeft(2, '0')}:${now.minute.toString().padLeft(2, '0')}';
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

  Future<void> _pasteInviteLink() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final txt = data?.text ?? '';
    final match = RegExp(r'(\d{4,6})').firstMatch(txt);
    if (match != null) {
      final code = match.group(1)!;
      final friendIsEn = txt.contains('lang=en');
      setState(() {
        _codeCtrl.text = code;
        if (txt.contains('lang=')) _chooseEn = !friendIsEn;
      });
      widget.onJoinRoom(code, _chooseEn);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(widget.isRu
              ? 'В буфере обмена не найдена ссылка или код Daskay'
              : 'No Daskay invite link or code found in clipboard'),
        ),
      );
    }
  }
  void _openQrScanner() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (ctx) => Scaffold(
          appBar: AppBar(
            backgroundColor: widget.topColor,
            foregroundColor: Colors.white,
            title: Text(widget.isRu ? 'Сканировать QR Daskay' : 'Scan Daskay QR'),
          ),
          body: MobileScanner(
            onDetect: (capture) {
              for (final barcode in capture.barcodes) {
                final raw = barcode.rawValue ?? '';
                if (raw.contains('daskay')) {
                  final match = RegExp(r'room=(\d+)').firstMatch(raw);
                  if (match != null) {
                    final code = match.group(1)!;
                    final peerEn = raw.contains('lang=en');
                    Navigator.pop(ctx);
                    setState(() {
                      _codeCtrl.text = code;
                      _chooseEn = !peerEn;
                    });
                    widget.onJoinRoom(code, !peerEn);
                    return;
                  }
                }
              }
            },
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ru = widget.isRu;
    final activeCode = _codeCtrl.text.trim();
    final qrPayload = 'daskay://join?room=$activeCode&lang=${_chooseEn ? "en" : "ru"}';

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
      children: [
        // Поиск по @username
        Container(
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
            color: widget.topColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(widget.cornerRadius),
            border: Border.all(color: widget.topColor.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                ru ? 'Поиск людей по @username' : 'Find People by @username',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchCtrl,
                      decoration: InputDecoration(
                        hintText: ru ? 'Введите @username друга...' : 'Enter friend @username...',
                        prefixIcon: const Icon(Icons.alternate_email, size: 18),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(widget.cornerRadius)),
                        isDense: true,
                      ),
                      onSubmitted: (_) => _searchUser(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  BouncyButton(
                    color: widget.topColor,
                    radius: widget.cornerRadius,
                    onTap: _searchUser,
                    child: _searching
                        ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                        : const Icon(Icons.search, color: Colors.white, size: 20),
                  ),
                ],
              ),
              if (_searchHint.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(_searchHint, style: const TextStyle(color: Colors.grey, fontSize: 12)),
                ),
              if (_foundUser != null) ...[
                const SizedBox(height: 10),
                _userTile(_foundUser!, ru),
              ],
              if (widget.recentContacts.isNotEmpty) ...[
                const SizedBox(height: 12),
                Text(ru ? 'Недавние контакты:' : 'Recent Contacts:', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                const SizedBox(height: 6),
                ...widget.recentContacts.map((c) => Padding(
                      padding: const EdgeInsets.only(bottom: 6),
                      child: _userTile(c, ru),
                    )),
              ],
            ],
          ),
        ),
        const SizedBox(height: 16),

        // QR-код и Комната связи
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: widget.topColor.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(widget.cornerRadius),
            border: Border.all(color: widget.topColor.withValues(alpha: 0.35)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(ru ? 'QR-мост и Комната' : 'QR Bridge & Room', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                  Chip(
                    label: Text(widget.peerStatus, style: const TextStyle(fontSize: 11)),
                    backgroundColor: widget.topColor.withValues(alpha: 0.18),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              if (activeCode.isNotEmpty)
                Center(
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: widget.topColor, width: 2),
                    ),
                    child: QrImageView(
                      data: qrPayload,
                      version: QrVersions.auto,
                      size: 136,
                      eyeStyle: QrEyeStyle(eyeShape: QrEyeShape.circle, color: widget.topColor),
                      dataModuleStyle: QrDataModuleStyle(dataModuleShape: QrDataModuleShape.circle, color: widget.topColor),
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _codeCtrl,
                      keyboardType: TextInputType.number,
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        hintText: ru ? 'Код комнаты' : 'Room code',
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(widget.cornerRadius)),
                        isDense: true,
                      ),
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.qr_code_scanner, color: widget.topColor),
                    tooltip: ru ? 'Сканировать QR' : 'Scan QR',
                    onPressed: _openQrScanner,
                  ),
                  IconButton(
                    icon: Icon(Icons.content_paste_go, color: widget.topColor),
                    tooltip: ru ? 'Вставить ссылку' : 'Paste link',
                    onPressed: _pasteInviteLink,
                  ),
                  IconButton(
                    icon: Icon(Icons.share, color: widget.topColor),
                    tooltip: ru ? 'Поделиться ссылкой' : 'Share link',
                    onPressed: () {
                      final c = activeCode.isEmpty ? _generateCode() : activeCode;
                      final link = 'https://daskay.app{_chooseEn ? "en" : "ru"}';
                      Share.share(ru
                          ? 'Подключайся ко мне в Daskay! Код: $c или ссылка: $link'
                          : 'Join me in Daskay! Code: $c or link: $link');
                    },
                  ),
                ],
              ),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                activeThumbColor: widget.topColor,
                title: Text(_chooseEn ? (ru ? 'Мой язык: Английский' : 'My language: English') : (ru ? 'Мой язык: Русский' : 'My language: Russian')),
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
                        final c = activeCode.isEmpty ? _generateCode() : activeCode;
                        widget.onJoinRoom(c, _chooseEn);
                      },
                      child: Center(
                        child: Text(
                          widget.roomCode == null ? (ru ? 'Открыть комнату' : 'Open Room') : (ru ? 'Обновить' : 'Update'),
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ),
                  ),
                  if (widget.roomCode != null) ...[
                    const SizedBox(width: 8),
                    BouncyButton(
                      color: widget.topColor.withValues(alpha: 0.7),
                      radius: widget.cornerRadius,
                      onTap: widget.onLeaveRoom,
                      child: const Icon(Icons.exit_to_app, color: Colors.white),
                    ),
                  ],
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: BouncyButton(
                      color: widget.topColor,
                      radius: widget.cornerRadius,
                      onTap: () => _openInAppCall(false),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.call, color: Colors.white, size: 18),
                          const SizedBox(width: 6),
                          Text(ru ? 'Аудио' : 'Audio', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: BouncyButton(
                      color: widget.topColor,
                      radius: widget.cornerRadius,
                      onTap: () => _openInAppCall(true),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.videocam, color: Colors.white, size: 18),
                          const SizedBox(width: 6),
                          Text(ru ? 'Видео' : 'Video', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text(ru ? 'История звонков' : 'Call History', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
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

  Widget _userTile(DaskayUserCard user, bool ru) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: widget.topColor.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          DaskayMascotAvatar(presetIndex: user.avatarPreset, tintIndex: user.avatarTint, radius: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${user.name} (${user.tag})', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 13)),
                Text('${user.status} • ${user.isEn ? "EN" : "RU"}', style: const TextStyle(fontSize: 11, color: Colors.grey)),
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.chat_bubble, color: widget.topColor, size: 20),
            tooltip: ru ? 'Написать' : 'Chat',
            onPressed: () => _connectWithUser(user, startCall: false),
          ),
          IconButton(
            icon: Icon(Icons.videocam, color: widget.topColor, size: 22),
            tooltip: ru ? 'Позвонить' : 'Call',
            onPressed: () => _connectWithUser(user, startCall: true),
          ),
        ],
      ),
    );
  }
}
