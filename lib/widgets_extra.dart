import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'models.dart';
import 'services.dart';
import 'stickers_rewards.dart';

class DaskayColorWheel extends StatelessWidget {
  final Color current;
  final ValueChanged<Color> onChanged;
  final double size;

  const DaskayColorWheel({super.key, required this.current, required this.onChanged, this.size = 156});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onPanUpdate: (d) => _pick(d.localPosition),
      onTapDown: (d) => _pick(d.localPosition),
      child: SizedBox(
        width: size,
        height: size,
        child: CustomPaint(painter: _ColorWheelPainter(current)),
      ),
    );
  }

  void _pick(Offset pos) {
    final c = Offset(size / 2, size / 2);
    final dx = pos.dx - c.dx;
    final dy = pos.dy - c.dy;
    final dist = sqrt(dx * dx + dy * dy).clamp(0.0, size / 2);
    final angle = (atan2(dy, dx) * 180 / pi + 360) % 360;
    final sat = (dist / (size / 2)).clamp(0.15, 1.0);
    onChanged(HSVColor.fromAHSV(1.0, angle, sat, 1.0).toColor());
  }
}

class _ColorWheelPainter extends CustomPainter {
  final Color current;
  _ColorWheelPainter(this.current);
  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2;
    const sweep = SweepGradient(colors: [
      Color(0xFFFF0000), Color(0xFFFFFF00), Color(0xFF00FF00),
      Color(0xFF00FFFF), Color(0xFF0000FF), Color(0xFFFF00FF), Color(0xFFFF0000),
    ]);
    canvas.drawCircle(c, r, Paint()..shader = sweep.createShader(Rect.fromCircle(center: c, radius: r)));
    canvas.drawCircle(c, r, Paint()..shader = RadialGradient(colors: [Colors.white, Colors.white.withValues(alpha: 0)]).createShader(Rect.fromCircle(center: c, radius: r)));
    canvas.drawCircle(c, r * 0.24, Paint()..color = current);
    canvas.drawCircle(c, r * 0.24, Paint()..color = Colors.white..style = PaintingStyle.stroke..strokeWidth = 2);
  }
  @override
  bool shouldRepaint(covariant _ColorWheelPainter old) => old.current != current;
}

