import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:google_mlkit_text_recognition/google_mlkit_text_recognition.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:path_provider/path_provider.dart';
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
  showDialog(
    context: context,
    builder: (ctx) => AlertDialog(
      backgroundColor: const Color(0xFF141322),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24), side: BorderSide(color: accent.withValues(alpha: 0.4))),
      title: Text(isRu ? 'Политика и Жёсткие правила 16+' : 'Privacy & Strict Rules 16+', style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
      content: SingleChildScrollView(
        child: Text(
          isRu
              ? '1. ВОЗРАСТНОЕ ОГРАНИЧЕНИЕ 16+: Приложение предназначено строго для лиц старше 16 лет.\n\n'
                '2. НУЛЕВАЯ ТЕРПИМОСТЬ К УГРОЗАМ И ШАНТАЖУ: Категорически запрещены любые формы психологического давления, эмоционального шантажа, угроз суицидом или самоповреждением («сделай это, иначе я причиню себе вред»), кибербуллинг, контент 18+, пропаганда насилия, наркотиков и экстремизма.\n\n'
                '3. ОТВЕТСТВЕННОСТЬ И БЛОКИРОВКА: Пользователь несёт полную личную ответственность за отправляемые сообщения, фото, видеокружки и аудио. При нарушении правил аккаунт блокируется навсегда без восстановления. Экстренная помощь в РФ: 8-800-2000-122 / 112.\n\n'
                '4. КОНФИДЕНЦИАЛЬНОСТЬ (152-ФЗ РФ): Переписка, заметки и PIN-код хранятся локально на устройстве. Биометрия обрабатывается только чипом безопасности телефона. Поддержка: daskay.global@mail.ru / @DaskayGlobal.'
              : '1. AGE RESTRICTION 16+: Strictly for users aged 16 and older.\n\n'
                '2. ZERO TOLERANCE FOR THREATS & BLACKMAIL: Emotional blackmail, suicide/self-harm threats ("do this or I hurt myself"), harassment, 18+ content, violence, drugs, and illegal materials are strictly forbidden.\n\n'
                '3. LIABILITY & BAN: Users bear sole responsibility for their content. Violations result in permanent account termination.\n\n'
                '4. PRIVACY: Messages and PIN are stored locally on your device. Contact: daskay.global@mail.ru / @DaskayGlobal.',
          style: const TextStyle(color: Colors.white70, fontSize: 12, height: 1.45),
        ),
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(isRu ? 'Понятно' : 'Understood', style: TextStyle(color: accent))),
      ],
    ),
  );
}

