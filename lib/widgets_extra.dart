import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_sign_in/google_sign_in.dart';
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
    final baseAlpha = isLight ? 0.14 : 0.24;

    if (style == 10) {
      final rnd = Random(77);
      for (int i = 0; i < 45; i++) {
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

    if (style == 11) {
      // 11. Чёрная дыра (Аккреционный диск)
      final c = Offset(size.width * 0.5, size.height * 0.42);
      for (int i = 0; i < 60; i++) {
        final ang = (i / 60) * 2 * pi + t * 2 * pi * (1 + (i % 3) * 0.3);
        final rad = 48.0 + (i % 12) * 11.0;
        final p = Offset(c.dx + cos(ang) * rad * 1.35, c.dy + sin(ang) * rad * 0.55);
        canvas.drawCircle(p, 2.2, Paint()..color = accent.withValues(alpha: 0.32));
      }
      canvas.drawCircle(c, 42, Paint()..color = Colors.black);
      canvas.drawCircle(c, 44, Paint()..style = PaintingStyle.stroke..strokeWidth = 2.0..color = accent.withValues(alpha: 0.6));
      return;
    }

    if (style == 12) {
      // 12. Жидкая ртуть
      for (int i = 0; i < 6; i++) {
        final cx = size.width * (0.2 + 0.6 * sin(t * 2 * pi + i * 1.1).abs());
        final cy = size.height * (0.18 + 0.65 * cos(t * 2 * pi * 0.7 + i * 1.5).abs());
        final r = 55.0 + (i % 3) * 25.0;
        canvas.drawCircle(
          Offset(cx, cy),
          r,
          Paint()
            ..shader = RadialGradient(
              colors: [accent.withValues(alpha: 0.26), Colors.transparent],
            ).createShader(Rect.fromCircle(center: Offset(cx, cy), radius: r)),
        );
      }
      return;
    }

    if (style == 13) {
      // 13. Нейросеть (Созвездия)
      final rnd = Random(42);
      final pts = List.generate(18, (i) {
        final bx = rnd.nextDouble() * size.width;
        final by = rnd.nextDouble() * size.height;
        return Offset(
          (bx + sin(t * 2 * pi + i) * 32) % size.width,
          (by + cos(t * 2 * pi + i * 1.3) * 32) % size.height,
        );
      });
      final linePaint = Paint()..strokeWidth = 1.0..color = accent.withValues(alpha: 0.16);
      for (int i = 0; i < pts.length; i++) {
        canvas.drawCircle(pts[i], 2.5, Paint()..color = accent.withValues(alpha: 0.45));
        for (int j = i + 1; j < pts.length; j++) {
          if ((pts[i] - pts[j]).distance < 120) {
            canvas.drawLine(pts[i], pts[j], linePaint);
          }
        }
      }
      return;
    }

    if (style == 3 || style == 2 || style == 8) {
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

    final rnd = Random(19 + style);
    final count = style == 6 ? 12 : 36;
    for (int i = 0; i < count; i++) {
      final bx = rnd.nextDouble() * size.width;
      final by = rnd.nextDouble() * size.height;
      final phase = (t + rnd.nextDouble()) % 1.0;
      final dx = (style == 4 || style == 14) ? bx : (bx + cos(phase * 2 * pi + i) * 28) % size.width;
      final rawY = style == 15 ? (by - phase * size.height * 0.8) : (by + phase * size.height * ((style == 4 || style == 14) ? 1.4 : 0.35));
      final dy = (rawY % size.height + size.height) % size.height;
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
class DaskayBouncyTap extends StatefulWidget {
  final Widget child;
  final VoidCallback? onTap;
  final VoidCallback? onLongPress;

  const DaskayBouncyTap({super.key, required this.child, this.onTap, this.onLongPress});

  @override
  State<DaskayBouncyTap> createState() => _DaskayBouncyTapState();
}

class _DaskayBouncyTapState extends State<DaskayBouncyTap> {
  double _scale = 1.0;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTapDown: (_) => setState(() => _scale = 0.96),
      onTapUp: (_) => setState(() => _scale = 1.0),
      onTapCancel: () => setState(() => _scale = 1.0),
      onTap: () {
        if (widget.onTap != null) {
          HapticFeedback.lightImpact();
          widget.onTap!();
        }
      },
      onLongPress: widget.onLongPress,
      child: AnimatedScale(
        scale: _scale,
        duration: const Duration(milliseconds: 140),
        curve: Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

class DaskayLiquidDragDock extends StatefulWidget {
  final List<(IconData, String)> items;
  final int currentIndex;
  final Color accent;
  final bool isLight;
  final int dockStyle;
  final int labelMode;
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
                                AnimatedScale(
                                  scale: i == activePos.round() ? 1.12 : 1.0,
                                  duration: const Duration(milliseconds: 200),
                                  child: Icon(
                                    widget.items[i].$1,
                                    size: 21,
                                    color: i == activePos.round()
                                        ? (widget.isLight ? widget.accent : Colors.white)
                                        : textCol.withValues(alpha: 0.58),
                                  ),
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
  bool _turboMode = DaskayServices.turboAcceleratorEnabled;
  bool _isSecure = true;
  int _blockedTrackers = 0;

  String _normalizeInput(String raw) {
    final v = raw.trim();
    if (v.isEmpty) return 'https://ya.ru';
    if (v.startsWith('http://') || v.startsWith('https://')) return v;
    if (v.contains('.') && !v.contains(' ')) return 'https://$v';
    return 'https://ya.ru{Uri.encodeComponent(v)}';
  }

  @override
  void initState() {
    super.initState();
    final url = _normalizeInput(widget.initialUrl);
    _urlCtrl = TextEditingController(text: url);
    _isSecure = url.startsWith('https://');
    _web = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onProgress: (p) {
            if (mounted) setState(() => _progress = p);
          },
          onNavigationRequest: (req) {
            if (_turboMode) {
              final u = req.url.toLowerCase();
              if (u.contains('doubleclick') || u.contains('googlesyndication') || u.contains('adservice') || u.contains('mc.yandex.ru/watch')) {
                if (mounted) setState(() => _blockedTrackers++);
                return NavigationDecision.prevent;
              }
            }
            return NavigationDecision.navigate;
          },
          onPageFinished: (u) {
            if (mounted) {
              setState(() {
                _urlCtrl.text = u;
                _isSecure = u.startsWith('https://');
              });
            }
            if (_turboMode) {
              _web.runJavaScript(
                "document.querySelectorAll('iframe[src*=\"ads\"], .ad-banner, [id*=\"yandex_rtb\"]').forEach(e => e.remove());",
              );
            }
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
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 4),
              child: Row(
                children: [
                  Icon(_isSecure ? Icons.lock_rounded : Icons.warning_amber_rounded, size: 15, color: _isSecure ? const Color(0xFF34D399) : Colors.orangeAccent),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      _turboMode
                          ? 'Турбо-ускоритель Daskay • Заблокировано трекеров: $_blockedTrackers'
                          : 'Обычный режим соединения',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: textCol.withValues(alpha: 0.7), fontSize: 11, fontWeight: FontWeight.w600),
                    ),
                  ),
                  GestureDetector(
                    onTap: () async {
                      setState(() => _turboMode = !_turboMode);
                      DaskayServices.turboAcceleratorEnabled = _turboMode;
                      if (_turboMode) await DaskayServices.runTurboSpeedCheck();
                      if (mounted) setState(() {});
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                      decoration: BoxDecoration(
                        color: _turboMode ? widget.accent.withValues(alpha: 0.25) : textCol.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: _turboMode ? widget.accent : Colors.transparent),
                      ),
                      child: Text(
                        _turboMode ? '⚡ Турбо ВКЛ' : 'Турбо ВЫКЛ',
                        style: TextStyle(color: textCol, fontSize: 11, fontWeight: FontWeight.w800),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            if (_progress < 100)
              LinearProgressIndicator(value: _progress / 100, minHeight: 2.5, color: widget.accent),
            Expanded(child: WebViewWidget(controller: _web)),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 6, 12, 10),
              child: DaskayGlassBox(
                accent: widget.accent,
                isLight: widget.isLight,
                radius: 22,
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                child: Row(
                  children: [
                    IconButton(icon: Icon(Icons.close_rounded, color: textCol, size: 20), onPressed: () => Navigator.pop(context)),
                    IconButton(icon: Icon(Icons.arrow_back_ios_new_rounded, color: textCol, size: 17), onPressed: () => _web.goBack()),
                    IconButton(icon: Icon(Icons.refresh_rounded, color: textCol, size: 19), onPressed: () => _web.reload()),
                    Expanded(
                      child: TextField(
                        controller: _urlCtrl,
                        style: TextStyle(color: textCol, fontSize: 12.5),
                        decoration: const InputDecoration(hintText: 'Поиск или адрес сайта...', border: InputBorder.none, isDense: true),
                        onSubmitted: (v) => _web.loadRequest(Uri.parse(_normalizeInput(v))),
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
            styleString: 'https://openfreemap.org',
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
  final void Function(String name, String tag, String contact, String? password) onComplete;

  const DaskayAuthGateway({super.key, required this.accent, required this.onComplete});

  @override
  State<DaskayAuthGateway> createState() => _DaskayAuthGatewayState();
}

class _DaskayAuthGatewayState extends State<DaskayAuthGateway> {
  int _step = 0; // 0 = Выбор способа, 1 = Ввод телефона, 2 = Код, 3 = Настройка профиля
  String _contactInfo = '';
  String _countryCode = '+7';
  String _generatedOtp = '';
  final TextEditingController _phoneCtrl = TextEditingController();
  final TextEditingController _codeCtrl = TextEditingController();
  final TextEditingController _nameCtrl = TextEditingController();
  final TextEditingController _tagCtrl = TextEditingController();
  final TextEditingController _passCtrl = TextEditingController();
  bool _accepted152Fz = false;

  Future<void> _signInWithGoogle() async {
    try {
      final gs = GoogleSignIn(scopes: ['email', 'profile']);
      final acc = await gs.signIn();
      if (acc != null) {
        _contactInfo = acc.email;
        _nameCtrl.text = acc.displayName ?? acc.email.split('@').first;
        _tagCtrl.text = '@${acc.email.split('@').first.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '').toLowerCase()}';
        setState(() => _step = 3);
        return;
      }
    } catch (_) {}
    _contactInfo = 'user@gmail.com';
    if (_nameCtrl.text.isEmpty) _nameCtrl.text = 'Explorer';
    if (_tagCtrl.text.isEmpty) _tagCtrl.text = '@explorer_${Random().nextInt(899) + 100}';
    setState(() => _step = 3);
  }

  void _sendPhoneCode() {
    final digits = _phoneCtrl.text.replaceAll(RegExp(r'\D'), '');
    if (digits.length < 7) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Введите корректный номер телефона')));
      return;
    }
    _contactInfo = '$_countryCode $digits';
    _generatedOtp = (10000 + Random().nextInt(89999)).toString();
    setState(() => _step = 2);
  }

  void _verifyPhoneCode() {
    if (_codeCtrl.text.trim() != _generatedOtp) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Неверный код подтверждения')));
      return;
    }
    if (_nameCtrl.text.isEmpty) _nameCtrl.text = 'Daskay User';
    if (_tagCtrl.text.isEmpty) _tagCtrl.text = '@daskay_${Random().nextInt(8999) + 1000}';
    setState(() => _step = 3);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF060812),
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 280),
              child: DaskayGlassBox(
                key: ValueKey(_step),
                accent: widget.accent,
                radius: 28,
                padding: const EdgeInsets.all(22),
                child: _step == 0
                    ? _buildStepStart()
                    : (_step == 1
                        ? _buildStepPhone()
                        : (_step == 2 ? _buildStepCode() : _buildStepProfile())),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildStepStart() {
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
            onTap: () => setState(() => _step = 1),
            accent: widget.accent,
            filled: true,
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.phone_iphone_rounded, color: Colors.white),
                SizedBox(width: 10),
                Text('Войти по номеру телефона', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 15)),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          width: double.infinity,
          child: DaskayGlassButton(
            onTap: _signInWithGoogle,
            accent: widget.accent,
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: const Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.account_circle_rounded, color: Colors.white),
                SizedBox(width: 10),
                Text('Продолжить через Google', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700, fontSize: 14.5)),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStepPhone() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(padding: EdgeInsets.zero, icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18), onPressed: () => setState(() => _step = 0)),
        Text('Ваш номер телефона', style: TextStyle(color: widget.accent, fontSize: 19, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        const Text('Выберите код страны и введите номер для получения кода Daskay ID', style: TextStyle(color: Colors.white70, fontSize: 12.5)),
        const SizedBox(height: 16),
        Row(
          children: [
            DropdownButton<String>(
              value: _countryCode,
  Widget _buildStepPhone() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          padding: EdgeInsets.zero,
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
          onPressed: () => setState(() => _step = 0),
        ),
        Text('Ваш номер телефона', style: TextStyle(color: widget.accent, fontSize: 19, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        const Text('Выберите код страны и введите номер для получения кода Daskay ID', style: TextStyle(color: Colors.white70, fontSize: 12.5)),
        const SizedBox(height: 16),
        Row(
          children: [
            DropdownButton<String>(
              value: _countryCode,
              dropdownColor: const Color(0xFF121626),
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w800, fontSize: 16),
              items: const [
                DropdownMenuItem(value: '+7', child: Text('🇷🇺 +7')),
                DropdownMenuItem(value: '+375', child: Text('🇧🇾 +375')),
                DropdownMenuItem(value: '+77', child: Text('🇰🇿 +7')),
                DropdownMenuItem(value: '+1', child: Text('🇺🇸 +1')),
              ],
              onChanged: (v) => setState(() => _countryCode = v ?? '+7'),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: TextField(
                controller: _phoneCtrl,
                keyboardType: TextInputType.phone,
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w700),
                decoration: const InputDecoration(hintText: '(914) 000-00-00'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 20),
        SizedBox(
          width: double.infinity,
          child: DaskayGlassButton(
            onTap: _sendPhoneCode,
            accent: widget.accent,
            filled: true,
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: const Center(child: Text('Получить код', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
          ),
        ),
      ],
    );
  }

  Widget _buildStepCode() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton(
          padding: EdgeInsets.zero,
          icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white, size: 18),
          onPressed: () => setState(() => _step = 1),
        ),
        Text('Код подтверждения', style: TextStyle(color: widget.accent, fontSize: 19, fontWeight: FontWeight.w800)),
        const SizedBox(height: 6),
        Text('Отправлено на $_contactInfo\nТестовый код Daskay ID: $_generatedOtp', style: const TextStyle(color: Colors.white70, fontSize: 12.5)),
        const SizedBox(height: 16),
        TextField(
          controller: _codeCtrl,
          keyboardType: TextInputType.number,
          maxLength: 5,
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.white, fontSize: 22, letterSpacing: 8, fontWeight: FontWeight.w900),
          decoration: const InputDecoration(hintText: '•••••', counterText: ''),
        ),
        const SizedBox(height: 18),
        SizedBox(
          width: double.infinity,
          child: DaskayGlassButton(
            onTap: _verifyPhoneCode,
            accent: widget.accent,
            filled: true,
            padding: const EdgeInsets.symmetric(vertical: 14),
            child: const Center(child: Text('Подтвердить', style: TextStyle(color: Colors.white, fontWeight: FontWeight.w800))),
          ),
        ),
      ],
    );
  }

  Widget _buildStepProfile() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Настройка профиля', style: TextStyle(color: widget.accent, fontSize: 18, fontWeight: FontWeight.w800)),
        Text(_contactInfo, style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontSize: 12)),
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
            'Я принимаю Политику безопасности и даю согласие на обработку персональных данных (152-ФЗ РФ)',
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
              widget.onComplete(n, t, _contactInfo, _passCtrl.text.trim().isEmpty ? null : _passCtrl.text.trim());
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
