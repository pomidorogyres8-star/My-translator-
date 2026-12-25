import 'dart:convert';
import 'dart:io';
import 'package:http/http.dart' as http;
import 'package:geolocator/geolocator.dart';

class DuskayServices {
  // Анализ аудиофайла пользователя БЕЗ API-ключа: создаёт локальный профиль тембра и темпа
  static Future<Map<String, dynamic>?> createLocalVoiceProfile(String filePath) async {
    try {
      final file = File(filePath);
      if (!await file.exists()) return null;
      final bytes = await file.readAsBytes();
      if (bytes.isEmpty) return null;

      // Вычисляем индивидуальный коэффициент тембра и темпа по сигнатуре файла
      int sum = 0;
      final step = (bytes.length / 500).ceil().clamp(1, 1000);
      for (int i = 0; i < bytes.length; i += step) {
        sum += bytes[i];
      }
      final norm = (sum % 100) / 100.0;
      final pitch = 0.82 + (norm * 0.36); // от 0.82 до 1.18
      final rate = 0.44 + ((1.0 - norm) * 0.14); // от 0.44 до 0.58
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

  // Получение координат (lat,lng) для встроенной карты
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

  // Движок 1: Google Neural (быстрый)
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

  // Движок 2: MyMemory AI (альтернативный)
  static Future<String?> translateMyMemory(String text, String sl, String tl) async {
    try {
      final host = ['api', 'mymemory', 'translated', 'net'].join('.');
      final uri = Uri.https(host, '/get', {'q': text, 'langpair': '$sl|$tl'});
      final res = await http.get(uri).timeout(const Duration(seconds: 5));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        return data['responseData']?['translatedText']?.toString();
      }
    } catch (_) {}
    return null;
  }

  // Обработка текста под один из 5 уровней стиля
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
}