void openDaskBrowser(BuildContext context, {String initialUrl = 'ya.ru', required Color accent, required bool isRu}) {
  final urlCtrl = TextEditingController(text: initialUrl);
  bool shieldMode = false;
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

  webCtrl = WebViewController()
    ..setJavaScriptMode(JavaScriptMode.unrestricted)
    ..loadRequest(Uri.parse(formatUrl(initialUrl)));

  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: const Color(0xFF0D0C17),
    shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(26))),
    builder: (ctx) => StatefulBuilder(
      builder: (ctx, setLocal) => SizedBox(
        height: MediaQuery.of(ctx).size.height * 0.88,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 12, 6),
              child: Row(
                children: [
                  IconButton(icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white70, size: 18), onPressed: () => webCtrl.goBack()),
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
                  GestureDetector(
                    onTap: () {
                      setLocal(() => shieldMode = !shieldMode);
                      webCtrl.loadRequest(Uri.parse(formatUrl(urlCtrl.text)));
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                      decoration: BoxDecoration(color: shieldMode ? accent : Colors.white10, borderRadius: BorderRadius.circular(12)),
                      child: Text(shieldMode ? 'Shield ON' : 'Shield', style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                    ),
                  ),
                  IconButton(icon: const Icon(Icons.close_rounded, color: Colors.white70), onPressed: () => Navigator.pop(ctx)),
                ],
              ),
            ),
            Expanded(child: WebViewWidget(controller: webCtrl)),
          ],
        ),
      ),
    ),
  );
}
class _DrawStroke {
  final List<Offset> points;
  final Color color;
  final double width;
  final bool neon;
  _DrawStroke(this.points, this.color, this.width, this.neon);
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
      if (s.neon) {
        canvas.drawPath(path, Paint()..color = s.color.withValues(alpha: 0.4)..style = PaintingStyle.stroke..strokeWidth = s.width + 6..strokeCap = StrokeCap.round..maskFilter = const MaskFilter.blur(BlurStyle.normal, 6));
      }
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
  bool neonGlow = true;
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
                Text(isRu ? 'Нарисуй свой текст ◈' : 'Draw Your Text ◈', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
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
                  onTap: () => setLocal(() {
                    rainbowPerLetter = false;
                    activeColor = c;
                  }),
                  child: Container(
                    margin: const EdgeInsets.only(right: 8),
                    width: 24,
                    height: 24,
                    decoration: BoxDecoration(shape: BoxShape.circle, color: c, border: Border.all(color: !rainbowPerLetter && activeColor == c ? Colors.white : Colors.transparent, width: 2)),
                  ),
                )),
                ChoiceChip(
                  label: Text(isRu ? 'Разноцветные буквы' : 'Multi-color', style: const TextStyle(fontSize: 10)),
                  selected: rainbowPerLetter,
                  onSelected: (v) => setLocal(() => rainbowPerLetter = v),
                ),
              ],
            ),
            Slider(value: brushWidth, min: 2.0, max: 12.0, activeColor: accent, onChanged: (v) => setLocal(() => brushWidth = v)),
            RepaintBoundary(
              key: canvasKey,
              child: GestureDetector(
                onPanStart: (d) => setLocal(() {
                  final col = rainbowPerLetter ? palette[(colorStep++) % palette.length] : activeColor;
                  strokes.add(_DrawStroke([d.localPosition], col, brushWidth, neonGlow));
                }),
                onPanUpdate: (d) => setLocal(() => strokes.last.points.add(d.localPosition)),
                child: Container(
                  height: 210,
                  width: double.infinity,
                  decoration: BoxDecoration(color: const Color(0xFF141324), borderRadius: BorderRadius.circular(20), border: Border.all(color: accent.withValues(alpha: 0.4))),
                  child: CustomPaint(painter: _AirWritePainter(strokes)),
                ),
              ),
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: accent),
                onPressed: () async {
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
                child: Text(isRu ? 'Распознать и отправить ✦' : 'Recognize & Send ✦'),
              ),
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

  const DaskayAuthScreen({
    super.key,
    required this.accent,
    required this.isRu,
    required this.onAuthenticated,
  });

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
  int _tint = 0;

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

  Future<void> _signInGoogle() async {
    if (!_accepted16Plus) {
      setState(() => _error = _isRu ? 'Подтвердите возраст 16+ и Правила ✦' : 'Confirm 16+ & Rules ✦');
      return;
    }
    setState(() {
      _busy = true;
      _error = '';
    });
    try {
      final acc = await GoogleSignIn().signIn();
      if (acc != null) {
        final clean = DaskayServices.cleanTag(acc.email.split('@').first);
        widget.onAuthenticated(
          name: acc.displayName ?? 'Daskay User',
          tag: clean,
          bio: 'Google Connected ✦',
          pin: _pinCtrl.text.trim(),
          avatarPreset: _preset,
          avatarTint: _tint,
          isRuLang: _isRu,
        );
        return;
      }
    } catch (_) {}
    if (mounted) {
      setState(() {
        _busy = false;
        _error = _isRu ? 'Google вход отменён — можно войти по @username' : 'Google sign-in unavailable — use @username';
      });
    }
  }

  Future<void> _submitLocal() async {
    if (!_accepted16Plus) {
      setState(() => _error = _isRu ? 'Подтвердите возраст 16+ и Правила ✦' : 'Confirm 16+ & Rules ✦');
      return;
    }
    final rawTag = _tagCtrl.text.trim();
    if (rawTag.isEmpty) {
      setState(() => _error = _isRu ? 'Введите уникальный @username' : 'Enter @username');
      return;
    }
    final tag = DaskayServices.cleanTag(rawTag);
    final pin = _pinCtrl.text.trim().isEmpty ? '0000' : _pinCtrl.text.trim();

    setState(() {
      _busy = true;
      _error = '';
    });

    if (_loginMode) {
      final found = await DaskayServices.findUserByTag(tag);
      if (found != null) {
        widget.onAuthenticated(
          name: found.name,
          tag: found.tag,
          bio: found.bio,
          pin: pin == '0000' ? '' : pin,
          avatarPreset: found.avatarPreset,
          avatarTint: found.avatarTint,
          isRuLang: _isRu,
          loadedBadge: found.activeBadge,
          loadedTrack: found.pinnedTrackTitle,
          loadedOrigin: found.isOrigin,
        );
        return;
      }
    }

    final name = _nameCtrl.text.trim().isEmpty ? tag.substring(1) : _nameCtrl.text.trim();
    final card = DaskayUserCard(tag: tag, name: name, bio: _bioCtrl.text.trim(), avatarPreset: _preset, avatarTint: _tint);
    await DaskayServices.registerOrLoginUser(card: card, secretKey: pin, visibleInSearch: true);

    widget.onAuthenticated(
      name: name,
      tag: tag,
      bio: _bioCtrl.text.trim(),
      pin: pin == '0000' ? '' : pin,
      avatarPreset: _preset,
      avatarTint: _tint,
      isRuLang: _isRu,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0912),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 30),
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text('Daskay • Global', style: TextStyle(color: widget.accent, fontWeight: FontWeight.bold, fontSize: 16)),
                ChoiceChip(
                  label: Text(_isRu ? 'RU ✦' : 'EN ✦', style: const TextStyle(fontSize: 11)),
                  selected: true,
                  onSelected: (_) => setState(() => _isRu = !_isRu),
                ),
              ],
            ),
            const SizedBox(height: 12),
            Text(
              _loginMode
                  ? (_isRu ? 'С возвращением ✦' : 'Welcome Back ✦')
                  : (_isRu ? 'Создать профиль Daskay' : 'Create Daskay Profile'),
              style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 14),
            if (!_loginMode) ...[
              Center(
                child: DaskayMascotAvatar(presetIndex: _preset, tintIndex: _tint, frameStyle: 2, radius: 42, accent: widget.accent),
              ),
              const SizedBox(height: 10),
              SizedBox(
                height: 36,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: 8,
                  itemBuilder: (_, i) => GestureDetector(
                    onTap: () => setState(() => _preset = i),
                    child: Container(
                      margin: const EdgeInsets.only(right: 6),
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                      decoration: BoxDecoration(
                        color: _preset == i ? widget.accent.withValues(alpha: 0.3) : Colors.white10,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: _preset == i ? widget.accent : Colors.white12),
                      ),
                      child: Text(daskayAvatarPatternNames[i], style: const TextStyle(color: Colors.white, fontSize: 11)),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _nameCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(labelText: _isRu ? 'Ваше имя' : 'Your Name', labelStyle: const TextStyle(color: Colors.white60)),
              ),
              const SizedBox(height: 8),
            ],
            TextField(
              controller: _tagCtrl,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(labelText: '@username', labelStyle: const TextStyle(color: Colors.white60)),
            ),
            if (!_loginMode) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _bioCtrl,
                style: const TextStyle(color: Colors.white),
                decoration: InputDecoration(labelText: _isRu ? 'Описание профиля (Bio)' : 'Profile Bio', labelStyle: const TextStyle(color: Colors.white60)),
              ),
            ],
            const SizedBox(height: 8),
            TextField(
              controller: _pinCtrl,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 4,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(labelText: _isRu ? 'Секретный PIN (4 цифры, по желанию)' : 'Secret PIN (optional)', labelStyle: const TextStyle(color: Colors.white60)),
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                DaskayLiquidSwitch(value: _accepted16Plus, accent: widget.accent, onChanged: (v) => setState(() => _accepted16Plus = v)),
                const SizedBox(width: 10),
                Expanded(
                  child: GestureDetector(
                    onTap: () => showStrictPrivacyPolicyDialog(context, isRu: _isRu, accent: widget.accent),
                    child: Text(
                      _isRu ? 'Мне 16+ лет, принимаю Политику и Правила ✦' : 'I am 16+, accept Privacy & Rules ✦',
                      style: TextStyle(color: widget.accent, fontSize: 12, decoration: TextDecoration.underline),
                    ),
                  ),
                ),
              ],
            ),
            if (_error.isNotEmpty) ...[
              const SizedBox(height: 8),
              Text(_error, style: const TextStyle(color: Colors.redAccent, fontSize: 12)),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: FilledButton(
                style: FilledButton.styleFrom(backgroundColor: widget.accent),
                onPressed: _busy ? null : _submitLocal,
                child: Text(_busy ? '...' : (_loginMode ? (_isRu ? 'Войти в аккаунт ✦' : 'Sign In ✦') : (_isRu ? 'Создать и войти ✦' : 'Create & Enter ✦'))),
              ),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white24)),
                    onPressed: _busy ? null : _signInGoogle,
                    child: const Text('Google ✦', style: TextStyle(fontSize: 12)),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white24)),
                    onPressed: () {
                      if (!_accepted16Plus) {
                        setState(() => _error = _isRu ? 'Подтвердите 16+ и Правила ✦' : 'Confirm 16+ & Rules ✦');
                        return;
                      }
                      openDaskBrowser(context, initialUrl: 'vk.com', accent: widget.accent, isRu: _isRu);
                    },
                    child: const Text('VK ID ✦', style: TextStyle(fontSize: 12)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Center(
              child: TextButton(
                onPressed: () => setState(() {
                  _loginMode = !_loginMode;
                  _error = '';
                }),
                child: Text(
                  _loginMode
                      ? (_isRu ? 'Нет аккаунта? Зарегистрироваться' : 'No account? Register')
                      : (_isRu ? 'У меня уже есть аккаунт ✦' : 'I already have an account ✦'),
                  style: TextStyle(color: widget.accent, fontSize: 13),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