void showStrictPrivacyPolicyDialog(BuildContext context, {required bool isRu, required Color accent}) {
  int tab = 0;
  showDialog(
    context: context,
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => AlertDialog(
        backgroundColor: const Color(0xFF141322),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: BorderSide(color: accent.withValues(alpha: 0.45))),
        title: Text(isRu ? 'Правила и Конфиденциальность 16+' : 'Rules & Privacy Policy 16+', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
        content: SizedBox(
          width: double.maxFinite,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  Expanded(child: DaskayButton(accent: accent, primary: tab == 0, padding: const EdgeInsets.symmetric(vertical: 6), onTap: () => setLocal(() => tab = 0), child: Center(child: Text(isRu ? 'Свод' : 'Summary', style: const TextStyle(fontSize: 11))))),
                  const SizedBox(width: 4),
                  Expanded(child: DaskayButton(accent: accent, primary: tab == 1, padding: const EdgeInsets.symmetric(vertical: 6), onTap: () => setLocal(() => tab = 1), child: Center(child: Text(isRu ? 'Сообщество' : 'Community', style: const TextStyle(fontSize: 11))))),
                  const SizedBox(width: 4),
                  Expanded(child: DaskayButton(accent: accent, primary: tab == 2, padding: const EdgeInsets.symmetric(vertical: 6), onTap: () => setLocal(() => tab = 2), child: Center(child: Text(isRu ? 'Данные' : 'Privacy', style: const TextStyle(fontSize: 11))))),
                ],
              ),
              const SizedBox(height: 12),
              Flexible(
                child: SingleChildScrollView(
                  child: Text(
                    tab == 0
                        ? (isRu
                            ? 'МИНИ-СВОД ПРАВИЛ DASKAY:\n'
                              '1. Вход строго с 16 лет.\n'
                              '2. Уважайте собеседников в чатах, группах и Мировом эфире.\n'
                              '3. Запрещены любые угрозы, шантаж, травля и манипуляции.\n'
                              '4. Запрещён контент 18+, насилие и запрещённые вещества.\n'
                              '5. Вы несёте личную ответственность за публикации в своих каналах.'
                            : 'DASKAY MINI RULEBOOK:\n1. Age 16+ only.\n2. Respect others in chats and live stages.\n3. Zero tolerance for threats, blackmail or harassment.\n4. No 18+, violence or illegal content.\n5. Channel owners are responsible for their posts.')
                        : (tab == 1
                            ? (isRu
                                ? 'ПРАВИЛА СООБЩЕСТВА (16+):\n'
                                  'Категорически запрещены психологическое давление, эмоциональный шантаж, угрозы суицидом или самоповреждением, кибербуллинг, публикация личных данных без согласия, спам и мошенничество. При нарушении аккаунт блокируется навсегда. Экстренная помощь в РФ: 8-800-2000-122 / 112.'
                                : 'COMMUNITY GUIDELINES (16+):\nEmotional blackmail, suicide/self-harm threats, doxxing, spam and illegal content result in permanent ban.')
                            : (isRu
                                ? 'ПОЛИТИКА КОНФИДЕНЦИАЛЬНОСТИ (152-ФЗ РФ):\n'
                                  'Ваши переписки, заметки, стикеры и PIN-код хранятся локально на устройстве. Отпечаток пальца и Face ID обрабатываются исключительно защищённым модулем телефона и никуда не передаются. Почта поддержки: daskay.global@mail.ru • Канал: @DaskayGlobal.'
                                : 'PRIVACY POLICY:\nChats, notes and PIN are stored locally on your device. Biometrics never leave your hardware. Support: daskay.global@mail.ru • @DaskayGlobal.')),
                    style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.45),
                  ),
                ),
              ),
            ],
          ),
        ),
        actions: [
          DaskayButton(accent: accent, padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8), onTap: () => Navigator.pop(ctx), child: Text(isRu ? 'Понятно' : 'Got it', style: const TextStyle(fontSize: 12))),
        ],
      ),
    ),
  );
}

