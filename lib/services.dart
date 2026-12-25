import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';

class DuskayServices {
  // Клонирование голоса из аудиофайла (MP3/WAV) через ElevenLabs API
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

  // Озвучивание текста клонированным голосом в MP3
  static Future<String?> synthesizeClonedVoice({
    required String apiKey,
    required String voiceId,
    required String text,
  }) async {
    try {
      final uri = Uri.https('api.elevenlabs.io', '/v1/text-to-speech/$voiceId');
      final res = await http.post(
        uri,
        headers: {
          'xi-api-key': apiKey,
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'text': text,
          'model_id': 'eleven_multilingual_v2',
        }),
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

  // Запуск бесплатного аудио- или видеозвонка по коду комнаты с живыми субтитрами
  static Future<void> launchCallRoom(String code, bool isVideo) async {
    final cleanCode = code.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    final videoFlag = isVideo ? 'false' : 'true';
    final url = Uri.parse(
      'https://jit.si',
    );
    await launchUrl(url, mode: LaunchMode.externalApplication);
  }
}
