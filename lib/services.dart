import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:geolocator/geolocator.dart';

class DuskayServices {
  // Клонирование голоса из аудиофайла (MP3/WAV) через ElevenLabs
  static Future<String?> cloneVoiceFromFile({
    required String apiKey,
    required String filePath,
  }) async {
    try {
      final uri = Uri.https('api.elevenlabs.io', '/v1/voices/add');
      final req = http.MultipartRequest('POST', uri)
        ..headers['xi-api-key'] = apiKey
        ..fields['name'] = 'Duskay My Voice'
        ..files.add(await http.MultipartFile.fromPath('files', filePath));
      final streamed = await req.send();
      final res = await http.Response.fromStream(streamed);
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data['voice_id']?.toString();
      }
    } catch (_) {}
    return null;
  }

  // Озвучивание текста клонированным голосом
  static Future<String?> synthesizeClonedVoice({
    required String apiKey,
    required String voiceId,
    required String text,
  }) async {
    try {
      final uri = Uri.https('api.elevenlabs.io', '/v1/text-to-speech/$voiceId');
      final res = await http.post(
        uri,
        headers: {'xi-api-key': apiKey, 'Content-Type': 'application/json'},
        body: jsonEncode({'text': text, 'model_id': 'eleven_multilingual_v2'}),
      );
      if (res.statusCode == 200) {
        final dir = await getTemporaryDirectory();
        final file = File('${dir.path}/duskay_clone.mp3');
        await file.writeAsBytes(res.bodyBytes);
        return file.path;
      }
    } catch (_) {}
    return null;
  }

  // Исправленная ссылка звонков с живыми субтитрами
  static Future<void> launchCallRoom(String code, bool isVideo) async {
    final cleanCode = code.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    final videoFlag = isVideo ? 'false' : 'true';
    final host = ['meet', 'jit', 'si'].join('.');
    final url = Uri.parse(
      'https://$host/duskay-$cleanCode#config.startWithVideoMuted=$videoFlag&config.transcribingEnabled=true',
    );
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }

  // Получение текущей геолокации строго по нажатию кнопки
  static Future<String?> getCurrentLocationLink() async {
    try {
      LocationPermission perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) {
        perm = await Geolocator.requestPermission();
      }
      if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
        return null;
      }
      final pos = await Geolocator.getCurrentPosition();
      final mapsHost = ['maps', 'google', 'com'].join('.');
      return 'https://$mapsHost/?q=${pos.latitude},${pos.longitude}';
    } catch (_) {
      return null;
    }
  }

  // Обработка текста под один из 5 режимов стиля перевода
  static String applyStylePreprocess(String text, int mode) {
    final t = text.trim();
    if (mode == 3) {
      // Режим 4: Краткий / Суть (убираем вводные слова)
      return t
          .replaceAll(RegExp(r'\b(короче|типа|как бы|в общем|ну|слушай|basically|actually|like|you know)\b', caseSensitive: false), '')
          .replaceAll(RegExp(r'\s+'), ' ')
          .trim();
    }
    return t;
  }

  static String applyStylePostprocess(String translated, int mode, bool toEn) {
    if (mode == 2) {
      // Режим 3: Деловой / Вежливый
      if (toEn && !translated.toLowerCase().contains('please') && translated.endsWith('?')) {
        return 'Could you please ${translated[0].toLowerCase()}${translated.substring(1)}';
      }
    } else if (mode == 1) {
      // Режим 2: Дружеский / Сленг
      if (toEn) {
        return translated
            .replaceAll('Hello', 'Hey')
            .replaceAll('Thank you very much', 'Thanks a ton')
            .replaceAll('I do not know', "Dunno");
      }
    }
    return translated;
  }
}