void openDaskBrowser(BuildContext context, {String initialUrl = 'ya.ru', required Color accent, required bool isRu}) {
  final urlCtrl = TextEditingController(text: initialUrl);
  bool shieldMode = false;
  double progress = 0.0;
  late WebViewController webCtrl;

  String formatUrl(String raw) {
    var u = raw.trim();
    if (!u.startsWith('http')) {
      u = u.contains('.') ? 'https://$u' : Uri.https('ya.ru', '/search/', {'text': u}).toString();
    }
    if (shieldMode && !u.contains('translate.goog')) {
      final host = Uri.tryParse(u)?.host.replaceAll('.', '-') ?? '';
      if (host.isNotEmpty) {
        return Uri.https('$host.translate.goog', '/', {'_x_tr_sl': 'auto', '_x_tr_tl': isRu ? 'ru' : 'en'}).toString();
      }
    }
    return u;
  }

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF0C0B16),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) {
        webCtrl = WebViewController()
          ..setJavaScriptMode(JavaScriptMode.unrestricted)
          ..setUserAgent('Mozilla/5.0 (Linux; Android 14; Pixel 8 Pro) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/131.0.0.0 Mobile Safari/537.36')
          ..setNavigationDelegate(NavigationDelegate(
            onProgress: (p) {
              if (ctx.mounted) setLocal(() => progress = p / 100.0);
            },
          ))
          ..loadRequest(Uri.parse(formatUrl(urlCtrl.text)));

        return SizedBox(
          height: MediaQuery.of(ctx).size.height * 0.9,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
                child: Row(
                  children: [
                    IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white70, size: 17), onPressed: () => webCtrl.goBack()),
                    IconButton(icon: const Icon(Icons.refresh_rounded, color: Colors.white70, size: 19), onPressed: () => webCtrl.reload()),
                    Expanded(
                      child: TextField(
                        controller: urlCtrl,
                        style: const TextStyle(color: Colors.white, fontSize: 12),
                        decoration: InputDecoration(
                          isDense: true,
                          filled: true,
                          fillColor: Colors.white.withValues(alpha: 0.08),
                          border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
                        ),
                        onSubmitted: (v) => webCtrl.loadRequest(Uri.parse(formatUrl(v))),
                      ),
                    ),
                    const SizedBox(width: 6),
                    DaskayButton(
                      accent: accent,
                      primary: shieldMode,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      onTap: () {
                        setLocal(() => shieldMode = !shieldMode);
                        webCtrl.loadRequest(Uri.parse(formatUrl(urlCtrl.text)));
                      },
                      child: Text(shieldMode ? 'Shield ON' : 'Shield', style: const TextStyle(fontSize: 10)),
                    ),
                    IconButton(
                      icon: const Icon(Icons.open_in_new_rounded, color: Colors.white70, size: 18),
                      onPressed: () => launchUrl(Uri.parse(formatUrl(urlCtrl.text)), mode: LaunchMode.externalApplication),
                    ),
                    IconButton(icon: const Icon(Icons.close_rounded, color: Colors.white70, size: 20), onPressed: () => Navigator.pop(ctx)),
                  ],
                ),
              ),
              if (progress > 0 && progress < 1.0)
                LinearProgressIndicator(value: progress, color: accent, backgroundColor: Colors.transparent, minHeight: 2),
              Expanded(child: WebViewWidget(controller: webCtrl)),
            ],
          ),
        );
      },
    ),
  );
}

class _DrawStroke {
  final List<Offset> points;
  final Color color;
  final double width;
  _DrawStroke(this.points, this.color, this.width);
}

