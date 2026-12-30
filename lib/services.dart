import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'models.dart';

class DaskayServices {
  static final http.Client _client = http.Client();
  static final Map<String, String> _transCache = {};
  static bool offlinePackDownloaded = false;

  static const String firebaseUrl = 'https://firebaseio.com';
  static const String officialChannelUrl = 'https://t.me';
  static const String officialChannelDeepLink = 'tg://resolve?domain=DaskayGlobal';

  static const Map<String, String> _offlineDict = {
    'привет': 'Hello',
    'как дела': 'How are you',
    'спасибо': 'Thank you',
    'пожалуйста': 'Please / You are welcome',
    'доброе утро': 'Good morning',
    'доброй ночи': 'Good night',
    'я тебя люблю': 'I love you',
    'где ты': 'Where are you',
    'давай созвонимся': 'Let us call',
    'отлично': 'Awesome',
    'хорошо': 'Good / Okay',
    'извини': 'Sorry',
    'что делаешь': 'What are you doing',
    'пошли гулять': 'Let us go for a walk',
    'круто': 'Cool',
    'hello': 'Привет',
    'how are you': 'Как дела',
    'thank you': 'Спасибо',
    'good morning': 'Доброе утро',
    'good night': 'Доброй ночи',
    'awesome': 'Отлично',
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

  static String? getCachedTranslation(String text, {String tone = 'normal'}) {
    final key = '$tone::${text.trim()}';
    return _transCache[key];
  }

  static Future<String> translateGoogle(
    String text,
    String sl,
    String tl, {
    String tone = 'normal',
  }) async {
    final clean = text.trim();
    if (clean.isEmpty) return '';
    final key = '$tone::$sl->$tl::$clean';
    if (_transCache.containsKey(key)) return _transCache[key]!;

    String baseTrans = '';
    try {
      final uri = Uri.parse(
        'https://googleapis.com{Uri.encodeComponent(clean)}',
      );
      final res = await _client.get(uri).timeout(const Duration(milliseconds: 2800));
      if (res.statusCode == 200) {
        final decoded = jsonDecode(res.body);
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
      final lower = clean.toLowerCase().replaceAll(RegExp(r'[?!.,]'), '').trim();
      baseTrans = _offlineDict[lower] ?? (offlinePackDownloaded ? '[Офлайн] $clean' : clean);
    }

    final styled = applyToneStyle(baseTrans, tl, tone);
    _transCache[key] = styled;
    _transCache['$tone::$clean'] = styled;
    return styled;
  }

  static String applyToneStyle(String text, String tl, String tone) {
    if (tone == 'normal' || text.isEmpty) return text;
    if (tl == 'en') {
      if (tone == 'casual') return 'Hey, ${text[0].toLowerCase()}${text.substring(1)} ✨';
      if (tone == 'formal') return 'Kindly note: $text';
      if (tone == 'warm') return '$text ♥︎';
    } else {
      if (tone == 'casual') return 'Слушай, ${text[0].toLowerCase()}${text.substring(1)} ✨';
      if (tone == 'formal') return 'Сообщаю вам: $text';
      if (tone == 'warm') return '$text ♥︎';
    }
    return text;
  }

  static Future<String> askDaskayAI(String prompt, {List<String> recentContext = const []}) async {
    final q = prompt.trim();
    if (q.isEmpty) return 'Напиши любой вопрос — помогу с переводом, текстом или настройками Daskay!';
    try {
      final ctxStr = recentContext.isEmpty ? '' : 'Контекст: ${recentContext.take(4).join(" | ")}. ';
      final sys = 'Ты умный, дружелюбный ИИ-ассистент внутри мессенджера Daskay Global. Отвечай кратко, живо и по делу на языке пользователя. $ctxStrВопрос: $q';
      final uri = Uri.parse('https://pollinations.ai{Uri.encodeComponent(sys)}');
      final res = await _client.get(uri).timeout(const Duration(seconds: 4));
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
      return 'Чтобы перевести фразу как носитель: напиши её в чат или выбери «Тон: Дружеский / Деловой» прямо над клавиатурой — я сразу подберу естественный вариант!';
    }
    if (low.contains('пост') || low.contains('иде')) {
      return 'Идея для поста в канал:\n«Иногда лучшие разговоры случаются ночью — без лишнего шума, когда слова сами находят правильный перевод ✦»';
    }
    if (low.contains('музык') || low.contains('трек') || low.contains('эквалайзер')) {
      return 'В Музыкальном хабе нажми на искру ✦ в раскрытом плеере: там доступны Speed Up, Slowed, 10-полосный эквалайзер с ИИ-подбором под наушники и живые субтитры!';
    }
    if (low.contains('стекл') || low.contains('тема') || low.contains('оформ')) {
      return 'Открой Профиль → Настройки: там тебя ждут 9 тем (включая «Зимний иней»), 11 живых обоев, 5 иконок приложения и 4 кинематографичных заставки входа!';
    }
    return 'Готово! Я рядом в Daskay AI: могу перевести фразу с нужным тоном, придумать ответ собеседнику, написать текст поста или подсказать любую настройку.';
  }
  static Future<List<DaskayTrack>> searchMusicFast(String query) async {
    final q = query.trim();
    if (q.isEmpty) return [];
    final List<DaskayTrack> results = [];

    try {
      final uri = Uri.parse(
        'https://apple.com{Uri.encodeComponent(q)}',
      );
      final res = await _client.get(uri).timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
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

    if (results.length < 6) {
      try {
        final audiusUri = Uri.parse(
          'https://audius.co{Uri.encodeComponent(q)}&limit=10',
        );
        final res = await _client.get(audiusUri).timeout(const Duration(seconds: 4));
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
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
                artworkUrl: (art?['480x480'] ?? art?['150x150'])?.toString(),
                qualityLabel: 'FLAC',
                durationSec: (it['duration'] as num?)?.toInt() ?? 180,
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
      final uri = Uri.parse(
        'https://lrclib.net{Uri.encodeComponent(artist)}&track_name=${Uri.encodeComponent(cleanTitle)}',
      );
      final res = await _client.get(uri).timeout(const Duration(seconds: 4));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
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
