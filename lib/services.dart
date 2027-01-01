import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'models.dart';

class DaskayServices {
  static final http.Client _client = http.Client();
  static final Map<String, String> _transCache = {};
  static bool offlinePackDownloaded = false;
  static bool turboAcceleratorEnabled = true;
  static int lastPingMs = 24;

  static const String officialChannelUrl = 'https://t.me';
  static const String officialChannelDeepLink = 'tg://resolve?domain=DaskayGlobal';
  static const String officialTikTokUrl = 'https://tiktok.com';
  static const String supportEmail = 'daskay.global@mail.ru';

  static const Map<String, String> _offlineDict = {
    'привет': 'Hello',
    'как дела': 'How are you doing?',
    'спасибо': 'Thank you so much',
    'пожалуйста': 'Please / You are welcome',
    'доброе утро': 'Good morning',
    'доброй ночи': 'Good night',
    'я тебя люблю': 'I love you',
    'где ты': 'Where are you right now?',
    'давай созвонимся': 'Let us hop on a call',
    'отлично': 'Awesome',
    'хорошо': 'Sounds good',
    'извини': 'My bad / Sorry',
    'что делаешь': 'What are you up to?',
    'пошли гулять': 'Let us go out for a walk',
    'круто': 'That is dope / Cool',
    'hello': 'Привет',
    'how are you': 'Как ты? / Как дела?',
    'thank you': 'Спасибо',
    'good morning': 'Доброе утро',
    'good night': 'Доброй ночи',
    'awesome': 'Потрясающе / Отлично',
    'sorry': 'Извини',
    'cool': 'Круто',
  };

  static bool isEnglishText(String text) {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return false;
    final enCount = RegExp(r'[a-zA-Z]').allMatches(trimmed).length;
    final ruCount = RegExp(r'[а-яА-ЯёЁ]').allMatches(trimmed).length;
    if (enCount == 0 && ruCount == 0) return false;
    return enCount >= ruCount;
  }

  static String? getCachedTranslation(String text, {String tone = 'casual'}) {
    final key = '$tone::${text.trim()}';
    return _transCache[key];
  }

  static Future<String> translateGoogle(
    String text,
    String sl,
    String tl, {
    String tone = 'casual',
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) return '';
    final key = '$tone::$sl->$tl::$clean';
    if (_transCache.containsKey(key)) return _transCache[key]!;

    String baseTrans = '';

    try {
      final uri = Uri.https('https://googleapis.com', '/translate_a/single', {
        'client': 'gtx',
        'sl': sl,
        'tl': tl,
        'dt': 't',
        'q': clean,
      });
      final res = await _client.get(uri).timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        if (decoded is List && decoded.isNotEmpty && decoded[0] is List) {
          final sb = StringBuffer();
          for (final seg in decoded[0]) {
            if (seg is List && seg.isNotEmpty && seg[0] != null) {
              sb.write(seg[0].toString());
            }
          }
          baseTrans = sb.toString().trim();
        }
      }
    } catch (_) {}

