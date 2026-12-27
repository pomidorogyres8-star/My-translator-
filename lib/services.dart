import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'models.dart';

class DaskayServices {
  static String cleanTag(String raw) {
    var t = raw.trim().toLowerCase().replaceAll(RegExp(r'[^a-z0-9_@]'), '');
    if (t.isEmpty) t = 'user';
    if (!t.startsWith('@')) t = '@$t';
    return t;
  }

  static bool detectIsEnglish(String text) {
    final en = RegExp(r'[A-Za-z]').allMatches(text).length;
    final ru = RegExp(r'[А-Яа-яЁё]').allMatches(text).length;
    return en > ru;
  }

  static bool verifyOriginCreatorKey(String input) {
    final clean = input.trim().toUpperCase();
    final expected = String.fromCharCodes([68, 83, 75, 45, 65, 82, 67, 72, 45, 50, 48, 50, 54, 45, 86, 55]);
    final h1 = sha256.convert(utf8.encode(clean)).toString();
    final h2 = sha256.convert(utf8.encode(expected)).toString();
    return h1 == h2;
  }

  static bool containsForbiddenHarmOrThreat(String text) {
    final low = text.toLowerCase();
    const blocked = [
      'убью себя', 'покончу с собой', 'суицид', 'вскрою вены',
      'причиню себе вред', 'сделай это иначе я', 'kill myself', 'commit suicide',
    ];
    for (final w in blocked) {
      if (low.contains(w)) return true;
    }
    return false;
  }

  static List<Color> computeCircadianPalette(DateTime now) {
    final h = now.hour + now.minute / 60.0;
    if (h < 5) return [const Color(0xFF06060C), const Color(0xFF7C5CFF)];
    if (h < 7.5) return [const Color(0xFF130E24), const Color(0xFFFF7EB3)];
    if (h < 10.5) return [const Color(0xFFF3F6FC), const Color(0xFF3B82F6)];
    if (h < 14.5) return [const Color(0xFFF8FAFC), const Color(0xFF0EA5E9)];
    if (h < 17.5) return [const Color(0xFFF5F3FF), const Color(0xFF8B5CF6)];
    if (h < 20.0) return [const Color(0xFF1B1026), const Color(0xFFF43F5E)];
    if (h < 22.5) return [const Color(0xFF0E0D1B), const Color(0xFF9B6BFF)];
    return [const Color(0xFF080810), const Color(0xFF6366F1)];
  }

  static Future<String?> getCachedTranslation(String text) async {
    final p = await SharedPreferences.getInstance();
    return p.getString('tr_cache_${text.trim().toLowerCase()}');
  }

  static Future<void> _saveCache(String orig, String trans) async {
    final p = await SharedPreferences.getInstance();
    await p.setString('tr_cache_${orig.trim().toLowerCase()}', trans);
  }

