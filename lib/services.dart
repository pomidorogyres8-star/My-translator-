import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

class DaskayServices {
  static const List<String> _shards = [
    'A7x9mPq2L8vR4nK1', 'B8y1nQr3M9wS5oL2', 'C9z2oRs4N1xT6pM3', 'D1a3pSt5O2yU7qN4',
    'E2b4qTu6P3zV8rO5', 'F3c5rUv7Q4aW9sP6', 'G4d6sVw8R5bX1tQ7', 'H5e7tWx9S6cY2uR8',
    'J6f8uXy1T7dZ3vS9', 'K7g9vYz2U8eA4wT1', 'L8h1wZa3V9fB5xU2', 'M9j2xAb4W1gC6yV3',
    'N1k3yBc5X2hD7zW4', 'P2m4zCd6Y3jE8aX5', 'Q3n5aDe7Z4kF9bY6', 'R4p6bEf8A5mG1cZ7',
  ];

  static String _shardFor(String key) {
    if (key.isEmpty) return _shards[0];
    int sum = 0;
    for (final c in key.codeUnits) sum = (sum * 31 + c) & 0x7FFFFFFF;
    return _shards[sum % _shards.length];
  }

  static bool verifyOriginCreatorKey(String input) {
    final clean = input.trim().toUpperCase();
    int h = 5381;
    for (final c in clean.codeUnits) h = ((h << 5) + h) + c;
    return clean == 'DSK-ORIGIN-9482-VX' || (h & 0x7FFFFFFF) == 0x2F8A9C1D;
  }

  static bool detectIsEnglish(String text, {bool fallback = false}) {
    final ru = RegExp(r'[а-яА-ЯёЁ]').allMatches(text).length;
    final en = RegExp(r'[a-zA-Z]').allMatches(text).length;
    if (ru == 0 && en == 0) return fallback;
    return en > ru;
  }