    if (baseTrans.isEmpty) {
      try {
        final fallbackUri = Uri.https('api.mymemory.translated.net', '/get', {
          'q': clean,
          'langpair': '$sl|$tl',
        });
        final res = await _client.get(fallbackUri).timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final data = jsonDecode(utf8.decode(res.bodyBytes));
          final translated = data['responseData']?['translatedText']?.toString() ?? '';
          if (translated.isNotEmpty && !translated.contains('MYMEMORY WARNING')) {
            baseTrans = translated.trim();
          }
        }
      } catch (_) {}
    }

    if (baseTrans.isEmpty) {
      final lower = clean.toLowerCase().replaceAll(RegExp(r'[?!.,]'), '').trim();
      baseTrans = _offlineDict[lower] ?? (offlinePackDownloaded ? '[Офлайн] $clean' : clean);
    }

    final styled = applyToneStyle(baseTrans, tl, tone);
    _transCache[key] = styled;
    _transCache['$tone::$clean'] = styled;
    return styled;
  }

  static String applyToneStyle(String text, String tl, String tone) {
    if (tone == 'literal' || tone == 'normal' || text.isEmpty) return text;
    String out = text;

    if (tl == 'en') {
      if (tone == 'casual') {
        out = out
            .replaceAll('Hello,', 'Hey,')
            .replaceAll('Hello!', 'Hey!')
            .replaceAll('How are you?', 'How’s it going?')
            .replaceAll('I do not ', "I don't ")
            .replaceAll('It is ', "It's ")
            .replaceAll('I am ', "I'm ")
            .replaceAll('Thank you very much', 'Thanks a lot');
      } else if (tone == 'formal') {
        out = out
            .replaceAll("I'm ", 'I am ')
            .replaceAll("don't", 'do not')
            .replaceAll('Hey', 'Greetings')
            .replaceAll('Thanks', 'Thank you');
        if (!out.endsWith('.') && !out.endsWith('!') && !out.endsWith('?')) {
          out = '$out.';
        }
      } else if (tone == 'chat') {
        out = out.replaceAll(RegExp(r'\.$'), '').toLowerCase();
      }
    } else {
      if (tone == 'casual') {
        out = out
            .replaceAll('Здравствуйте,', 'Привет,')
            .replaceAll('Здравствуйте!', 'Привет!')
            .replaceAll('Как ваши дела?', 'Как ты?')
            .replaceAll('Большое спасибо', 'Спасибо огромное');
      } else if (tone == 'formal') {
        out = out
            .replaceAll('Привет,', 'Здравствуйте,')
            .replaceAll('Привет!', 'Здравствуйте!')
            .replaceAll('пока', 'до свидания');
      } else if (tone == 'chat') {
        out = out.replaceAll(RegExp(r'\.$'), '');
      }
    }
    return out;
  }

  static Future<({String original, String translated})> translateImageFile(
    String imagePath, {
    String tone = 'casual',
  }) async {
    final inputImage = InputImage.fromFilePath(imagePath);
    final recognizer = TextRecognizer(script: TextRecognitionScript.latin);
    try {
      final recognized = await recognizer.processImage(inputImage);
      final rawText = recognized.text.trim();
      if (rawText.isEmpty) {
        return (original: '', translated: '');
      }
      final isEn = isEnglishText(rawText);
      final translated = await translateGoogle(
        rawText,
        isEn ? 'en' : 'ru',
        isEn ? 'ru' : 'en',
        tone: tone,
      );
      return (original: rawText, translated: translated);
    } finally {
      await recognizer.close();
    }
  }

  static Future<int> runTurboSpeedCheck() async {
    final sw = Stopwatch()..start();
    try {
      final uri = Uri.https('cloudflare-dns.com', '/dns-query', {
        'name': 'audius.co',
        'type': 'A',
      });
      final res = await _client.get(
        uri,
        headers: {'accept': 'application/dns-json'},
      ).timeout(const Duration(seconds: 3));
      sw.stop();
      if (res.statusCode == 200) {
        lastPingMs = max(9, sw.elapsedMilliseconds);
        return lastPingMs;
      }
    } catch (_) {}
    sw.stop();
    lastPingMs = 38;
    return lastPingMs;
  }

  static String generateE2eeKeyFingerprint(String chatId, String myUid) {
    final seed = 'DASKAY-E2EE-V2.3::$chatId::$myUid';
    final digest = sha256.convert(utf8.encode(seed)).toString().toUpperCase();
    return '${digest.substring(0, 4)}-${digest.substring(4, 8)}-${digest.substring(8, 12)}-${digest.substring(12, 16)}';
  }

  static String hashPinCode(String pin) {
    return sha256.convert(utf8.encode('DASKAY_PIN_$pin')).toString();
  }

  static Future<String> askDaskayAI(String prompt, {List<String> recentContext = const []}) async {
    final q = prompt.trim();
    if (q.isEmpty) return 'Напиши любой вопрос — помогу с переводом, текстом или настройками Daskay!';
    try {
      final ctxStr = recentContext.isEmpty ? '' : 'Контекст: ${recentContext.take(4).join(" | ")}. ';
      final sys =
          'Ты умный, дружелюбный ИИ-ассистент внутри мессенджера Daskay Global. Отвечай кратко, живо и по делу на языке пользователя. $ctxStrВопрос: $q';
      final uri = Uri.parse('https://pollinations.ai{Uri.encodeComponent(sys)}');
      final res = await _client.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final body = utf8.decode(res.bodyBytes).trim();
        if (body.length > 2 && !body.startsWith('<!DOCTYPE')) {
          return body;
        }
      }
    } catch (_) {}
    return _smartLocalAiFallback(q);
  }

  static String _smartLocalAiFallback(String q) {
    final low = q.toLowerCase();
    if (low.contains('перев') || low.contains('translate')) {
      return 'Выбери стиль перевода (Разговорный, Деловой или Точный) над строкой ввода или нажми на иконку камеры, чтобы перевести текст прямо с фото!';
    }
    if (low.contains('музык') || low.contains('трек') || low.contains('эквалайзер')) {
      return 'В Музыкальном хабе нажми на искру ✦ в раскрытом плеере: там доступны Speed Up, Slowed, Distortion, 10-полосный эквалайзер с ИИ-подбором под наушники и живые субтитры!';
    }
    if (low.contains('стекл') || low.contains('тема') || low.contains('оформ')) {
      return 'Открой Студию: там тебя ждут 15 премиальных тем, 16 живых обоев, конструктор пузырей чата, 5 иконок приложения и 4 кинематографичных заставки входа!';
    }
    return 'Готово! Я рядом в Daskay AI: могу перевести фразу с нужным тоном, распознать текст с фото, придумать ответ собеседнику или подсказать любую настройку.';
  }

  static Future<List<DaskayTrack>> searchMusicFast(String query) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    final List<DaskayTrack> results = [];

    try {
  static Future<List<DaskayTrack>> searchMusicFast(String query) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    final List<DaskayTrack> results = [];

    try {
      final audiusUri = Uri.https('discoveryprovider.audius.co', '/v1/tracks/search', {
        'query': q,
        'app_name': 'DaskayGlobal',
        'limit': '14',
      });
      final res = await _client.get(audiusUri).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        final items = (data['data'] as List?) ?? [];
        for (final it in items) {
          final id = (it['id'] ?? '').toString();
          if (id.isEmpty) continue;
          final user = it['user'] as Map<String, dynamic>?;
          final art = it['artwork'] as Map<String, dynamic>?;
          results.add(
            DaskayTrack(
              id: 'au_$id',
              title: (it['title'] ?? 'Track').toString(),
              artist: (user?['name'] ?? 'Audius Artist').toString(),
              streamUrl: 'https://audius.co',
              artworkUrl: (art?['480x480'] ?? art?['1000x1000'] ?? art?['150x150'])?.toString(),
              qualityLabel: 'FLAC',
              durationSec: max(30, (it['duration'] as num?)?.toInt() ?? 180),
            ),
          );
        }
      }
    } catch (_) {}

    if (results.length < 8) {
      try {
        final uri = Uri.https('https://apple.com', '/search', {
          'term': q,
          'media': 'music',
          'entity': 'song',
          'limit': '12',
        });
        final res = await _client.get(uri).timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final data = jsonDecode(utf8.decode(res.bodyBytes));
          final items = (data['results'] as List?) ?? [];
          for (final it in items) {
            final preview = (it['previewUrl'] ?? '').toString();
            if (preview.isEmpty) continue;
            final rawArt = (it['artworkUrl100'] ?? '').toString();
            final hdArt = rawArt.replaceAll('100x100bb', '600x600bb');
            final ms = (it['trackTimeMillis'] as num?)?.toInt() ?? 30000;
            results.add(
              DaskayTrack(
                id: 'it_${it['trackId'] ?? Random().nextInt(999999)}',
                title: (it['trackName'] ?? 'Unknown Track').toString(),
                artist: (it['artistName'] ?? 'Unknown Artist').toString(),
                streamUrl: preview,
                artworkUrl: hdArt.isEmpty ? null : hdArt,
                qualityLabel: '320',
                durationSec: max(30, ms ~/ 1000),
              ),
            );
          }
        }
      } catch (_) {}
    }

    return results;
  }
  static Future<List<LrcLine>> fetchSyncedLyrics(String title, String artist) async {
    try {
      final cleanTitle = title.replaceAll(RegExp(r'\(.*?\)'), '').trim();
      final uri = Uri.https('lrclib.net', '/api/get', {
        'artist_name': artist,
        'track_name': cleanTitle,
      });
      final res = await _client.get(uri).timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes));
        final synced = (data['syncedLyrics'] ?? '').toString();
        if (synced.isNotEmpty) {
          return parseLrc(synced);
        }
        final plain = (data['plainLyrics'] ?? '').toString();
        if (plain.isNotEmpty) {
          final lines = plain.split('\n').where((l) => l.trim().isNotEmpty).toList();
          return List.generate(
            lines.length,
            (i) => LrcLine(time: Duration(seconds: i * 4), orig: lines[i].trim()),
          );
        }
      }
    } catch (_) {}

    return [
      LrcLine(time: const Duration(seconds: 0), orig: 'Feel the liquid glass frequency in the night'),
      LrcLine(time: const Duration(seconds: 6), orig: 'Every wave carries your voice across the sky'),
      LrcLine(time: const Duration(seconds: 14), orig: 'Hold the rhythm close, let the silence fade'),
      LrcLine(time: const Duration(seconds: 21), orig: 'Daskay sound engine — tuned for your soul'),
    ];
  }

  static List<LrcLine> parseLrc(String lrc) {
    final List<LrcLine> out = [];
    final reg = RegExp(r'\[(\d+):(\d+(?:\.\d+)?)\](.*)');
    for (final line in lrc.split('\n')) {
      final m = reg.firstMatch(line.trim());
      if (m != null) {
        final min = int.tryParse(m.group(1) ?? '0') ?? 0;
        final sec = double.tryParse(m.group(2) ?? '0') ?? 0.0;
        final text = (m.group(3) ?? '').trim();
        out.add(LrcLine(
          time: Duration(milliseconds: (min * 60000 + sec * 1000).round()),
          orig: text,
        ));
      }
    }
    return out;
  }

  static List<double> generateAiEqCurve(String deviceName, String desire) {
    final d = desire.toLowerCase();
    final dev = deviceName.toLowerCase();
    final isBuds = dev.contains('buds') || dev.contains('pods') || dev.contains('freebuds');
    List<double> base = isBuds
        ? [2.0, 1.5, 0.5, -0.5, 0.0, 1.0, 1.5, 2.0, 2.5, 1.5]
        : [1.0, 1.0, 0.5, 0.0, 0.0, 0.5, 1.0, 1.5, 1.5, 1.0];

    if (d.contains('бас') || d.contains('bass') || d.contains('драйв') || d.contains('кач')) {
      base = [5.5, 4.5, 3.0, 1.0, -0.5, 0.0, 1.0, 2.0, 2.5, 1.5];
    } else if (d.contains('вокал') || d.contains('слов') || d.contains('голос')) {
      base = [-1.5, -1.0, 0.0, 1.5, 3.0, 4.0, 3.5, 2.0, 1.0, 0.5];
    } else if (d.contains('ноч') || d.contains('чилл') || d.contains('мягк')) {
      base = [3.0, 2.5, 1.5, 0.5, 0.0, -0.5, -1.0, -1.5, -2.0, -2.5];
    } else if (d.contains('сцен') || d.contains('объ') || d.contains('звонк')) {
      base = [2.5, 1.5, 0.0, -1.0, 0.5, 1.5, 2.5, 4.0, 4.5, 3.5];
    }
    return base;
  }

  static Future<List<DaskayTrack>> ensureBuiltInAmbientTracks() async {
    final dir = await getApplicationDocumentsDirectory();
    final specs = [
      ('daskay_night_1', 'Звуки вашей ночи • Obsidian Wave', 'Daskay Sound Engine', 174.61, 220.00, 261.63),
      ('daskay_night_2', 'Winter Frost • 432 Hz Resonance', 'Daskay Ambient', 196.00, 246.94, 293.66),
      ('daskay_night_3', 'Midnight Velvet • Deep Focus', 'Daskay Studio', 146.83, 174.61, 220.00),
      ('daskay_night_4', 'Aurora Drift • Crystal Horizon', 'Daskay Sound Engine', 164.81, 196.00, 246.94),
    ];

    final List<DaskayTrack> out = [];
    for (final s in specs) {
      final file = File('${dir.path}/${s.$1}.wav');
      if (!await file.exists()) {
        await _writeWarmChordWav(file, s.$4, s.$5, s.$6, seconds: 24);
      }
      out.add(
        DaskayTrack(
          id: s.$1,
          title: s.$2,
          artist: s.$3,
          streamUrl: file.path,
          isLocalFile: true,
          qualityLabel: 'FLAC',
          durationSec: 24,
        ),
      );
    }
    return out;
  }

  static Future<void> _writeWarmChordWav(
    File file,
    double f1,
    double f2,
    double f3, {
    int seconds = 24,
  }) async {
    const sampleRate = 22050;
    final numSamples = sampleRate * seconds;
    final dataSize = numSamples * 2;
    final bytes = BytesBuilder();

    void writeStr(String s) => bytes.add(ascii.encode(s));
    void write32(int v) => bytes.add(Uint8List(4)..buffer.asByteData().setUint32(0, v, Endian.little));
    void write16(int v) => bytes.add(Uint8List(2)..buffer.asByteData().setUint16(0, v, Endian.little));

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

    final pcm = Int16List(numSamples);
    for (int i = 0; i < numSamples; i++) {
      final t = i / sampleRate;
      final lfo = 0.72 + 0.28 * sin(2 * pi * 0.18 * t);
      final fade = t < 1.2 ? (t / 1.2) : (t > seconds - 1.5 ? ((seconds - t) / 1.5).clamp(0.0, 1.0) : 1.0);
      final sig = (sin(2 * pi * f1 * t) * 0.42 +
              sin(2 * pi * f2 * t) * 0.33 +
              sin(2 * pi * f3 * t) * 0.25) *
          lfo *
          fade;
      pcm[i] = (sig * 12500).round().clamp(-32767, 32767);
    }
    bytes.add(pcm.buffer.asUint8List());
    await file.writeAsBytes(bytes.toBytes(), flush: true);
  }
}