  static Future<String?> translateGoogle(String text, String sl, String tl, {int style = 0}) async {
    try {
      final uri = Uri.https('https://googleapis.com', '/translate_a/single', {
        'client': 'gtx', 'sl': sl, 'tl': tl, 'dt': 't', 'q': text,
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final buf = StringBuffer();
        for (final seg in data[0]) {
          if (seg[0] != null) buf.write(seg[0]);
        }
        final out = buf.toString().trim();
        if (out.isNotEmpty) {
          await _saveCache(text, out);
          return out;
        }
      }
    } catch (_) {}
    return null;
  }

  static Future<String?> translateMyMemory(String text, String sl, String tl) async {
    try {
      final uri = Uri.https('api.mymemory.translated.net', '/get', {
        'q': text, 'langpair': '$sl|$tl',
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final out = jsonDecode(res.body)['responseData']?['translatedText']?.toString().trim() ?? '';
        if (out.isNotEmpty) {
          await _saveCache(text, out);
          return out;
        }
      }
    } catch (_) {}
    return null;
  }

  static String? translateBuiltInOffline(String text, bool fromEn) {
    final key = text.trim().toLowerCase().replaceAll(RegExp(r'[!?.,]'), '');
    const mapRuEn = {
      'привет': 'Hello', 'как дела': 'How are you?', 'спасибо': 'Thank you',
      'пока': 'Goodbye', 'да': 'Yes', 'нет': 'No', 'помоги': 'Help me',
    };
    if (!fromEn && mapRuEn.containsKey(key)) return mapRuEn[key];
    for (final e in mapRuEn.entries) {
      if (fromEn && e.value.toLowerCase().replaceAll('?', '') == key) return e.key;
    }
    return null;
  }

  static Future<String> askAlterDaskayWithMemory(List<ChatMessage> history, String prompt, bool isRu, {int personaMode = 0}) async {
    final rolePrompts = [
      isRu ? 'Ты Alter Daskay — умный, живой и дружелюбный ИИ-напарник в мессенджере Daskay. Отвечай чётко, тепло и по делу без HTML и лишних символов.' : 'You are Alter Daskay — a smart, witty AI companion inside Daskay messenger. Reply naturally without HTML.',
      isRu ? 'Ты носитель английского из Нью-Йорка. Переведи фразу пользователя на живой разговорный сленг и объясни 2-3 крутых выражения.' : 'You are a native NYC speaker. Rewrite the user phrase into natural street slang and explain key idioms.',
      isRu ? 'Ты строгий, но добрый репетитор английского. Найди ошибки в тексте пользователя, покажи правильный вариант и объясни правило в 2 строках.' : 'You are a friendly English tutor. Fix mistakes in the user text and explain clearly.',
      isRu ? 'Ты креативный продюсер каналов и музыки. Придумай яркий, цепляющий текст для поста или описания.' : 'You are a creative producer. Write an engaging post or caption.',
    ];
    try {
      final msgs = <Map<String, String>>[
        {'role': 'system', 'content': rolePrompts[personaMode.clamp(0, 3)]},
      ];
      final recent = history.length > 10 ? history.sublist(history.length - 10) : history;
      for (final m in recent) {
        if (m.orig.trim().isEmpty) continue;
        msgs.add({
          'role': m.senderTag == '@alter' ? 'assistant' : 'user',
          'content': m.orig.trim(),
        });
      }
      msgs.add({'role': 'user', 'content': prompt.trim()});

      final res = await http.post(
        Uri.parse('https://pollinations.ai'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'model': 'openai', 'messages': msgs, 'seed': Random().nextInt(99999)}),
      ).timeout(const Duration(seconds: 12));

      if (res.statusCode == 200) {
        final decoded = jsonDecode(utf8.decode(res.bodyBytes));
        final content = decoded['choices']?[0]?['message']?['content']?.toString().trim() ?? '';
        if (content.isNotEmpty && !content.contains('<html') && !content.contains('Pollinations')) {
          return content;
        }
      }
    } catch (_) {}

    final low = prompt.toLowerCase();
    if (low.contains('сленг') || low.contains('slang')) {
      return isRu
          ? 'В живом английском вместо сухого «I understand» носители говорят «I feel you» или «Gotcha». Напиши любую фразу — разберу её на современный сленг!'
          : 'Instead of formal "I understand", native speakers say "I feel you" or "Gotcha". Send any phrase!';
    }
    if (low.contains('пост') || low.contains('иде')) {
      return isRu
          ? 'Идея для поста в канал: «3 короткие фразы на английском, после которых носители примут тебя за своего». Написать готовый черновик?'
          : 'Channel post idea: "3 short English phrases that make you sound like a local". Want a draft?';
    }
    return isRu
        ? 'Я на связи ✦ Переключи сверху режим (Напарник / Носитель EN / Репетитор / Креатор) или напиши любой запрос!'
        : 'I am ready ✦ Pick a persona mode above or send any message!';
  }

  static Future<String> askSandboxTestBot(List<ChatMessage> history, String enText) async {
    try {
      final res = await http.post(
        Uri.parse('https://pollinations.ai'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'model': 'openai',
          'messages': [
            {'role': 'system', 'content': 'You are an English conversation sandbox partner. Reply in 1-2 natural English sentences.'},
            {'role': 'user', 'content': enText},
          ],
        }),
      ).timeout(const Duration(seconds: 10));
      if (res.statusCode == 200) {
        final out = jsonDecode(utf8.decode(res.bodyBytes))['choices']?[0]?['message']?['content']?.toString().trim() ?? '';
        if (out.isNotEmpty && !out.contains('<html')) return out;
      }
    } catch (_) {}
    return 'Got it! That sounds really clean. Let us test another phrase or voice message!';
  }

