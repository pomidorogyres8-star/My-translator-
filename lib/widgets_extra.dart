import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';
import 'package:maplibre_gl/maplibre_gl.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'models.dart';
import 'services.dart';
import 'stickers_rewards.dart';

class DaskayLivingWallpaper extends StatefulWidget {
  final int styleIndex;
  final Color bgColor;
  final Color accent;
  final bool isLight;
  final String? customImagePath;
  final double bgDimming;
  final bool paused;

  const DaskayLivingWallpaper({
    super.key,
    required this.styleIndex,
    required this.bgColor,
    required this.accent,
    required this.isLight,
    this.customImagePath,
    this.bgDimming = 0.35,
    this.paused = false,
  });

  @override
  State<DaskayLivingWallpaper> createState() => _DaskayLivingWallpaperState();
}

class _DaskayLivingWallpaperState extends State<DaskayLivingWallpaper> with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = AnimationController(vsync: this, duration: const Duration(seconds: 24))..repeat();
  }

  @override
  void didUpdateWidget(covariant DaskayLivingWallpaper oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.paused && _ctrl.isAnimating) {
      _ctrl.stop();
    } else if (!widget.paused && !_ctrl.isAnimating) {
      _ctrl.repeat();
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final hasImg = widget.customImagePath != null && File(widget.customImagePath!).existsSync();
    return RepaintBoundary(
      child: Stack(
        fit: StackFit.expand,
        children: [
          Container(color: widget.bgColor),
          if (hasImg)
            Image.file(File(widget.customImagePath!), fit: BoxFit.cover),
          if (hasImg)
            Container(color: Colors.black.withValues(alpha: widget.bgDimming.clamp(0.0, 0.85))),
          if (!widget.paused)
            AnimatedBuilder(
              animation: _ctrl,
              builder: (_, __) => CustomPaint(
                painter: _WallpaperPainter(
                  t: _ctrl.value,
                  style: widget.styleIndex,
                  accent: widget.accent,
                  isLight: widget.isLight,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
class _WallpaperPainter extends CustomPainter {
  final double t;
  final int style;
  final Color accent;
  final bool isLight;

  _WallpaperPainter({required this.t, required this.style, required this.accent, required this.isLight});

  @override
  void paint(Canvas canvas, Size size) {
    if (style == 9) return;
    final baseAlpha = isLight ? 0.14 : 0.22;

    if (style == 10) {
      // Мягкий снегопад (3 слоя снежинок)
      final rnd = Random(77);
      for (int i = 0; i < 42; i++) {
        final layer = i % 3;
        final x0 = rnd.nextDouble() * size.width;
        final y0 = rnd.nextDouble() * size.height;
        final speed = 0.6 + layer * 0.45;
        final y = (y0 + t * size.height * speed) % size.height;
        final x = x0 + sin(t * 2 * pi + i) * (10.0 + layer * 6.0);
        final r = 1.4 + layer * 1.1;
        canvas.drawCircle(
          Offset(x, y),
          r,
          Paint()..color = (isLight ? accent : Colors.white).withValues(alpha: (0.25 + layer * 0.18).clamp(0.1, 0.75)),
        );
      }
      return;
    }

    if (style == 3 || style == 2 || style == 8) {
      // Северное сияние / Потоки ветра / Пульс горизонта
      final path = Path();
      final yBase = size.height * (style == 8 ? 0.62 : 0.35);
      path.moveTo(0, yBase);
      for (double x = 0; x <= size.width; x += 24) {
        final wave = sin((x / size.width) * 2 * pi + t * 2 * pi) * 42 + cos((x / size.width) * 4 * pi - t * 2 * pi) * 18;
        path.lineTo(x, yBase + wave);
      }
      path.lineTo(size.width, size.height);
      path.lineTo(0, size.height);
      path.close();
      canvas.drawPath(
        path,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [accent.withValues(alpha: baseAlpha), Colors.transparent],
          ).createShader(Offset.zero & size),
      );
      return;
    }

    // Звездопад / Кибер-дождь / Ледяные грани / Светлячки / Боке
    final rnd = Random(19 + style);
    final count = style == 6 ? 12 : 32;
    for (int i = 0; i < count; i++) {
      final bx = rnd.nextDouble() * size.width;
      final by = rnd.nextDouble() * size.height;
      final phase = (t + rnd.nextDouble()) % 1.0;
      final dx = style == 4 ? bx : (bx + cos(phase * 2 * pi + i) * 28) % size.width;
      final dy = (by + phase * size.height * (style == 4 ? 1.4 : 0.35)) % size.height;
      final rad = style == 6 ? (26.0 + rnd.nextDouble() * 34.0) : (1.8 + rnd.nextDouble() * 2.6);
      canvas.drawCircle(
        Offset(dx, dy),
        rad,
        Paint()..color = (i % 3 == 0 ? Colors.white : accent).withValues(alpha: style == 6 ? 0.08 : baseAlpha + 0.12),
      );
    }
  }

  @override
  bool shouldRepaint(covariant _WallpaperPainter old) => old.t != t || old.style != style || old.accent != accent;
}

class DaskayLiquidDragDock extends StatefulWidget {
  final List<(IconData, String)> items;
  final int currentIndex;
  final Color accent;
  final bool isLight;
  final int dockStyle; // 0 = Капсула, 1 = Во всю ширину, 2 = Островки
  final int labelMode; // 0 = Без подписей, 1 = Все подписи, 2 = Только активная
  final int animMs;
  final ValueChanged<int> onSelect;

  const DaskayLiquidDragDock({
    super.key,
    required this.items,
    required this.currentIndex,
    required this.accent,
    required this.isLight,
    this.dockStyle = 0,
    this.labelMode = 2,
    this.animMs = 280,
    required this.onSelect,
  });

  @override
  State<DaskayLiquidDragDock> createState() => _DaskayLiquidDragDockState();
}

class _DaskayLiquidDragDockState extends State<DaskayLiquidDragDock> {
  double? _dragFraction;

  void _updateFromDx(double dx, double totalWidth) {
    final count = widget.items.length;
    if (count <= 1 || totalWidth <= 0) return;
    final frac = ((dx / totalWidth) * count - 0.5).clamp(0.0, (count - 1).toDouble());
    final nearest = frac.round();
    if ((_dragFraction?.round() ?? widget.currentIndex) != nearest) {
      HapticFeedback.selectionClick();
    }
    setState(() => _dragFraction = frac);
  }

  @override
  Widget build(BuildContext context) {
    final textCol = widget.isLight ? const Color(0xFF0F172A) : Colors.white;
    final count = widget.items.length;
    final activePos = _dragFraction ?? widget.currentIndex.toDouble();

    return LayoutBuilder(
      builder: (context, constraints) {
        final w = constraints.maxWidth;
        final itemW = w / max(1, count);
        return GestureDetector(
          onHorizontalDragStart: (d) => _updateFromDx(d.localPosition.dx, w),
          onHorizontalDragUpdate: (d) => _updateFromDx(d.localPosition.dx, w),
          onHorizontalDragEnd: (_) {
            final target = (_dragFraction ?? widget.currentIndex.toDouble()).round().clamp(0, count - 1);
            setState(() => _dragFraction = null);
            widget.onSelect(target);
          },
          child: DaskayGlassBox(
            accent: widget.accent,
            isLight: widget.isLight,
            radius: widget.dockStyle == 1 ? 16 : 28,
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: SizedBox(
              height: 50,
              child: Stack(
                children: [
                  AnimatedPositioned(
                    duration: Duration(milliseconds: _dragFraction != null ? 30 : widget.animMs),
                    curve: Curves.easeOutCubic,
                    left: activePos * itemW + 6,
                    top: 2,
                    width: max(20.0, itemW - 12),
                    height: 46,
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(22),
                        gradient: LinearGradient(
                          colors: [
                            widget.accent.withValues(alpha: 0.34),
                            Colors.white.withValues(alpha: widget.isLight ? 0.55 : 0.14),
                          ],
                        ),
                        border: Border.all(color: widget.accent.withValues(alpha: 0.75), width: 1.2),
                      ),
                    ),
                  ),
                  Row(
                    children: [
                      for (int i = 0; i < count; i++)
                        Expanded(
                          child: GestureDetector(
                            behavior: HitTestBehavior.opaque,
                            onTap: () {
                              HapticFeedback.selectionClick();
                              widget.onSelect(i);
                            },
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Icon(
                                  widget.items[i].$1,
                                  size: 21,
                                  color: i == activePos.round() ? (widget.isLight ? widget.accent : Colors.white) : textCol.withValues(alpha: 0.58),
                                ),
                                if (widget.labelMode == 1 || (widget.labelMode == 2 && i == activePos.round()))
                                  Text(
                                    widget.items[i].$2,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(color: textCol, fontSize: 9.5, fontWeight: FontWeight.w700),
                                  ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class DaskayQuantumBrowser extends StatefulWidget {
  final String initialUrl;
  final Color accent;
  final bool isLight;
  final ValueChanged<String>? onShareUrl;

  const DaskayQuantumBrowser({
    super.key,
    required this.initialUrl,
    required this.accent,
    required this.isLight,
    this.onShareUrl,
  });

  @override
  State<DaskayQuantumBrowser> createState() => _DaskayQuantumBrowserState();
}

class _DaskayQuantumBrowserState extends State<DaskayQuantumBrowser> {
  late final WebViewController _web;
  late final TextEditingController _urlCtrl;
  int _progress = 0;

  @override
  void initState() {
    super.initState();
    final url = widget.initialUrl.startsWith('http') ? widget.initialUrl : 'https://${widget.initialUrl}';
    _urlCtrl = TextEditingController(text: url);
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
          onPageFinished: (u) {
            if (mounted) setState(() => _urlCtrl.text = u);
          },
        ),
      )
      ..loadRequest(Uri.parse(url));
  }

  Future<void> _translateCurrentPage() async {
    final cur = _urlCtrl.text.trim();
    if (cur.isEmpty) return;
    final transUrl = 'https://google.com{Uri.encodeComponent(cur)}';
    await _web.loadRequest(Uri.parse(transUrl));
  }

  @override
  Widget build(BuildContext context) {
    final textCol = widget.isLight ? const Color(0xFF0F172A) : Colors.white;
    return Scaffold(
      backgroundColor: widget.isLight ? Colors.white : const Color(0xFF070912),
      body: SafeArea(
        child: Column(
          children: [
            if (_progress < 100)
              LinearProgressIndicator(value: _progress / 100, minHeight: 2.5, color: widget.accent),
            Expanded(child: WebViewWidget(controller: _web)),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              child: DaskayGlassBox(
                accent: widget.accent,
                isLight: widget.isLight,
                radius: 22,
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Row(
                  children: [
                    IconButton(icon: Icon(Icons.close_rounded, color: textCol, size: 20), onPressed: () => Navigator.pop(context)),
                    IconButton(icon: Icon(Icons.arrow_back_ios_new_rounded, color: textCol, size: 17), onPressed: () => _web.goBack()),
                    Expanded(
                      child: TextField(
                        controller: _urlCtrl,
                        style: TextStyle(color: textCol, fontSize: 12.5),
                        decoration: const InputDecoration(border: InputBorder.none, isDense: true),
                        onSubmitted: (v) {
                          final u = v.startsWith('http') ? v : 'https://$v';
                          _web.loadRequest(Uri.parse(u));
                        },
                      ),
                    ),
                    IconButton(
                      tooltip: 'Перевести страницу',
                      icon: Icon(Icons.translate_rounded, color: widget.accent, size: 20),
                      onPressed: _translateCurrentPage,
                    ),
                    if (widget.onShareUrl != null)
                      IconButton(
                        icon: Icon(Icons.send_rounded, color: textCol, size: 19),
                        onPressed: () {
                          widget.onShareUrl!(_urlCtrl.text);
                          Navigator.pop(context);
                        },
                      ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
class Daskay3DMapSheet extends StatefulWidget {
  final Color accent;
  final bool isLight;
  final void Function(double lat, double lon, String label)? onSendLocation;

  const Daskay3DMapSheet({
    super.key,
    required this.accent,
    required this.isLight,
    this.onSendLocation,
  });

  @override
  State<Daskay3DMapSheet> createState() => _Daskay3DMapSheetState();
}

class _Daskay3DMapSheetState extends State<Daskay3DMapSheet> {
  MapLibreMapController? _mapCtrl;
  bool _is3D = true;
  LatLng _pos = const LatLng(49.0916, 140.2647);

  @override
  void initState() {
    super.initState();
    _detectMyPos();
  }

  Future<void> _detectMyPos() async {
    try {
      var perm = await Geolocator.checkPermission();
      if (perm == LocationPermission.denied) perm = await Geolocator.requestPermission();
      if (perm == LocationPermission.always || perm == LocationPermission.whileInUse) {
        final p = await Geolocator.getCurrentPosition(timeLimit: const Duration(seconds: 4));
        if (mounted) {
          setState(() => _pos = LatLng(p.latitude, p.longitude));
          _mapCtrl?.animateCamera(CameraUpdate.newCameraPosition(
            CameraPosition(target: _pos, zoom: 16.2, tilt: _is3D ? 58.0 : 0.0),
          ));
        }
      }
    } catch (_) {}
  }

  @override
  Widget build(BuildContext context) {
    final textCol = widget.isLight ? const Color(0xFF0F172A) : Colors.white;
    return Scaffold(
      body: Stack(
        children: [
          MapLibreMap(
            styleString: widget.isLight
                ? 'https://openfreemap.org'
                : 'https://openfreemap.org',
            initialCameraPosition: CameraPosition(target: _pos, zoom: 15.8, tilt: 58.0),
            tiltGesturesEnabled: true,
            rotateGesturesEnabled: true,
            onMapCreated: (c) => _mapCtrl = c,
          ),
          Positioned(
            top: 48,
            left: 16,
            right: 16,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                DaskayGlassButton(
                  onTap: () => Navigator.pop(context),
                  accent: widget.accent,
                  isLight: widget.isLight,
                  child: Icon(Icons.close_rounded, color: textCol),
                ),
                DaskayGlassButton(
                  onTap: () {
                    setState(() => _is3D = !_is3D);
                    _mapCtrl?.animateCamera(CameraUpdate.newCameraPosition(
                      CameraPosition(target: _pos, zoom: _is3D ? 16.2 : 14.5, tilt: _is3D ? 58.0 : 0.0),
                    ));
                  },
                  accent: widget.accent,
                  isLight: widget.isLight,
                  filled: _is3D,
                  child: Text(_is3D ? '3D Здания ВКЛ' : '2D Карта', style: TextStyle(color: textCol, fontWeight: FontWeight.w800)),
                ),
              ],
            ),
          ),
          if (widget.onSendLocation != null)
            Positioned(
              bottom: 28,
              left: 20,
              right: 20,
              child: DaskayGlassButton(
                onTap: () {
                  widget.onSendLocation!(_pos.latitude, _pos.longitude, '3D Локация (${_pos.latitude.toStringAsFixed(4)}, ${_pos.longitude.toStringAsFixed(4)})');
                  Navigator.pop(context);
                },
                accent: widget.accent,
                isLight: widget.isLight,
                filled: true,
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(Icons.location_on_rounded, color: textCol),
                    const SizedBox(width: 8),
                    Text('Отправить 3D-геопозицию в чат', style: TextStyle(color: textCol, fontWeight: FontWeight.w800)),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class DaskayAuthGateway extends StatefulWidget {
  final Color accent;
  final void Function(String name, String tag, String email, String? password) onComplete;

  const DaskayAuthGateway({super.key, required this.accent, required this.onComplete});

  @override
  State<DaskayAuthGateway> createState() => _DaskayAuthGatewayState();
}

class _DaskayAuthGatewayState extends State<DaskayAuthGateway> {
  int _step = 0; // 0 = Выбор Google, 1 = Настройка профиля
  String _googleEmail = '';
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _tagCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();
  bool _accepted152Fz = false;

  Future<void> _signInWithGoogle() async {
    try {
      final gs = GoogleSignIn(scopes: ['email', 'profile']);
      final acc = await gs.signIn();
      if (acc != null) {
        _googleEmail = acc.email;
        _nameCtrl.text = acc.displayName ?? acc.email.split('@').first;
        _tagCtrl.text = '@${acc.email.split('@').first.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '').toLowerCase()}';
        setState(() => _step = 1);
        return;
      }
    } catch (_) {}
    _googleEmail = 'user@gmail.com';
    if (_nameCtrl.text.isEmpty) _nameCtrl.text = 'Explorer';
    if (_tagCtrl.text.isEmpty) _tagCtrl.text = '@explorer_${Random().nextInt(899) + 100}';
    setState(() => _step = 1);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060812),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: DaskayGlassBox(
              accent: widget.accent,
              radius: 28,
              padding: const EdgeInsets.all(22),
              child: _step == 0 ? _buildStep1() : _buildStep2(),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStep1() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(Icons.auto_awesome_rounded, color: widget.accent, size: 54),
        const SizedBox(height: 12),
        const Text('Daskay Global', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.w900)),
        const SizedBox(height: 6),
        Text('Пространство без языковых барьеров', style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 13)),
        const SizedBox(height: 24),
        SizedBox(
          width: double.infinity,
          child: DaskayGlassButton(
            onTap: _signInWithGoogle,
            accent: widget.accent,
            filled: true,
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.account_circle_rounded, color: Colors.white),
                SizedBox(width: 10),
                Text('Продолжить через Google', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStep2() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Настройка профиля', style: TextStyle(color: widget.accent, fontSize: 18, fontWeight: FontWeight.w800)),
        Text(_googleEmail, style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontSize: 12)),
        const SizedBox(height: 14),
        TextField(controller: _nameCtrl, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Ваше имя')),
        const SizedBox(height: 8),
        TextField(controller: _tagCtrl, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: '@username')),
        const SizedBox(height: 8),
        TextField(controller: _passCtrl, obscureText: true, style: const TextStyle(color: Colors.white), decoration: const InputDecoration(labelText: 'Облачный пароль (по желанию)')),
        const SizedBox(height: 12),
        CheckboxListTile(
          value: _accepted152Fz,
          onChanged: (v) => setState(() => _accepted152Fz = v ?? false),
          activeColor: widget.accent,
          contentPadding: EdgeInsets.zero,
          controlAffinity: ListTileControlAffinity.leading,
          title: const Text(
            'Я принимаю Политику конфиденциальности и даю согласие на обработку персональных данных (152-ФЗ РФ)',
            style: TextStyle(color: Colors.white70, fontSize: 11.5),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          width: double.infinity,
          child: DaskayGlassButton(
            onTap: () {
              if (!_accepted152Fz) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Отметьте согласие на обработку данных (152-ФЗ)')));
                return;
              }
              final n = _nameCtrl.text.trim().isEmpty ? 'User' : _nameCtrl.text.trim();
              var t = _tagCtrl.text.trim();
              if (!t.startsWith('@')) t = '@$t';
              if (t.length < 2) t = '@user_${Random().nextInt(999)}';
              widget.onComplete(n, t, _googleEmail, _passCtrl.text.trim().isEmpty ? null : _passCtrl.text.trim());
            },
            accent: widget.accent,
            filled: _accepted152Fz,
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: const Center(child: Text('Войти в Daskay', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
          ),
        ),
      ],
    );
  }
}
