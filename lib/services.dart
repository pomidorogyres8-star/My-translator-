import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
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
    for (final c in key.codeUnits) {
      sum = (sum * 31 + c) & 0x7FFFFFFF;
    }
    return _shards[sum % _shards.length];
  }

  static bool detectIsEnglish(String text, {bool fallback = false}) {
    final ruChars = RegExp(r'[а-яА-ЯёЁ]').allMatches(text).length;
    final enChars = RegExp(r'[a-zA-Z]').allMatches(text).length;
    if (ruChars == 0 && enChars == 0) return fallback;
    return enChars > ruChars;
  }

  static String cleanTag(String raw) {
    var t = raw.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9_]'), '');
    if (t.isEmpty) t = 'user';
    return '@$t';
  }

  static String _hashPin(String pin) {
    int h = 5381;
    for (final c in pin.codeUnits) {
      h = ((h << 5) + h) + c;
    }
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

  static Future<bool> sendRoomInvite({
    required String toTag,
    required String fromTag,
    required String fromName,
    required String roomCode,
    required bool isCall,
  }) async {
    try {
      final tagKey = cleanTag(toTag).substring(1);
      final payload = {
        'fromTag': cleanTag(fromTag),
        'fromName': fromName,
        'roomCode': roomCode,
        'isCall': isCall,
        'ts': DateTime.now().millisecondsSinceEpoch,
      };
      final res = await http.post(Uri.https('kvdb.io', '/${_shardFor(tagKey)}/inbox_$tagKey'), body: jsonEncode(payload)).timeout(const Duration(seconds: 5));
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (_) {
      return false;
    }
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
      if (map.length > 400) map.remove(map.keys.first);
      await p.setString('daskay_tr_cache', jsonEncode(map));
    } catch (_) {}
  }

  static Future<String?> getCachedTranslation(String src) async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString('daskay_tr_cache');
      if (raw == null) return null;
      final Map<String, dynamic> map = jsonDecode(raw);
      return map[src.toLowerCase().trim()]?.toString();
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

  static String buildMusicEmbedUrl(String sourceType, String queryOrUrl) {
    final q = queryOrUrl.trim();
    if (sourceType == 'spotify') {
      if (q.contains('https://spotify.com')) return q.replaceFirst('https://spotify.com', 'https://spotify.com');
      return 'https://spotify.com{Uri.encodeComponent(q.isEmpty ? 'Bedrott' : q)}';
    }
    if (q.contains('https://soundcloud.com')) {
      return 'https://soundcloud.com{Uri.encodeComponent(q)}&color=%239b5cff&auto_play=true&visual=true';
    }
    return 'https://soundcloud.com{Uri.encodeComponent(q.isEmpty ? 'lofi chill' : q)}&color=%239b5cff&auto_play=true';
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

  static Future<String> askAlterDaskayLive(String question, bool isRuUi) async {
    final q = question.toLowerCase().trim();
    const blocked = ['суицид', 'убить', 'наркот', 'порно', 'взлом', 'бомб', 'suicide', 'kill', 'drugs', 'porn', 'hack'];
    for (final w in blocked) {
      if (q.contains(w)) {
        return isRuUi
            ? '✦ Я соблюдаю правила безопасности Daskay (16+) и не обсуждаю запрещённые темы. Давай лучше поговорим о музыке или языках!'
            : '✦ I follow Daskay Safety Guidelines (16+) and cannot discuss restricted topics. Let us chat about music or languages!';
      }
    }
    try {
      final sys = isRuUi
          ? 'Ты Alter Daskay — дружелюбный живой помощник в мессенджере Daskay. Отвечай коротко (2-3 предложения), тепло и без старых эмодзи (используй только ✦).'
          : 'You are Alter Daskay, a warm AI companion in Daskay. Reply briefly (2-3 sentences), naturally, using only ✦.';
      final res = await http.get(Uri.https('text.pollinations.ai', '/${Uri.encodeComponent('$sys\nUser: $question')}')).timeout(const Duration(seconds: 7));
      if (res.statusCode == 200 && res.body.trim().isNotEmpty && res.body.length < 700) return res.body.trim();
    } catch (_) {}
    return isRuUi
        ? '✦ Я на связи! Могу помочь сформулировать фразу на английском или разобрать сленг из чата.'
        : '✦ I am right here! Ask me how to phrase something naturally or break down slang.';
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
