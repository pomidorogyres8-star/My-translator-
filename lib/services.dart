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

  // Автономный локальный кэш переводов на телефоне
  static Future<void> saveCachedTranslation(String src, String translated) async {
    try {
      final p = await SharedPreferences.getInstance();
      final raw = p.getString('daskay_tr_cache');
      final Map<String, dynamic> map = raw != null ? jsonDecode(raw) : {};
      map[src.toLowerCase().trim()] = translated;
      if (map.length > 400) {
        map.remove(map.keys.first);
      }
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

  // Надёжный переводчик с 2 клиентами и автоповторами
  static Future<String?> translateGoogle(String text, String sl, String tl) async {
    final host = ['translate', 'googleapis', 'com'].join('.');
    for (final client in ['gtx', 'dict-chrome-ex']) {
      try {
        final uri = Uri.https(host, '/translate_a/single', {
          'client': client,
          'sl': sl,
          'tl': tl,
          'dt': 't',
          'q': text,
        });
        final res = await http.get(uri).timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
          final parts = data[0] as List;
          final joined = parts.map((e) => e[0].toString()).join('').trim();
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
      final uri = Uri.https(host, '/get', {'q': text, 'langpair': '$sl|$tl'});
      final res = await http.get(uri).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final tr = data['responseData']?['translatedText']?.toString();
        if (tr != null && !tr.toUpperCase().contains('INVALID LANGUAGE')) {
          final clean = tr.trim();
          await saveCachedTranslation(text, clean);
          return clean;
        }
      }
    } catch (_) {}
    return null;
  }

  // Построение embed-ссылки для SoundCloud или Spotify (поиск или прямая ссылка)
  static String buildMusicEmbedUrl(String sourceType, String queryOrUrl) {
    final q = queryOrUrl.trim();
    if (sourceType == 'spotify') {
      if (q.contains('https://spotify.com')) {
        return q.replaceFirst('https://spotify.com', 'https://spotify.com');
      }
      final enc = Uri.encodeComponent(q.isEmpty ? 'Bedrott' : q);
      return 'https://spotify.com';
    }
    if (q.contains('https://soundcloud.com')) {
      final encUrl = Uri.encodeComponent(q);
      return 'https://soundcloud.com';
    }
    final enc = Uri.encodeComponent(q.isEmpty ? 'lofi chill' : q);
    return 'https://soundcloud.com';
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
    'где туалет': 'Where is the restroom?',
    'счёт пожалуйста': 'The check, please',
    'я из россии': 'I am from Russia',
    'говорите медленнее': 'Speak slower, please',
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
    final direct = fromEn ? _enToRuBase[clean] : _ruToEnBase[clean];
    if (direct != null) return direct;

    final words = clean.split(RegExp(r'\s+'));
    if (words.length > 1 && words.length <= 8) {
      final dict = fromEn ? _enToRuBase : _ruToEnBase;
      final translatedWords = words.map((w) => dict[w] ?? w).toList();
      if (translatedWords.join(' ') != words.join(' ')) {
        return translatedWords.join(' ');
      }
    }
    return null;
  }

  // Живой ИИ-ассистент Alter Daskay с обязательными контент-фильтрами безопасности 16+
  static Future<String> askAlterDaskayLive(String question, bool isRuUi) async {
    final q = question.toLowerCase().trim();
    const blocked = ['суицид', 'убить', 'наркот', 'порно', 'взлом', 'бомб', 'suicide', 'kill', 'drugs', 'porn', 'hack'];
    for (final w in blocked) {
      if (q.contains(w)) {
        return isRuUi
            ? '✦ Я соблюдаю правила безопасности Daskay (16+) и не обсуждаю запрещённые темы. Давай лучше поговорим о музыке, языках или путешествиях!'
            : '✦ I follow Daskay Safety Guidelines (16+) and cannot discuss restricted topics. Let us chat about music, languages, or travel instead!';
      }
    }

    try {
      final sys = isRuUi
          ? 'Ты Alter Daskay — дружелюбный, живой и человечный помощник внутри мессенджера Daskay. Отвечай коротко (2-3 предложения), тепло, без канцелярита и без старых эмодзи (используй только символ ✦). Запрещены темы 18+, насилие, медицина и финансы.'
          : 'You are Alter Daskay, a warm, human-like companion inside Daskay messenger. Reply briefly (2-3 sentences), naturally, no old emojis (use only ✦). Strict safety guardrails: no NSFW, violence, medical or legal advice.';
      final prompt = Uri.encodeComponent('$sys\nUser: $question');
      final res = await http.get(Uri.https('text.pollinations.ai', '/$prompt')).timeout(const Duration(seconds: 7));
      if (res.statusCode == 200 && res.body.trim().isNotEmpty && res.body.length < 700) {
        return res.body.trim();
      }
    } catch (_) {}

    if (q.contains('познаком') || q.contains('meet') || q.contains('привет')) {
      return isRuUi
          ? '✦ Держи пару живых вариантов:\n• "Hey! Nice to meet you, how is your day going?"\n• "Hi there! Love your vibe, where are you from?"'
          : '✦ Try these natural openers:\n• "Привет! Рад познакомиться, как проходит день?"\n• "Привет! Отличный вайб, откуда ты?"';
    }
    return isRuUi
        ? '✦ Я на связи! Могу помочь сформулировать фразу на английском, разобрать сленг из чата или подсказать, как включить режим Призрака и пати-комнату.'
        : '✦ I am right here! Ask me how to phrase something naturally, break down slang, or explore Daskay Global features.';
  }

  static String explainNuance(String orig, String trans, bool isRuUi) {
    final low = '${orig.toLowerCase()} ${trans.toLowerCase()}';
    if (low.contains('break a leg')) {
      return isRuUi ? 'Идиома: «Ни пуха ни пера!» (пожелание удачи).' : 'Idiom: Means "Good luck!" before an event.';
    }
    if (low.contains('dunno') || low.contains('gonna') || low.contains('wanna')) {
      return isRuUi ? 'Разговорное сокращение для живого неформального диалога.' : 'Casual contraction used in everyday speech.';
    }
    return isRuUi
        ? 'Нажми 0.7x для медленного произношения или спроси Alter Daskay (✦) в углу экрана.'
        : 'Tap 0.7x for slow audio or ask Alter Daskay (✦) in the top corner.';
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
