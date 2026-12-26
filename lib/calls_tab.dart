import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:share_plus/share_plus.dart';
import 'models.dart';
import 'services.dart';
import 'in_app_screens.dart';
import 'stickers_rewards.dart';

class CallsTab extends StatefulWidget {
  final Color topColor;
  final double cornerRadius;
  final String? roomCode;
  final bool iAmEnglishSide;
  final List<Map<String, dynamic>> roomMembers;
  final List<CallRecord> callHistory;
  final List<DaskayUserCard> recentContacts;
  final List<String> blockedTags;
  final String myTag;
  final String myName;
  final bool isRu;
  final bool ghostMode;
  final Function(String code, bool isEnglishSide) onJoinRoom;
  final VoidCallback onLeaveRoom;
  final Function(CallRecord) onAddCall;
  final Function(DaskayUserCard) onSaveContact;

  const CallsTab({
    super.key,
    required this.topColor,
    required this.cornerRadius,
    required this.roomCode,
    required this.iAmEnglishSide,
    required this.roomMembers,
    required this.callHistory,
    required this.recentContacts,
    required this.blockedTags,
    required this.myTag,
    required this.myName,
    required this.isRu,
    required this.ghostMode,
    required this.onJoinRoom,
    required this.onLeaveRoom,
    required this.onAddCall,
    required this.onSaveContact,
  });

  @override
  State<CallsTab> createState() => _CallsTabState();
}

class _CallsTabState extends State<CallsTab> {
  final _codeCtrl = TextEditingController();
  final _searchTagCtrl = TextEditingController();
  final _descCtrl = TextEditingController(text: 'Уютное место для общения, музыки и новых знакомств.');
  DaskayUserCard? _foundUser;
  String _searchStatus = '';
  bool _searching = false;
  bool _isSelfTag = false;

  String _genCode() => (100000 + Random().nextInt(899999)).toString();

  Future<void> _searchUser() async {
    final raw = _searchTagCtrl.text.trim();
    if (raw.isEmpty) return;
    final clean = DaskayServices.cleanTag(raw);

    // Проверка на ввод собственного @username
    if (clean == DaskayServices.cleanTag(widget.myTag)) {
      setState(() {
        _foundUser = null;
        _isSelfTag = true;
        _searchStatus = widget.isRu
            ? '✦ Это ваш собственный @username ($clean)'
            : '✦ This is your own @username ($clean)';
      });
      return;
    }

    if (widget.blockedTags.contains(clean)) {
      setState(() {
        _foundUser = null;
        _isSelfTag = false;
        _searchStatus = widget.isRu ? 'Пользователь в чёрном списке' : 'User is blocked';
      });
      return;
    }

    setState(() {
      _searching = true;
      _isSelfTag = false;
      _searchStatus = '';
      _foundUser = null;
    });

    final user = await DaskayServices.findUserByTag(clean);
    if (!mounted) return;
    setState(() {
      _searching = false;
      _foundUser = user;
      if (user == null) {
        _searchStatus = widget.isRu
            ? 'Пользователь $clean не найден или включил режим Призрака'
            : 'User $clean not found or Ghost Mode is active';
      } else {
        widget.onSaveContact(user);
      }
    });
  }