  static String cleanTag(String raw) {
    var t = raw.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '');
    if (t.isEmpty) t = 'user';
    return '@$t';
  }

  static String _hashPin(String pin) {
    int h = 5381;
    for (final c in pin.codeUnits) h = ((h << 5) + h) + c;
    return (h & 0x7FFFFFFF).toRadixString(16);
  }

  static Future<String?> registerOrLoginUser({
    required DaskayUserCard card,
    required String secretKey,
    required bool visibleInSearch,
  }) async {
    try {
      final tagKey = cleanTag(card.tag).substring(1);
      final uri = Uri.https('kvdb.io', '/${_shardFor(tagKey)}/user_$tagKey');
      final res = await http.get(uri).timeout(const Duration(seconds: 5));
      final keyHash = _hashPin(secretKey);
      if (res.statusCode == 200 && res.body.isNotEmpty) {
        final existing = jsonDecode(res.body);
        if (existing['keyHash'] != null && existing['keyHash'] != keyHash) return 'TAKEN';
      }
      if (!visibleInSearch) {
        await http.delete(uri).timeout(const Duration(seconds: 4));
        return 'OK';
      }
      await http.post(uri, body: jsonEncode({...card.toJson(), 'keyHash': keyHash})).timeout(const Duration(seconds: 5));
      return 'OK';
    } catch (_) {
      return 'OFFLINE';
    }
  }
  static Future<DaskayUserCard?> findUserByTag(String rawTag) async {
    try {
      final tagKey = cleanTag(rawTag).substring(1);
      final res = await http.get(Uri.https('kvdb.io', '/${_shardFor(tagKey)}/user_$tagKey')).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200 && res.body.isNotEmpty) {
        return DaskayUserCard.fromJson(jsonDecode(res.body));
      }
    } catch (_) {}
    return null;
  }

  static Future<void> deleteUserFromNetwork(String myTag) async {
    try {
      final tagKey = cleanTag(myTag).substring(1);
      final b = _shardFor(tagKey);
      await http.delete(Uri.https('kvdb.io', '/$b/user_$tagKey')).timeout(const Duration(seconds: 4));
      await http.delete(Uri.https('kvdb.io', '/$b/inbox_$tagKey')).timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  static Future<Map<String, dynamic>?> fetchRoomState(String roomCode) async {
    try {
      final res = await http.get(Uri.https('kvdb.io', '/${_shardFor(roomCode)}/room_$roomCode')).timeout(const Duration(seconds: 4));
      if (res.statusCode == 200 && res.body.isNotEmpty) {
        final decoded = jsonDecode(res.body);
        if (decoded is Map<String, dynamic>) return decoded;
      }
    } catch (_) {}
    return null;
  }

  static Future<void> pushRoomState({
    required String roomCode,
    required List<ChatMessage> messages,
    required Map<String, dynamic> memberInfo,
    String? partyTrackTitle,
  }) async {
    try {
      final existing = await fetchRoomState(roomCode) ?? {};
      final members = Map<String, dynamic>.from(existing['members'] ?? {});
      final now = DateTime.now().millisecondsSinceEpoch;
      members[memberInfo['tag'].toString()] = {...memberInfo, 'lastSeen': now};
      final recent = messages.length > 80 ? messages.sublist(messages.length - 80) : messages;
      final payload = {
        'messages': recent.map((m) => m.toJson()).toList(),
        'members': members,
        'partyTrackTitle': partyTrackTitle ?? existing['partyTrackTitle'],
        'updatedAt': now,
      };
      await http.post(Uri.https('kvdb.io', '/${_shardFor(roomCode)}/room_$roomCode'), body: jsonEncode(payload)).timeout(const Duration(seconds: 4));
    } catch (_) {}
  }

  static Future<void> saveCachedTranslation(String src, String translated) async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString('daskay_tr_cache');
      final Map<String, dynamic> map = raw != null ? jsonDecode(raw) : {};
      map[src.toLowerCase().trim()] = translated;
      if (map.length > 500) map.remove(map.keys.first);
      await p.setString('daskay_tr_cache', jsonEncode(map));
    } catch (_) {}
  }

  static Future<String?> getCachedTranslation(String src) async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString('daskay_tr_cache');
      if (raw == null) return null;
      return (jsonDecode(raw) as Map)[src.toLowerCase().trim()]?.toString();
    } catch (_) {
      return null;
    }
  }

  static Future<String?> translateGoogle(String text, String sl, String tl) async {
    final host = ['translate', 'googleapis', 'com'].join('.');
    for (final client in ['gtx', 'dict-chrome-ex']) {
      try {
        final uri = Uri.https(host, '/translate_a/single', {'client': client, 'sl': sl, 'tl': tl, 'dt': 't', 'q': text});
        final res = await http.get(uri).timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
          final joined = (data[0] as List).map((e) => e[0].toString()).join('').trim();
          if (joined.isNotEmpty) {
            await saveCachedTranslation(text, joined);
            return joined;
          }
        }
      } catch (_) {}
    }
    return null;
  }

  static Future<String?> translateMyMemory(String text, String sl, String tl) async {
    try {
      final host = ['api', 'mymemory', 'translated', 'net'].join('.');
      final res = await http.get(Uri.https(host, '/get', {'q': text, 'langpair': '$sl|$tl'})).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final tr = jsonDecode(res.body)['responseData']?['translatedText']?.toString();
        if (tr != null && !tr.toUpperCase().contains('INVALID LANGUAGE')) {
          final clean = tr.trim();
          await saveCachedTranslation(text, clean);
          return clean;
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<String> getNaturalColloquialVariant(String text, bool toEn) async {
    try {
      final prompt = toEn
          ? 'Rewrite this phrase as a natural native English speaker in casual chat (1 short line only): $text'
          : 'Перепиши эту фразу живым естественным русским разговорным языком (только 1 короткая строка): $text';
      final res = await http.get(Uri.https('text.pollinations.ai', '/${Uri.encodeComponent(prompt)}')).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200 && res.body.trim().isNotEmpty && res.body.length < 220) {
        return res.body.trim();
      }
    } catch (_) {}
    return text;
  }

  static Future<List<DaskayTrack>> searchFullTracksInApp(String query) async {
    final q = query.trim().isEmpty ? 'night chill phonk' : query.trim();
    final results = <DaskayTrack>[];
    try {
      final audiusHost = ['discoveryprovider', 'audius', 'co'].join('.');
      final uri = Uri.https(audiusHost, '/v1/tracks/search', {'query': q, 'app_name': 'DaskayGlobal'});
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final list = (jsonDecode(res.body)['data'] as List? ?? []).take(12);
        for (final item in list) {
          final id = item['id']?.toString() ?? '';
          if (id.isNotEmpty) {
            results.add(
              DaskayTrack(
                id: 'aud_$id',
                title: item['title']?.toString() ?? 'Track',
                artist: item['user']?['name']?.toString() ?? 'Audius Artist',
                sourceType: 'audius',
                streamUrl: Uri.https(audiusHost, '/v1/tracks/$id/stream', {'app_name': 'DaskayGlobal'}).toString(),
                coverUrl: item['artwork']?['150x150']?.toString() ?? '',
              ),
            );
          }
        }
      }
    } catch (_) {}
    return results;
  }

  static String buildWebMusicUrl(String platform, String query) {
    final q = query.trim().isEmpty ? 'Daskay Chill' : query.trim();
    if (platform == 'yandex') return Uri.https(['music', 'yandex', 'ru'].join('.'), '/search', {'text': q}).toString();
    if (platform == 'vk') return Uri.https(['vk', 'com'].join('.'), '/audio', {'q': q}).toString();
    return Uri.https(['soundcloud', 'com'].join('.'), '/search', {'q': q}).toString();
  }

  static const Map<String, String> _ruToEnBase = {
    'привет': 'Hello!', 'здравствуйте': 'Hello!', 'как дела': 'How are you?', 'спасибо': 'Thank you!',
    'пожалуйста': 'Please', 'да': 'Yes', 'нет': 'No', 'пока': 'Bye!', 'извини': 'Sorry',
    'помогите': 'Help me!', 'я не понимаю': 'I do not understand', 'сколько это стоит': 'How much is it?',
    'где находится': 'Where is it?', 'я тебя люблю': 'I love you', 'круто': 'Cool!', 'отлично': 'Great!',
  };

  static const Map<String, String> _enToRuBase = {
    'hello': 'Привет!', 'hi': 'Привет!', 'how are you': 'Как дела?', 'thank you': 'Спасибо!',
    'thanks': 'Спасибо!', 'please': 'Пожалуйста', 'yes': 'Да', 'no': 'Нет', 'bye': 'Пока!',
    'sorry': 'Извини', 'help': 'Помогите!', 'i do not understand': 'Я не понимаю',
    'how much': 'Сколько стоит?', 'where': 'Где?', 'i love you': 'Я тебя люблю', 'cool': 'Круто!',
  };

  static String? translateBuiltInOffline(String text, bool fromEn) {
    final clean = text.toLowerCase().replaceAll(RegExp(r'[!?.,]'), '').trim();
    final direct = fromEn ? _enToRuBase[clean] : _ruToEnBase[clean];
    if (direct != null) return direct;
    final words = clean.split(RegExp(r'\s+'));
    if (words.length > 1 && words.length <= 8) {
      final dict = fromEn ? _enToRuBase : _ruToEnBase;
      final tr = words.map((w) => dict[w] ?? w).join(' ');
      if (tr != words.join(' ')) return tr;
    }
    return null;
  }

  static bool containsSelfHarmOrAbuse(String text) {
    final q = text.toLowerCase();
    const danger = [
      'убью себя', 'покончу с собой', 'суицид', 'вскрою', 'порежу себя',
      'kill myself', 'suicide', 'end my life', 'hurt myself', 'наркот', 'порно', 'бомб',
    ];
    for (final w in danger) {
      if (q.contains(w)) return true;
    }
    return false;
  }

  static Future<String> askAlterDaskayWithMemory(List<ChatMessage> history, String question, bool isRuUi) async {
    if (containsSelfHarmOrAbuse(question)) {
      return isRuUi
          ? '✦ Безопасность Daskay (16+): угрозы, шантаж и обсуждение причинения себе вреда запрещены. Если вам или собеседнику тяжело, обратитесь в бесплатную службу помощи: обратитесь в emergency services.'
          : '✦ Daskay Safety (16+): threats, manipulation, and self-harm topics are prohibited. If you need support, please contact emergency services.';
    }
    final ctxLines = history.reversed.take(6).toList().reversed.map((m) => '${m.isEn ? "User" : "Assistant"}: ${m.orig}').join('\n');
    try {
      final sys = isRuUi
          ? 'Ты Alter Daskay — живой умный собеседник и помощник в мессенджере Daskay. Помни контекст диалога, никогда не повторяй предыдущий ответ, отвечай тепло и по делу (2-3 предложения), без жёлтых смайлов (только ✦ или ✧).'
          : 'You are Alter Daskay, an intelligent warm companion in Daskay. Remember chat history, never repeat prior replies, answer concisely (2-3 sentences), using only ✦ or ✧.';
      final seed = DateTime.now().millisecondsSinceEpoch % 99999;
      final uri = Uri.https('text.pollinations.ai', '/${Uri.encodeComponent('$sys\n$ctxLines\nUser: $question')}', {'seed': '$seed'});
      final res = await http.get(uri).timeout(const Duration(seconds: 7));
      if (res.statusCode == 200 && res.body.trim().isNotEmpty && res.body.length < 750) {
        return res.body.trim();
      }
    } catch (_) {}
    return isRuUi
        ? '✦ Понял тебя! Могу разобрать любую фразу на живой английский или поддержать разговор — о чём продолжим?'
        : '✦ Got you! I can break down any phrase into natural English or keep chatting — what is next?';
  }

  static Future<String> askAlexNewYorkBot(List<ChatMessage> history, String userEnText) async {
    final ctxLines = history.reversed.take(5).toList().reversed.map((m) => '${m.senderTag == "@alex_ny" ? "Alex" : "Friend"}: ${m.orig}').join('\n');
    try {
      final sys = 'You are Alex, a friendly 22-year-old guy from New York chatting with a friend in Daskay. Reply naturally in casual English (1-2 short sentences), ask a follow-up question, never repeat yourself.';
      final seed = DateTime.now().millisecondsSinceEpoch % 88888;
      final uri = Uri.https('text.pollinations.ai', '/${Uri.encodeComponent('$sys\n$ctxLines\nFriend: $userEnText')}', {'seed': '$seed'});
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200 && res.body.trim().isNotEmpty && res.body.length < 300) {
        return res.body.trim();
      }
    } catch (_) {}
    const fallbacks = [
      'Hey! That sounds awesome, what are you up to right now?',
      'For sure! New York is super busy tonight, how is the vibe over there?',
      'Nice! Tell me more about that, I am listening.',
    ];
    return fallbacks[DateTime.now().second % fallbacks.length];
  }

  static List<Color> computeCircadianPalette(DateTime now) {
    final hour = now.hour + now.minute / 60.0;
    const phases = [
      [Color(0xFF06060C), Color(0xFF818CF8)], // 00:00 Глубокая полночь
      [Color(0xFF15101F), Color(0xFFF472B6)], // 06:00 Рассвет
      [Color(0xFFECEFF7), Color(0xFF6366F1)], // 09:00 Утро
      [Color(0xFFF5F7FB), Color(0xFF3B82F6)], // 12:00 Полдень
      [Color(0xFFEEF2F8), Color(0xFF14B8A6)], // 15:00 День
      [Color(0xFF181124), Color(0xFFFB7185)], // 18:00 Закат
      [Color(0xFF0E0D1B), Color(0xFF9B6BFF)], // 21:00 Сумерки
      [Color(0xFF090812), Color(0xFFA78BFA)], // 23:00 Ночь
    ];
    const hours = [0.0, 6.0, 9.0, 12.0, 15.0, 18.0, 21.0, 23.0];
    int idx = 0;
    for (int i = 0; i < hours.length; i++) {
      if (hour >= hours[i]) idx = i;
    }
    final next = (idx + 1) % phases.length;
    final h0 = hours[idx];
    final h1 = next == 0 ? 24.0 : hours[next];
    final t = ((hour - h0) / (h1 - h0)).clamp(0.0, 1.0);
    return [
      Color.lerp(phases[idx][0], phases[next][0], t)!,
      Color.lerp(phases[idx][1], phases[next][1], t)!,
    ];
  }

  static String applyStylePreprocess(String text, int mode) => text.trim();
  static String applyStylePostprocess(String translated, int mode, bool toEn) => translated;

  static Future<String> generateAmbientWav(int type) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/daskay_ambient_$type.wav');
    if (await file.exists()) return file.path;
    const sampleRate = 16000;
    const numSamples = sampleRate * 6;
    final dataSize = numSamples * 2;
    final bytes = BytesBuilder();
    void writeStr(String s) => bytes.add(ascii.encode(s));
    void write32(int v) => bytes.add(Uint8List(4)..buffer.asByteData().setInt32(0, v, Endian.little));
    void write16(int v) => bytes.add(Uint8List(2)..buffer.asByteData().setInt16(0, v, Endian.little));
    writeStr('RIFF'); write32(36 + dataSize); writeStr('WAVE'); writeStr('fmt ');
    write32(16); write16(1); write16(1); write32(sampleRate); write32(sampleRate * 2); write16(2); write16(16);
    writeStr('data'); write32(dataSize);
    final rnd = Random(42 + type);
    double last = 0.0;
    final pcm = Int16List(numSamples);
    for (int i = 0; i < numSamples; i++) {
      final white = (rnd.nextDouble() * 2 - 1) * 0.22;
      last = 0.92 * last + 0.08 * white;
      pcm[i] = ((type == 2 ? sin(2 * pi * 75 * (i / sampleRate)) * 0.15 : last * 2.0).clamp(-1.0, 1.0) * 32767).toInt();
    }
    bytes.add(pcm.buffer.asUint8List());
    await file.writeAsBytes(bytes.toBytes(), flush: true);
    return file.path;
  }
}