class _AirWritePainter extends CustomPainter {
  final List<_DrawStroke> strokes;
  _AirWritePainter(this.strokes);
  @override
  void paint(Canvas canvas, Size size) {
    for (final s in strokes) {
      if (s.points.length < 2) continue;
      final path = Path()..moveTo(s.points.first.dx, s.points.first.dy);
      for (int i = 1; i < s.points.length; i++) {
        path.lineTo(s.points[i].dx, s.points[i].dy);
      }
      canvas.drawPath(path, Paint()..color = s.color.withValues(alpha: 0.4)..style = PaintingStyle.stroke..strokeWidth = s.width + 6..strokeCap = StrokeCap.round..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      canvas.drawPath(path, Paint()..color = s.color..style = PaintingStyle.stroke..strokeWidth = s.width..strokeCap = StrokeCap.round..strokeJoin = StrokeJoin.round);
    }
  }
  @override
  bool shouldRepaint(covariant _AirWritePainter old) => true;
}

void openHandwriteCanvasSheet({
  required BuildContext context,
  required Color accent,
  required bool isRu,
  required Function(String recognizedText, String? imagePath) onSendResult,
}) {
  final strokes = <_DrawStroke>[];
  double brushWidth = 4.5;
  bool rainbowPerLetter = true;
  Color activeColor = accent;
  int colorStep = 0;
  final canvasKey = GlobalKey();
  const palette = [Color(0xFF9B6BFF), Color(0xFF34D399), Color(0xFF38BDF8), Color(0xFFF472B6), Color(0xFFFBBF24), Colors.white];

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF0E0D1A),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(isRu ? 'Нарисуй свой текст' : 'Draw Your Text', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                Row(
                  children: [
                    IconButton(icon: const Icon(Icons.undo_rounded, color: Colors.white70), onPressed: () => setLocal(() { if (strokes.isNotEmpty) strokes.removeLast(); })),
                    IconButton(icon: const Icon(Icons.delete_outline_rounded, color: Colors.redAccent), onPressed: () => setLocal(() => strokes.clear())),
                  ],
                ),
              ],
            ),
            Row(
              children: [
                ...palette.map((c) => GestureDetector(
                  onTap: () => setLocal(() { rainbowPerLetter = false; activeColor = c; }),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: c, border: Border.all(color: !rainbowPerLetter && activeColor == c ? Colors.white : Colors.transparent, width: 2)),
                  ),
                )),
                DaskayButton(
                  accent: accent,
                  primary: rainbowPerLetter,
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                  onTap: () => setLocal(() => rainbowPerLetter = !rainbowPerLetter),
                  child: Text(isRu ? 'Разноцветные' : 'Multi-color', style: const TextStyle(fontSize: 10)),
                ),
              ],
            ),
            Slider(value: brushWidth, min: 2.0, max: 12.0, activeColor: accent, onChanged: (v) => setLocal(() => brushWidth = v)),
            RepaintBoundary(
              key: canvasKey,
              child: GestureDetector(
                onPanStart: (d) => setLocal(() {
                  final col = rainbowPerLetter ? palette[(colorStep++) % palette.length] : activeColor;
                  strokes.add(_DrawStroke([d.localPosition], col, brushWidth));
                }),
                onPanUpdate: (d) => setLocal(() => strokes.last.points.add(d.localPosition)),
                child: Container(
                  height: 200,
                  width: double.infinity,
                  decoration: BoxDecoration(color: const Color(0xFF141324), borderRadius: BorderRadius.circular(20), border: Border.all(color: accent.withValues(alpha: 0.4))),
                  child: CustomPaint(painter: _AirWritePainter(strokes)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: DaskayButton(
                accent: accent,
                onTap: () async {
                  if (strokes.isEmpty) return;
                  final boundary = canvasKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
                  String? savedPath;
                  String recognized = '';
                  if (boundary != null) {
                    final img = await boundary.toImage(pixelRatio: 2.0);
                    final byteData = await img.toByteData(format: ui.ImageByteFormat.png);
                    if (byteData != null) {
                      final dir = await getTemporaryDirectory();
                      final f = File('${dir.path}/airwrite_${DateTime.now().millisecondsSinceEpoch}.png');
                      await f.writeAsBytes(byteData.buffer.asUint8List());
                      savedPath = f.path;
                      final rec = TextRecognizer();
                      final res = await rec.processImage(InputImage.fromFilePath(f.path));
                      await rec.close();
                      recognized = res.text.trim();
                    }
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                  onSendResult(recognized, savedPath);
                },
                child: Center(child: Text(isRu ? 'Распознать и отправить' : 'Recognize & Send')),
              ),
            ),
          ],
        ),
      ),
    ),
  );
}
void openStickerStudioSheet({
  required BuildContext context,
  required Color accent,
  required bool isRu,
  required List<String> customStickerPaths,
  required ValueChanged<String> onAddCustomSticker,
  required Function(String payload, bool isLiveEmoji) onSelectItem,
}) {
  int packTab = 0;
  final packs = ['Daskay Crew', 'Кай и Луна', 'Ночной Токио', isRu ? 'Мои стикеры' : 'My Stickers', isRu ? 'Живые эмодзи' : 'Live Symbols'];

  showModalBottomSheet(
    context: context,
    backgroundColor: const Color(0xFF0E0D1B),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: List.generate(packs.length, (i) => Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: DaskayButton(
                    accent: accent,
                    primary: packTab == i,
                    padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
                    onTap: () => setLocal(() => packTab = i),
                    child: Text(packs[i], style: const TextStyle(fontSize: 11)),
                  ),
                )),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              height: 210,
              child: packTab < 3
                  ? GridView.count(
                      crossAxisCount: 4,
                      mainAxisSpacing: 8,
                      crossAxisSpacing: 8,
                      children: daskayBuiltInStickers
                          .where((s) => s.pack == packs[packTab])
                          .map((s) => GestureDetector(
                                onTap: () {
                                  Navigator.pop(ctx);
                                  onSelectItem(s.id, false);
                                },
                                child: Column(
                                  children: [
                                    Expanded(child: DaskayStickerArt(stickerId: s.id, size: 64)),
                                    Text(s.title, style: const TextStyle(color: Colors.white60, fontSize: 10)),
                                  ],
                                ),
                              ))
                          .toList(),
                    )
                  : (packTab == 3
                      ? GridView.count(
                          crossAxisCount: 4,
                          mainAxisSpacing: 8,
                          crossAxisSpacing: 8,
                          children: [
                            GestureDetector(
                              onTap: () async {
                                final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
                                if (picked != null) {
                                  onAddCustomSticker(picked.path);
                                  setLocal(() {});
                                }
                              },
                              child: Container(
                                decoration: BoxDecoration(color: accent.withValues(alpha: 0.16), borderRadius: BorderRadius.circular(18), border: Border.all(color: accent)),
                                child: const Column(
                                  mainAxisAlignment: MainAxisAlignment.center,
                                  children: [
                                    Icon(Icons.add_photo_alternate_rounded, color: Colors.white, size: 26),
                                    SizedBox(height: 4),
                                    Text('Создать', style: TextStyle(color: Colors.white, fontSize: 10)),
                                  ],
                                ),
                              ),
                            ),
                            ...customStickerPaths.map((p) => GestureDetector(
                                  onTap: () {
                                    Navigator.pop(ctx);
                                    onSelectItem('file:$p', false);
                                  },
                                  child: DaskayStickerArt(stickerId: 'file:$p', size: 68),
                                )),
                          ],
                        )
                      : GridView.count(
                          crossAxisCount: 4,
                          children: ['flame', 'heart', 'star', 'crystal'].map((sym) => GestureDetector(
                                onTap: () {
                                  Navigator.pop(ctx);
                                  onSelectItem(sym, true);
                                },
                                child: Center(child: DaskayLiveSymbol(symbolType: sym, color: sym == 'flame' ? Colors.white : accent, size: 42)),
                              )).toList(),
                        )),
            ),
          ],
        ),
      ),
    ),
  );
}
class DaskayAuthScreen extends StatefulWidget {
  final Color accent;
  final bool isRu;
  final Function({
    required String name,
    required String tag,
    required String bio,
    required String pin,
    required int avatarPreset,
    required int avatarTint,
    required bool isRuLang,
    String? loadedBadge,
    String? loadedTrack,
    bool loadedOrigin,
  }) onAuthenticated;