  Future<void> _inviteUser(DaskayUserCard user, bool withCall) async {
    final code = widget.roomCode ?? _genCode();
    if (widget.roomCode == null) {
      widget.onJoinRoom(code, !widget.isRu);
    }
    final ok = await DaskayServices.sendRoomInvite(
      toTag: user.tag,
      fromTag: widget.ghostMode ? '@ghost' : widget.myTag,
      fromName: widget.ghostMode ? 'Ghost User' : widget.myName,
      roomCode: code,
      isCall: withCall,
    );
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(ok
              ? (widget.isRu ? 'Приглашение отправлено ${user.name}!' : 'Invite sent to ${user.name}!')
              : (widget.isRu ? 'Ошибка сети' : 'Network error')),
        ),
      );
    }
    if (withCall && mounted) _openCall(code, true);
  }

  void _openCall(String code, bool video) {
    widget.onAddCall(
      CallRecord(
        roomCode: code,
        isVideo: video,
        date: DateTime.now().toString().substring(0, 16),
        participants: max(2, widget.roomMembers.length),
      ),
    );
    Navigator.of(context).push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 320),
        pageBuilder: (_, __, ___) => InAppCallScreen(
          roomCode: code,
          userName: widget.ghostMode ? 'Ghost' : widget.myName,
          videoEnabled: video,
          topColor: widget.topColor,
          isRu: widget.isRu,
        ),
        transitionsBuilder: (_, anim, __, child) => FadeTransition(opacity: anim, child: child),
      ),
    );
  }
  @override
  Widget build(BuildContext context) {
    final activeCode = widget.roomCode ?? 'PUBLIC';
    final membersCount = max(1, widget.roomMembers.length);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 100),
      children: [
        // Карточка Daskay Room (как на твоём концепте)
        DaskayGlassBox(
          accent: widget.topColor,
          glow: true,
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  DaskayMascotAvatar(presetIndex: 4, radius: 34, accent: widget.topColor),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Expanded(
                              child: Text(
                                widget.roomCode == null ? 'Daskay Party Room' : 'Room #${widget.roomCode}',
                                style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                              ),
                            ),
                            Icon(Icons.favorite_border_rounded, color: widget.topColor, size: 20),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text(
                          widget.isRu ? 'Общайся. Находи своих. Пати 3+ чел.' : 'Connect. Find your people. Party 3+.',
                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                        ),
                        const SizedBox(height: 8),
                        Wrap(
                          spacing: 6,
                          children: [
                            _metaChip(Icons.people_alt_rounded, '$membersCount'),
                            _metaChip(Icons.public_rounded, widget.roomCode == null ? (widget.isRu ? 'Публичная' : 'Public') : (widget.isRu ? 'Приватная' : 'Private')),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              BouncyButton(
                color: widget.topColor,
                radius: 22,
                onTap: () {
                  final code = widget.roomCode ?? 'DASKAY7';
                  widget.onJoinRoom(code, !widget.isRu);
                },
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Text('✦ ', style: TextStyle(color: Colors.white, fontSize: 15)),
                    Text(
                      widget.roomCode == null
                          ? (widget.isRu ? 'Присоединиться к пати-комнате' : 'Join Party Room')
                          : (widget.isRu ? 'Вы в комнате #${widget.roomCode}' : 'In Room #${widget.roomCode}'),
                      style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
                    ),
                  ],
                ),
              ),
              if (widget.roomCode != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: Colors.white12),
                        onPressed: () => _openCall(widget.roomCode!, false),
                        icon: Icon(Icons.call_rounded, color: widget.topColor, size: 18),
                        label: Text(widget.isRu ? 'Аудио пати' : 'Voice Party', style: const TextStyle(fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: FilledButton.icon(
                        style: FilledButton.styleFrom(backgroundColor: Colors.white12),
                        onPressed: () => _openCall(widget.roomCode!, true),
                        icon: Icon(Icons.videocam_rounded, color: widget.topColor, size: 18),
                        label: Text(widget.isRu ? 'Видео пати' : 'Video Party', style: const TextStyle(fontSize: 12)),
                      ),
                    ),
                    const SizedBox(width: 6),
                    IconButton(
                      icon: const Icon(Icons.logout_rounded, color: Colors.redAccent),
                      onPressed: widget.onLeaveRoom,
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),

        const SizedBox(height: 14),
        // Живой ряд участников пати-комнаты с короной хоста
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              '${widget.isRu ? "Участники пати" : "Party Members"} ($membersCount)',
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
            ),
            TextButton(
              onPressed: () {
                final c = _genCode();
                widget.onJoinRoom(c, !widget.isRu);
              },
              child: Text(widget.isRu ? '+ Своя комната' : '+ New Room', style: TextStyle(color: widget.topColor, fontSize: 12)),
            ),
          ],
        ),
        SizedBox(
          height: 82,
          child: ListView(
            scrollDirection: Axis.horizontal,
            children: [
              _memberCircle(
                name: widget.ghostMode ? 'Ghost' : widget.myName,
                preset: 0,
                isHost: true,
              ),
              ...widget.roomMembers.where((m) => m['tag'] != widget.myTag).map(
                    (m) => _memberCircle(
                      name: m['name']?.toString() ?? 'Guest',
                      preset: m['avatarPreset'] is int ? m['avatarPreset'] : 1,
                      isHost: false,
                    ),
                  ),
              GestureDetector(
                onTap: () {
                  final c = widget.roomCode ?? _genCode();
                  if (widget.roomCode == null) widget.onJoinRoom(c, !widget.isRu);
                  Share.share('Join Daskay Party Room #$c: https://t.me');
                },
                child: Padding(
                  padding: const EdgeInsets.only(right: 12),
                  child: Column(
                    children: [
                      Container(
                        width: 52,
                        height: 52,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: Colors.white.withValues(alpha: 0.08),
                          border: Border.all(color: Colors.white24),
                        ),
                        child: const Icon(Icons.add_rounded, color: Colors.white),
                      ),
                      const SizedBox(height: 4),
                      Text(widget.isRu ? 'Ещё' : 'Invite', style: const TextStyle(color: Colors.white70, fontSize: 11)),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),

        const SizedBox(height: 12),
        // Поиск по @username с проверкой собственного ника
        DaskayGlassBox(
          accent: widget.topColor,
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.isRu ? 'Найти друга по @username' : 'Find Friend by @username',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _searchTagCtrl,
                      style: const TextStyle(color: Colors.white, fontSize: 13),
                      decoration: InputDecoration(
                        hintText: '@username',
                        hintStyle: const TextStyle(color: Colors.white38),
                        filled: true,
                        fillColor: Colors.white.withValues(alpha: 0.06),
                        border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                      ),
                      onSubmitted: (_) => _searchUser(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  IconButton.filled(
                    style: IconButton.styleFrom(backgroundColor: widget.topColor),
                    icon: const Icon(Icons.search_rounded, color: Colors.white),
                    onPressed: _searchUser,
                  ),
                ],
              ),
              if (_searching) const Padding(padding: EdgeInsets.only(top: 8), child: LinearProgressIndicator()),
              if (_searchStatus.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    _searchStatus,
                    style: TextStyle(color: _isSelfTag ? widget.topColor : Colors.white70, fontSize: 12, fontWeight: FontWeight.w600),
                  ),
                ),
              if (_foundUser != null) ...[
                const SizedBox(height: 10),
                Row(
                  children: [
                    DaskayMascotAvatar(
                      presetIndex: _foundUser!.avatarPreset,
                      tintIndex: _foundUser!.avatarTint,
                      radius: 20,
                      accent: widget.topColor,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${_foundUser!.name} (${_foundUser!.tag})',
                            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13),
                          ),
                          if (_foundUser!.pinnedTrackTitle.isNotEmpty)
                            Text('♪ ${_foundUser!.pinnedTrackTitle}', style: TextStyle(color: widget.topColor, fontSize: 11)),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.send_rounded, color: widget.topColor),
                      onPressed: () => _inviteUser(_foundUser!, false),
                    ),
                    IconButton(
                      icon: Icon(Icons.videocam_rounded, color: widget.topColor),
                      onPressed: () => _inviteUser(_foundUser!, true),
                    ),
                  ],
                ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 12),
        DaskayGlassBox(
          accent: widget.topColor,
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _codeCtrl,
                  style: const TextStyle(color: Colors.white, fontSize: 13),
                  decoration: InputDecoration(
                    hintText: widget.isRu ? 'Код комнаты...' : 'Room code...',
                    hintStyle: const TextStyle(color: Colors.white38),
                    filled: true,
                    fillColor: Colors.white.withValues(alpha: 0.06),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
                    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                  ),
                ),
              ),
              const SizedBox(width: 6),
              IconButton(
                icon: Icon(Icons.qr_code_scanner_rounded, color: widget.topColor),
                onPressed: () async {
                  final scanned = await Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => InAppQrScanner(topColor: widget.topColor)),
                  );
                  if (scanned != null && scanned.isNotEmpty) {
                    widget.onJoinRoom(scanned.trim(), !widget.isRu);
                  }
                },
              ),
              IconButton(
                icon: Icon(Icons.qr_code_2_rounded, color: widget.topColor),
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (_) => Dialog(
                      backgroundColor: Colors.white,
                      child: Padding(
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            QrImageView(data: activeCode, size: 190),
                            const SizedBox(height: 8),
                            Text('Room: $activeCode', style: const TextStyle(fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: widget.topColor),
                onPressed: () {
                  if (_codeCtrl.text.trim().isNotEmpty) {
                    widget.onJoinRoom(_codeCtrl.text.trim(), !widget.isRu);
                  }
                },
                child: const Text('OK'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _metaChip(IconData icon, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.white12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 13, color: widget.topColor),
          const SizedBox(width: 4),
          Text(label, style: const TextStyle(color: Colors.white70, fontSize: 11)),
        ],
      ),
    );
  }

  Widget _memberCircle({required String name, required int preset, required bool isHost}) {
    return Padding(
      padding: const EdgeInsets.only(right: 12),
      child: Column(
        children: [
          DaskayMascotAvatar(
            presetIndex: preset,
            radius: 24,
            accent: widget.topColor,
            ghostMode: widget.ghostMode && isHost,
          ),
          const SizedBox(height: 4),
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(name, style: const TextStyle(color: Colors.white, fontSize: 11, fontWeight: FontWeight.w600)),
              if (isHost) ...[
                const SizedBox(width: 3),
                Icon(Icons.workspace_premium_rounded, size: 13, color: widget.topColor),
              ],
            ],
          ),
        ],
      ),
    );
  }
}
