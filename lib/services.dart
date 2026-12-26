import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';
import 'package:path_provider/path_provider.dart';
import 'models.dart';

class DaskayServices {
  static const String _bucket = 'A7x9mPq2L8vR4nK1';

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
      final uri = Uri.https('kvdb.io', '/$_bucket/user_$tagKey');
      final res = await http.get(uri).timeout(const Duration(seconds: 5));
      final keyHash = _hashPin(secretKey);

      if (res.statusCode == 200 && res.body.isNotEmpty) {
        final existing = jsonDecode(res.body);
        if (existing['keyHash'] != null && existing['keyHash'] != keyHash) {
          return 'TAKEN';
        }
      }

      if (!visibleInSearch) {
        await http.delete(uri).timeout(const Duration(seconds: 4));
        return 'OK';
      }

      final payload = {
        ...card.toJson(),
        'keyHash': keyHash,
        'updatedAt': DateTime.now().millisecondsSinceEpoch,
      };
      await http.post(uri, body: jsonEncode(payload)).timeout(const Duration(seconds: 5));
      return 'OK';
    } catch (_) {
      return 'OFFLINE';
    }
  }

  static Future<DaskayUserCard?> findUserByTag(String rawTag) async {
    try {
      final tagKey = cleanTag(rawTag).substring(1);
      final uri = Uri.https('kvdb.io', '/$_bucket/user_$tagKey');
      final res = await http.get(uri).timeout(const Duration(seconds: 5));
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
      final uri = Uri.https('kvdb.io', '/$_bucket/inbox_$tagKey');
      final payload = {
        'fromTag': cleanTag(fromTag),
        'fromName': fromName,
        'roomCode': roomCode,
        'isCall': isCall,
        'ts': DateTime.now().millisecondsSinceEpoch,
      };
      final res = await http.post(uri, body: jsonEncode(payload)).timeout(const Duration(seconds: 5));
      return res.statusCode == 200 || res.statusCode == 201;
    } catch (_) {
      return false;
    }
  }

  static Future<Map<String, dynamic>?> checkIncomingInvite(String myTag) async {
    try {
      final tagKey = cleanTag(myTag).substring(1);
      final uri = Uri.https('kvdb.io', '/$_bucket/inbox_$tagKey');
      final res = await http.get(uri).timeout(const Duration(seconds: 4));
      if (res.statusCode == 200 && res.body.isNotEmpty) {
        final data = jsonDecode(res.body);
        final ts = data['ts'] is int ? data['ts'] as int : 0;
        if (DateTime.now().millisecondsSinceEpoch - ts < 90000) {
          return Map<String, dynamic>.from(data);
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<void> clearIncomingInvite(String myTag) async {
    try {
      final tagKey = cleanTag(myTag).substring(1);
      await http.delete(Uri.https('kvdb.io', '/$_bucket/inbox_$tagKey')).timeout(const Duration(seconds: 3));
    } catch (_) {}
  }

  static Future<void> deleteUserFromNetwork(String myTag) async {
    try {
      final tagKey = cleanTag(myTag).substring(1);
      await http.delete(Uri.https('kvdb.io', '/$_bucket/user_$tagKey')).timeout(const Duration(seconds: 4));
      await http.delete(Uri.https('kvdb.io', '/$_bucket/inbox_$tagKey')).timeout(const Duration(seconds: 4));
    } catch (_) {}
  }
  static Future<Map<String, dynamic>?> createLocalVoiceProfile(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return null;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return null;

      int sum = 0;
      final step = (bytes.length / 500).ceil().clamp(1, 1000);
      for (int i = 0; i < bytes.length; i += step) {
        sum += bytes[i];
      }
      final norm = (sum % 100) / 100.0;
      final pitch = 0.82 + (norm * 0.36);
      final rate = 0.44 + ((1.0 - norm) * 0.14);
      final fileName = file.uri.pathSegments.last;

      return {
        'name': fileName,
        'pitch': double.parse(pitch.toStringAsFixed(2)),
        'rate': double.parse(rate.toStringAsFixed(2)),
      };
    } catch (_) {
      return null;
    }
  }

  static Future<String?> getCoordinates() async {
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        return null;
      }
      final pos = await Geolocator.getCurrentPosition();
      return '${pos.latitude},${pos.longitude}';
    } catch (_) {
      return null;
    }
  }

  static Future<String?> translateGoogle(String text, String sl, String tl) async {
    try {
      final host = ['translate', 'googleapis', 'com'].join('.');
      final uri = Uri.https(host, '/translate_a/single', {
        'client': 'gtx',
        'sl': sl,
        'tl': tl,
        'dt': 't',
        'q': text,
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final parts = data[0] as List;
        return parts.map((e) => e[0].toString()).join('');
      }
    } catch (_) {}
    return null;
  }

  static Future<String?> translateMyMemory(String text, String sl, String tl) async {
    try {
      final host = ['api', 'mymemory', 'translated', 'net'].join('.');
      final uri = Uri.https(host, '/get', {'q': text, 'langpair': '$sl|$tl'});
      final res = await http.get(uri).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final tr = data['responseData']?['translatedText']?.toString();
        if (tr != null && !tr.toUpperCase().contains('INVALID LANGUAGE')) {
          return tr;
        }
      }
    } catch (_) {}
    return null;
  }

  static const Map<String, String> _ruToEnBase = {
    'привет': 'Hello!',
    'здравствуйте': 'Hello!',
    'как дела': 'How are you?',
    'как ты': 'How are you doing?',
    'спасибо': 'Thank you!',
    'большое спасибо': 'Thank you so much!',
    'пожалуйста': 'Please / You are welcome',
    'да': 'Yes',
    'нет': 'No',
    'пока': 'Bye!',
    'до свидания': 'Goodbye!',
    'доброе утро': 'Good morning!',
    'добрый вечер': 'Good evening!',
    'спокойной ночи': 'Good night!',
    'извини': 'Sorry',
    'извините': 'Excuse me / Sorry',
    'помогите': 'Help me, please!',
    'я не понимаю': 'I do not understand',
    'сколько это стоит': 'How much does it cost?',
    'где находится': 'Where is it located?',
    'я тебя люблю': 'I love you',
    'всё хорошо': 'Everything is good',
    'отлично': 'Great!',
    'круто': 'Cool!',
    'подожди': 'Wait a second',
    'напиши мне': 'Text me',
    'позвони мне': 'Call me',
    'я устал': 'I am tired',
    'ура': 'Hooray!',
  };

  static const Map<String, String> _enToRuBase = {
    'hello': 'Привет!',
    'hi': 'Привет!',
    'hey': 'Эй, привет!',
    'how are you': 'Как дела?',
    'how are you doing': 'Как ты?',
    'thank you': 'Спасибо!',
    'thanks': 'Спасибо!',
    'please': 'Пожалуйста',
    'yes': 'Да',
    'no': 'Нет',
    'bye': 'Пока!',
    'goodbye': 'До свидания!',
    'good morning': 'Доброе утро!',
    'good evening': 'Добрый вечер!',
    'good night': 'Спокойной ночи!',
    'sorry': 'Извини',
    'excuse me': 'Извините',
    'help': 'Помогите!',
    'i do not understand': 'Я не понимаю',
    'how much': 'Сколько стоит?',
    'where': 'Где?',
    'i love you': 'Я тебя люблю',
    'cool': 'Круто!',
    'great': 'Отлично!',
    'wait': 'Подожди',
    'text me': 'Напиши мне',
    'call me': 'Позвони мне',
    'i am tired': 'Я устал',
  };

  static String? translateBuiltInOffline(String text, bool fromEn) {
    final clean = text.toLowerCase().replaceAll(RegExp(r'[!?.,]'), '').trim();
    return fromEn ? _enToRuBase[clean] : _ruToEnBase[clean];
  }

  static String explainNuance(String orig, String trans, bool isRuUi) {
    final low = '${orig.toLowerCase()} ${trans.toLowerCase()}';
    if (low.contains('break a leg')) {
      return isRuUi
          ? 'Идиома: «Ни пуха ни пера!» (пожелание удачи перед выступлением).'
          : 'Idiom: Means "Good luck!" before a performance.';
    }
    if (low.contains('piece of cake')) {
      return isRuUi
          ? 'Идиома: «Проще простого / пустяки».'
          : 'Idiom: Something very easy to do.';
    }
    if (low.contains('dunno') || low.contains('gonna') || low.contains('wanna')) {
      return isRuUi
          ? 'Разговорное сокращение для неформальной переписки.'
          : 'Casual slang contraction used in informal chat.';
    }
    if (low.contains('could you please')) {
      return isRuUi
          ? 'Вежливый деловой оборот, звучит максимально уважительно.'
          : 'Polite formal phrasing suitable for business or strangers.';
    }
    return isRuUi
        ? 'Совет: нажмите 0.7x для медленного произношения или звёздочку чтобы сохранить в словарь.'
        : 'Tip: Tap 0.7x for slow pronunciation or star to save to your dictionary.';
  }

  static String applyStylePreprocess(String text, int mode) {
    final t = text.trim();
    if (mode == 3) {
      return t
          .replaceAll(RegExp(r'\b(короче|типа|как бы|в общем|ну|слушай|basically|actually|like|you know)\b', caseSensitive: false), '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
    }
    return t;
  }

  static String applyStylePostprocess(String translated, int mode, bool toEn) {
    if (mode == 2 && toEn && !translated.toLowerCase().contains('please') && translated.endsWith('?')) {
      return 'Could you please ${translated[0].toLowerCase()}${translated.substring(1)}';
    } else if (mode == 1 && toEn) {
      return translated
          .replaceAll('Hello', 'Hey')
          .replaceAll('Thank you very much', 'Thanks a ton')
          .replaceAll('I do not know', 'Dunno');
    }
    return translated;
  }

  static Future<String> generateAmbientWav(int type) async {
    final dir = await getTemporaryDirectory();
    final file = File('${dir.path}/daskay_ambient_$type.wav');
    if (await file.exists()) return file.path;

    const sampleRate = 16000;
    const durationSec = 8;
    const numSamples = sampleRate * durationSec;
    final dataSize = numSamples * 2;
    final bytes = BytesBuilder();

    void writeStr(String s) => bytes.add(ascii.encode(s));
    void write32(int v) => bytes.add(Uint8List(4)..buffer.asByteData().setInt32(0, v, Endian.little));
    void write16(int v) => bytes.add(Uint8List(2)..buffer.asByteData().setInt16(0, v, Endian.little));

    writeStr('RIFF');
    write32(36 + dataSize);
    writeStr('WAVE');
    writeStr('fmt ');
    write32(16);
    write16(1);
    write16(1);
    write32(sampleRate);
    write32(sampleRate * 2);
    write16(2);
    write16(16);
    writeStr('data');
    write32(dataSize);

    final rnd = Random(42 + type);
    double last = 0.0;
    final pcm = Int16List(numSamples);

    for (int i = 0; i < numSamples; i++) {
      double sample = 0;
      if (type == 0) {
        final white = (rnd.nextDouble() * 2 - 1) * 0.25;
        last = 0.92 * last + 0.08 * white;
        sample = last * 2.2;
      } else if (type == 1) {
        final hiss = (rnd.nextDouble() * 2 - 1) * 0.03;
        final crackle = rnd.nextDouble() > 0.996 ? (rnd.nextDouble() * 2 - 1) * 0.45 : 0.0;
        sample = hiss + crackle;
      } else {
        final t = i / sampleRate;
        sample = (sin(2 * pi * 65 * t) * 0.14) +
            (sin(2 * pi * 98 * t) * 0.10) +
            (sin(2 * pi * 130.8 * t + sin(t * 1.5)) * 0.08);
      }
      pcm[i] = (sample.clamp(-1.0, 1.0) * 32767).toInt();
    }

    bytes.add(pcm.buffer.asUint8List());
    await file.writeAsBytes(bytes.toBytes(), flush: true);
    return file.path;
  }
}