  const DaskayAuthScreen({super.key, required this.accent, required this.isRu, required this.onAuthenticated});

  @override
  State<DaskayAuthScreen> createState() => _DaskayAuthScreenState();
}

class _DaskayAuthScreenState extends State<DaskayAuthScreen> {
  bool _loginMode = false;
  bool _isRu = true;
  bool _accepted16Plus = false;
  bool _busy = false;
  String _error = '';
  int _preset = 0;

  final _nameCtrl = TextEditingController();
  final _tagCtrl = TextEditingController();
  final _bioCtrl = TextEditingController();
  final _pinCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    _isRu = widget.isRu;
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _tagCtrl.dispose();
    _bioCtrl.dispose();
    _pinCtrl.dispose();
    super.dispose();
  }

  Future<void> _signInWithGoogleNative() async {
    if (!_accepted16Plus) {
      setState(() => _error = _isRu ? 'Подтвердите возраст 16+ и Правила' : 'Confirm 16+ & Rules');
      return;
    }
    setState(() => _busy = true);
    try {
      await GoogleSignIn.instance.initialize();
      final acc = await GoogleSignIn.instance.authenticate();
      final emailPrefix = acc.email.split('@').first;
      final tag = DaskayServices.cleanTag(emailPrefix);
      final name = (acc.displayName ?? '').trim().isNotEmpty ? acc.displayName! : emailPrefix;
      widget.onAuthenticated(name: name, tag: tag, bio: 'Google Account', pin: '', avatarPreset: 0, avatarTint: 1, isRuLang: _isRu);
      return;
    } catch (_) {}
    if (!mounted) return;
    setState(() {
      _busy = false;
      _error = _isRu ? 'Выберите профиль через @username или VK ID ниже' : 'Use @username or VK ID below';
    });
  }

  void _openVkIdSheet() {
    if (!_accepted16Plus) {
      setState(() => _error = _isRu ? 'Подтвердите возраст 16+ и Правила' : 'Confirm 16+ & Rules');
      return;
    }
    final vkCtrl = TextEditingController();
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF141322),
        title: const Text('VK ID Connect', style: TextStyle(color: Colors.white, fontSize: 16)),
        content: TextField(
          controller: vkCtrl,
          style: const TextStyle(color: Colors.white),
          decoration: InputDecoration(hintText: _isRu ? 'Ваш короткий адрес VK (например durov)' : 'Your VK shortname', hintStyle: const TextStyle(color: Colors.white38)),
        ),
        actions: [
          DaskayButton(
            accent: const Color(0xFF0077FF),
            onTap: () {
              final raw = vkCtrl.text.trim().isEmpty ? 'vk_user' : vkCtrl.text.trim();
              final tag = DaskayServices.cleanTag(raw);
              Navigator.pop(ctx);
              widget.onAuthenticated(name: raw, tag: tag, bio: 'VK ID', pin: '', avatarPreset: 2, avatarTint: 1, isRuLang: _isRu);
            },
            child: Text(_isRu ? 'Войти через VK ID' : 'Continue with VK ID'),
          ),
        ],
      ),
    );
  }

  Future<void> _submitLocal() async {
    if (!_accepted16Plus) {
      setState(() => _error = _isRu ? 'Подтвердите возраст 16+ и Правила' : 'Confirm 16+ & Rules');
      return;
    }
    final rawTag = _tagCtrl.text.trim();
    if (rawTag.isEmpty) {
      setState(() => _error = _isRu ? 'Введите уникальный @username' : 'Enter @username');
      return;
    }
    final tag = DaskayServices.cleanTag(rawTag);
    final pin = _pinCtrl.text.trim();
    setState(() => _busy = true);

    if (_loginMode) {
      final found = await DaskayServices.findUserByTag(tag);
      if (found != null) {
        widget.onAuthenticated(name: found.name, tag: found.tag, bio: found.bio, pin: pin, avatarPreset: found.avatarPreset, avatarTint: found.avatarTint, isRuLang: _isRu, loadedBadge: found.activeBadge, loadedOrigin: found.isOrigin);
        return;
      }
    }

    final name = _nameCtrl.text.trim().isEmpty ? tag.substring(1) : _nameCtrl.text.trim();
    final card = DaskayUserCard(tag: tag, name: name, bio: _bioCtrl.text.trim(), avatarPreset: _preset, avatarTint: 0);
    await DaskayServices.registerOrLoginUser(card: card, secretKey: pin, visibleInSearch: true);
    widget.onAuthenticated(name: name, tag: tag, bio: _bioCtrl.text.trim(), pin: pin, avatarPreset: _preset, avatarTint: 0, isRuLang: _isRu);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0912),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 14, 20, 28),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Daskay Global', style: TextStyle(color: widget.accent, fontWeight: FontWeight.bold, fontSize: 16)),
                DaskayButton(
                  accent: widget.accent,
                  primary: false,
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  onTap: () => setState(() => _isRu = !_isRu),
                  child: Text(_isRu ? 'Язык: RU' : 'Lang: EN', style: const TextStyle(fontSize: 11)),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(_loginMode ? (_isRu ? 'С возвращением' : 'Welcome Back') : (_isRu ? 'Создать профиль' : 'Create Profile'), style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 12),
            if (!_loginMode) ...[
              Center(child: DaskayMascotAvatar(presetIndex: _preset, tintIndex: 0, frameStyle: 2, radius: 40, accent: widget.accent)),
              const SizedBox(height: 10),
              SizedBox(
                height: 34,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: 8,
                  itemBuilder: (ctx, i) => Padding(
                    padding: const EdgeInsets.only(right: 6),
                    child: DaskayButton(
                      accent: widget.accent,
                      primary: _preset == i,
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      onTap: () => setState(() => _preset = i),
                      child: Text(daskayAvatarPatternNames[i], style: const TextStyle(fontSize: 10)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 10),
              TextField(controller: _nameCtrl, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: _isRu ? 'Ваше имя' : 'Your Name', labelStyle: const TextStyle(color: Colors.white60))),
              const SizedBox(height: 6),
            ],
            TextField(controller: _tagCtrl, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: '@username', labelStyle: TextStyle(color: Colors.white60))),
            if (!_loginMode) ...[
              const SizedBox(height: 6),
              TextField(controller: _bioCtrl, maxLength: 120, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: _isRu ? 'Описание профиля (до 120 символов)' : 'Bio (max 120 chars)', labelStyle: const TextStyle(color: Colors.white60))),
            ],
            const SizedBox(height: 6),
            TextField(controller: _pinCtrl, obscureText: true, keyboardType: TextInputType.number, maxLength: 4, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: _isRu ? 'PIN-код (4 цифры, по желанию)' : 'PIN (4 digits, optional)', labelStyle: const TextStyle(color: Colors.white60))),
            Row(
              children: [
                Switch(value: _accepted16Plus, activeThumbColor: widget.accent, onChanged: (v) => setState(() => _accepted16Plus = v)),
                Expanded(
                  child: GestureDetector(
                    onTap: () => showStrictPrivacyPolicyDialog(context, isRu: _isRu, accent: widget.accent),
                    child: Text(_isRu ? 'Мне 16+ лет, принимаю Правила и Политику' : 'I am 16+, accept Rules & Privacy', style: TextStyle(color: widget.accent, fontSize: 12, decoration: TextDecoration.underline)),
                  ),
                ),
              ],
            ),
            if (_error.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 6), child: Text(_error, style: const TextStyle(color: Colors.redAccent, fontSize: 12))),
            const SizedBox(height: 12),
            DaskayButton(
              accent: widget.accent,
              onTap: _busy ? null : _submitLocal,
              child: Center(child: Text(_busy ? '...' : (_loginMode ? (_isRu ? 'Войти в аккаунт' : 'Sign In') : (_isRu ? 'Создать и войти' : 'Create & Enter')))),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(child: DaskayButton(accent: widget.accent, primary: false, onTap: _signInWithGoogleNative, child: const Center(child: Text('Google', style: TextStyle(fontSize: 12))))),
                const SizedBox(width: 8),
                Expanded(child: DaskayButton(accent: const Color(0xFF0077FF), primary: false, onTap: _openVkIdSheet, child: const Center(child: Text('VK ID', style: TextStyle(fontSize: 12))))),
              ],
            ),
            Center(
              child: TextButton(
                onPressed: () => setState(() { _loginMode = !_loginMode; _error = ''; }),
                child: Text(
                  _loginMode
                      ? (_isRu ? 'Нет аккаунта? Регистрация' : 'No account? Register')
                      : (_isRu ? 'Уже есть аккаунт' : 'Already have an account'),
                  style: TextStyle(color: widget.accent, fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