  static Future<List<DaskayTrack>> searchFullTracksInApp(String query) async {
    final q = query.trim().isEmpty ? 'phonk ambient electronic' : query.trim();
    final found = <DaskayTrack>[];
    try {
      final uri = Uri.https('discoveryprovider.audius.co', '/v1/tracks/search', {
        'query': q, 'app_name': 'DaskayGlobal', 'limit': '20',
      });
      final res = await http.get(uri).timeout(const Duration(seconds: 7));
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body)['data'] as List? ?? [];
        for (final item in data) {
          final id = item['id']?.toString() ?? '';
          final title = item['title']?.toString() ?? 'Track';
          final artist = item['user']?['name']?.toString() ?? 'Artist';
          final dur = item['duration'] is int ? item['duration'] as int : 180;
          final isLossless = item['is_downloadable'] == true;
          if (id.isNotEmpty) {
            found.add(DaskayTrack(
              id: 'aud_$id',
              title: title,
              artist: artist,
              sourceType: 'audius',
              streamUrl: 'https://audius.co',
              qualityLabel: isLossless ? 'FLAC 1411' : 'HQ 320',
              durationSec: dur,
            ));
          }
        }
      }
    } catch (_) {}

    if (found.isEmpty) {
      found.addAll(builtInStudioTracks);
    }
    return found;
  }

  static const List<DaskayTrack> builtInStudioTracks = [
    DaskayTrack(id: 'amb_0', title: 'Silk Rain Studio', artist: 'Daskay Hi-Fi', sourceType: 'ambient', streamUrl: '0', qualityLabel: 'WAV 48kHz', durationSec: 240),
    DaskayTrack(id: 'amb_1', title: 'Midnight Tokyo Drift', artist: 'Daskay Phonk', sourceType: 'ambient', streamUrl: '1', qualityLabel: 'WAV 48kHz', durationSec: 210),
    DaskayTrack(id: 'amb_2', title: 'Deep Sub Cosmos', artist: 'Daskay Sound', sourceType: 'ambient', streamUrl: '2', qualityLabel: 'WAV 48kHz', durationSec: 260),
    DaskayTrack(id: 'amb_3', title: 'Crystal Horizon', artist: 'Daskay Ambient', sourceType: 'ambient', streamUrl: '3', qualityLabel: 'WAV 48kHz', durationSec: 225),
  ];

  static Future<String> generateAmbientWav(int presetIndex) async {
    final dir = await getTemporaryDirectory();
    final f = File('${dir.path}/dask_hifi_48k_$presetIndex.wav');
    if (await f.exists()) return f.path;
    const sampleRate = 48000;
    const seconds = 12;
    const numSamples = sampleRate * seconds;
    const numChannels = 2;
    final dataSize = numSamples * numChannels * 2;
    final bytes = BytesBuilder();
    void w32(int v) => bytes.add([v & 0xff, (v >> 8) & 0xff, (v >> 16) & 0xff, (v >> 24) & 0xff]);
    void w16(int v) => bytes.add([v & 0xff, (v >> 8) & 0xff]);
    bytes.add(ascii.encode('RIFF'));
    w32(36 + dataSize);
    bytes.add(ascii.encode('WAVEfmt '));
    w32(16);
    w16(1);
    w16(numChannels);
    w32(sampleRate);
    w32(sampleRate * numChannels * 2);
    w16(numChannels * 2);
    w16(16);
    bytes.add(ascii.encode('data'));
    w32(dataSize);

    final chords = [
      [110.0, 164.81, 220.0, 261.63],
      [98.0, 146.83, 196.0, 246.94],
      [82.41, 130.81, 164.81, 246.94],
      [130.81, 196.0, 246.94, 329.63],
    ];
    final c = chords[presetIndex % chords.length];
    for (int i = 0; i < numSamples; i++) {
      final t = i / sampleRate;
      final env = 0.5 + 0.5 * sin(2 * pi * t / seconds - pi / 2);
      final panL = 0.5 + 0.35 * sin(2 * pi * t * 0.25);
      final panR = 1.0 - panL;
      double s = 0;
      for (int k = 0; k < c.length; k++) {
        s += sin(2 * pi * c[k] * t + sin(t * (k + 1) * 0.4)) * (0.24 / (k + 1));
      }
      s += sin(2 * pi * (c[0] * 0.5) * t) * 0.16;
      final valL = (s * env * panL * 24000).clamp(-32767, 32767).toInt();
      final valR = (s * env * panR * 24000).clamp(-32767, 32767).toInt();
      w16(valL);
      w16(valR);
    }
    await f.writeAsBytes(bytes.toBytes(), flush: true);
    return f.path;
  }

  static Future<void> registerOrLoginUser({
    required DaskayUserCard card,
    required String secretKey,
    required bool visibleInSearch,
  }) async {
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('dask_local_directory') ?? '[]';
    final list = List<Map<String, dynamic>>.from(jsonDecode(raw));
    list.removeWhere((e) => e['tag'] == card.tag);
    if (visibleInSearch) {
      list.add({
        'tag': card.tag, 'name': card.name, 'bio': card.bio, 'status': card.status,
        'avatarPreset': card.avatarPreset, 'avatarTint': card.avatarTint,
        'frameStyle': card.frameStyle, 'activeBadge': card.activeBadge,
        'isOrigin': card.isOrigin, 'isChannel': card.isChannel, 'secret': secretKey,
      });
    }
    await p.setString('dask_local_directory', jsonEncode(list));
  }

  static Future<DaskayUserCard?> findUserByTag(String rawTag) async {
    final tag = cleanTag(rawTag);
    if (tag == '@daskayglobal') {
      return const DaskayUserCard(
        tag: '@daskayglobal',
        name: 'Daskay Official Channel',
        bio: 'Новости обновлений, стикеры и живой эфир Daskay Global ✦',
        avatarPreset: 0,
        avatarTint: 0,
        frameStyle: 2,
        activeBadge: 'origin_creator',
        isOrigin: true,
        isChannel: true,
      );
    }
    final p = await SharedPreferences.getInstance();
    final raw = p.getString('dask_local_directory') ?? '[]';
    final list = List<Map<String, dynamic>>.from(jsonDecode(raw));
    for (final e in list) {
      if (e['tag'] == tag) {
        return DaskayUserCard(
          tag: e['tag'],
          name: e['name'] ?? tag,
          bio: e['bio'] ?? '',
          status: e['status'] ?? 'Online',
          avatarPreset: e['avatarPreset'] ?? 0,
          avatarTint: e['avatarTint'] ?? 0,
          frameStyle: e['frameStyle'] ?? 0,
          activeBadge: e['activeBadge'] ?? '',
          isOrigin: e['isOrigin'] == true,
          isChannel: e['isChannel'] == true,
        );
      }
    }
    return null;
  }
}

