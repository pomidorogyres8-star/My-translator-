import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:google_sign_in/google_sign_in.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'models.dart';
import 'services.dart';
import 'stickers_rewards.dart';

class DaskayLivingBackground extends StatelessWidget {
  final Color bgColor;
  final Color accent;
  final int style;
  final bool isLight;
  final double phase;
  final String? customWallpaperPath;
  final double wallpaperDim;

  const DaskayLivingBackground({
    super.key,
    required this.bgColor,
    required this.accent,
    required this.style,
    required this.isLight,
    required this.phase,
    this.customWallpaperPath,
    this.wallpaperDim = 0.35,
  });

  @override
  Widget build(BuildContext context) {
    final hasCustom = customWallpaperPath != null && customWallpaperPath!.isNotEmpty && File(customWallpaperPath!).existsSync();

    return Stack(
      fit: StackFit.expand,
      children: [
        Container(color: bgColor),
        if (hasCustom) ...[
          Image.file(File(customWallpaperPath!), fit: BoxFit.cover),
          Container(
            color: (isLight ? Colors.white : Colors.black).withValues(alpha: wallpaperDim.clamp(0.0, 0.85)),
          ),
        ] else
          CustomPaint(
            painter: DaskayLivingBackgroundPainter(
              bgColor: bgColor,
              accent: accent,
              style: style,
              isLight: isLight,
              phase: phase,
            ),
          ),
      ],
    );
  }
}

class DaskayLivingBackgroundPainter extends CustomPainter {
  final Color bgColor;
  final Color accent;
  final int style;
  final bool isLight;
  final double phase;

  DaskayLivingBackgroundPainter({
    required this.bgColor,
    required this.accent,
    required this.style,
    required this.isLight,
    required this.phase,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final w = size.width;
    final h = size.height;
    final t = phase * 2 * pi;

    if (style == 9) {
      final p = Paint()
        ..shader = RadialGradient(
          center: Alignment(sin(t) * 0.15, -0.4 + cos(t) * 0.1),
          radius: 1.25,
          colors: [
            accent.withValues(alpha: isLight ? 0.14 : 0.12),
            bgColor,
          ],
        ).createShader(Offset.zero & size);
      canvas.drawRect(Offset.zero & size, p);
      return;
    }

    if (style == 0) {
      final rnd = Random(11);
      final blurPaint = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 42);
      const obsidianShades = [
        Color(0xFF1E1136),
        Color(0xFF100A1F),
        Color(0xFF2D1952),
        Color(0xFF171326),
      ];
      for (int i = 0; i < 14; i++) {
        final bx = rnd.nextDouble() * w;
        final by = rnd.nextDouble() * h;
        final dx = sin(t + i) * 18;
        final dy = cos(t * 0.8 + i) * 18;
        final rad = 55.0 + rnd.nextDouble() * 75.0;
        blurPaint.color = obsidianShades[i % obsidianShades.length].withValues(alpha: isLight ? 0.22 : 0.72);
        canvas.drawCircle(Offset(bx + dx, by + dy), rad, blurPaint);
      }
      return;
    }

    if (style == 1) {
      final rnd = Random(24);
      for (int i = 0; i < 16; i++) {
        final progress = (phase + i * 0.19) % 1.0;
        final startX = rnd.nextDouble() * w * 1.2;
        final startY = rnd.nextDouble() * h * 0.65 - 60;
        final x = startX - progress * 240;
        final y = startY + progress * 340;
        final alpha = sin(progress * pi).clamp(0.0, 1.0);
        final p = Paint()
          ..strokeWidth = 1.6
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(
            colors: [
              Colors.white.withValues(alpha: alpha * 0.85),
              accent.withValues(alpha: alpha * 0.35),
              Colors.transparent,
            ],
          ).createShader(Rect.fromPoints(Offset(x, y), Offset(x + 65, y - 90)));
        canvas.drawLine(Offset(x, y), Offset(x + 65, y - 90), p);
      }
      return;
    }

    if (style == 2) {
      for (int i = 0; i < 7; i++) {
        final yBase = h * (0.14 + i * 0.12);
        final path = Path()..moveTo(-20, yBase);
        for (double x = 0; x <= w + 20; x += 24) {
          final wave = sin(x * 0.008 + t + i * 0.9) * 28 + cos(x * 0.004 - t * 0.7) * 16;
          path.lineTo(x, yBase + wave);
        }
        final p = Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 1.4 + (i % 3) * 0.7
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4)
          ..color = (i.isEven ? accent : Colors.white).withValues(alpha: isLight ? 0.22 : 0.16);
        canvas.drawPath(path, p);
      }
      return;
    }

    if (style == 3) {
      final auroraColors = [
        const Color(0xFF10B981),
        const Color(0xFF06B6D4),
        const Color(0xFF3B82F6),
        const Color(0xFF8B5CF6),
      ];
      for (int i = 0; i < 4; i++) {
        final wavePath = Path();
        final topY = h * (0.12 + i * 0.14);
        wavePath.moveTo(0, h);
        for (double x = 0; x <= w; x += 20) {
          final y = topY + sin(x * 0.009 + t + i * 1.4) * 46 + cos(x * 0.005 - t) * 24;
          wavePath.lineTo(x, y);
        }
        wavePath.lineTo(w, h);
        wavePath.close();
        final paint = Paint()
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 36)
          ..shader = LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              auroraColors[i].withValues(alpha: isLight ? 0.26 : 0.34),
              auroraColors[(i + 1) % 4].withValues(alpha: 0.12),
              Colors.transparent,
            ],
          ).createShader(Rect.fromLTWH(0, topY - 40, w, h * 0.55));
        canvas.drawPath(wavePath, paint);
      }
      return;
    }

    if (style == 4) {
      final rnd = Random(42);
      for (int i = 0; i < 26; i++) {
        final x = rnd.nextDouble() * w;
        final speed = 0.6 + rnd.nextDouble() * 0.8;
        final y = ((phase * speed + rnd.nextDouble()) % 1.0) * (h + 120) - 60;
        final isCyan = i.isEven;
        final c = isCyan ? const Color(0xFF00F5D4) : const Color(0xFFFF2A85);
        final p = Paint()
          ..strokeWidth = 2.0
          ..strokeCap = StrokeCap.round
          ..shader = LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [c.withValues(alpha: 0.78), c.withValues(alpha: 0.0)],
          ).createShader(Rect.fromLTWH(x - 2, y - 48, 4, 48));
        canvas.drawLine(Offset(x, y), Offset(x, y - 48), p);
      }
      return;
    }

    if (style == 5) {
      final rnd = Random(55);
      for (int i = 0; i < 9; i++) {
        final cx = rnd.nextDouble() * w;
        final cy = rnd.nextDouble() * h;
        final r = 55.0 + rnd.nextDouble() * 65.0;
        final angle = t * 0.25 + i;
        final poly = Path();
        for (int k = 0; k < 5; k++) {
          final a = angle + k * (2 * pi / 5);
          final pt = Offset(cx + cos(a) * r, cy + sin(a) * r);
          if (k == 0) {
            poly.moveTo(pt.dx, pt.dy);
          } else {
            poly.lineTo(pt.dx, pt.dy);
          }
        }
        poly.close();
        canvas.drawPath(
          poly,
          Paint()
            ..color = accent.withValues(alpha: isLight ? 0.14 : 0.11)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 12),
        );
        canvas.drawPath(
          poly,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = 1.0
            ..color = Colors.white.withValues(alpha: isLight ? 0.35 : 0.14),
        );
      }
      return;
    }

    if (style == 6) {
      final blurPaint = Paint()..maskFilter = const MaskFilter.blur(BlurStyle.normal, 54);
      final centers = [
        Offset(w * 0.25 + sin(t) * 35, h * 0.25 + cos(t) * 30),
        Offset(w * 0.78 + cos(t * 0.8) * 35, h * 0.45 + sin(t) * 35),
        Offset(w * 0.35 + sin(t * 0.7) * 30, h * 0.78 + cos(t * 0.9) * 25),
      ];
      for (int i = 0; i < centers.length; i++) {
        blurPaint.color = (i == 1 ? Colors.white : accent).withValues(alpha: isLight ? 0.28 : 0.22);
        canvas.drawCircle(centers[i], 125, blurPaint);
      }
      return;
    }

    if (style == 7) {
      final rnd = Random(71);
      for (int i = 0; i < 22; i++) {
        final bx = rnd.nextDouble() * w + sin(t + i * 1.3) * 26;
        final by = rnd.nextDouble() * h + cos(t * 0.9 + i) * 26;
        final glow = 0.3 + 0.7 * (0.5 + 0.5 * sin(t * 2 + i));
        canvas.drawCircle(
          Offset(bx, by),
          6.0,
          Paint()
            ..color = accent.withValues(alpha: glow * 0.35)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 8),
        );
        canvas.drawCircle(
          Offset(bx, by),
          2.1,
          Paint()..color = Colors.white.withValues(alpha: glow * 0.85),
        );
      }
      return;
    }

    final horizonPaint = Paint()
      ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 46)
      ..shader = LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [
          const Color(0xFF38BDF8).withValues(alpha: 0.24),
          accent.withValues(alpha: 0.32 + sin(t) * 0.06),
          bgColor,
        ],
        stops: const [0.15, 0.58, 0.95],
      ).createShader(Offset.zero & size);
    canvas.drawRect(Offset.zero & size, horizonPaint);
  }

  @override
  bool shouldRepaint(covariant DaskayLivingBackgroundPainter old) =>
      old.phase != phase || old.style != style || old.bgColor != bgColor || old.accent != accent;
}
class DaskayMascotAvatar extends StatelessWidget {
  final int presetIndex;
  final int tintIndex;
  final int frameStyle;
  final double radius;
  final Color accent;
  final String? imagePath;

  const DaskayMascotAvatar({
    super.key,
    this.presetIndex = 0,
    this.tintIndex = 0,
    this.frameStyle = 0,
    this.radius = 22,
    required this.accent,
    this.imagePath,
  });

  @override
  Widget build(BuildContext context) {
    final tints = [
      accent,
      const Color(0xFF38BDF8),
      const Color(0xFF34D399),
      const Color(0xFFF4A6C1),
      const Color(0xFFFDBA74),
    ];
    final c = tints[tintIndex % tints.length];
    final icons = [
      Icons.auto_awesome_rounded,
      Icons.bolt_rounded,
      Icons.shield_moon_rounded,
      Icons.explore_rounded,
      Icons.waves_rounded,
    ];

    return Container(
      width: radius * 2,
      height: radius * 2,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [c.withValues(alpha: 0.45), c.withValues(alpha: 0.14)],
        ),
        border: Border.all(
          color: frameStyle == 2 ? Colors.white : c.withValues(alpha: 0.75),
          width: frameStyle == 0 ? 1.3 : 2.1,
        ),
        boxShadow: [
          if (frameStyle > 0) BoxShadow(color: c.withValues(alpha: 0.35), blurRadius: 12),
        ],
      ),
      child: ClipOval(
        child: imagePath != null && imagePath!.isNotEmpty && File(imagePath!).existsSync()
            ? Image.file(File(imagePath!), fit: BoxFit.cover)
            : Icon(icons[presetIndex % icons.length], color: Colors.white, size: radius * 0.95),
      ),
    );
  }
}

class DaskayAuthScreen extends StatefulWidget {
  final Color accent;
  final bool isRu;
  final void Function({
    required String name,
    required String tag,
    required String bio,
    required String secretKey,
    required bool isRu,
    required bool visibleInSearch,
  }) onComplete;

  const DaskayAuthScreen({
    super.key,
    required this.accent,
    required this.isRu,
    required this.onComplete,
  });

  @override
  State<DaskayAuthScreen> createState() => _DaskayAuthScreenState();
}

class _DaskayAuthScreenState extends State<DaskayAuthScreen> {
  final _nameCtrl = TextEditingController();
  final _tagCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  bool _ru = true;
  bool _isLoginMode = false;
  bool _loading = false;
  String? _errorText;
  String? _googleEmail;

  @override
  void initState() {
    super.initState();
    _ru = widget.isRu;
  }

  Future<void> _signInWithGoogle() async {
    setState(() {
      _loading = true;
      _errorText = null;
    });
    try {
      await GoogleSignIn.instance.initialize();
      final account = await GoogleSignIn.instance.authenticate();
      if (!mounted) return;
      setState(() {
        _googleEmail = account.email;
        if (_nameCtrl.text.trim().isEmpty && (account.displayName ?? '').isNotEmpty) {
          _nameCtrl.text = account.displayName!;
        }
        if (_tagCtrl.text.trim().isEmpty) {
          final base = account.email.split('@').first.replaceAll(RegExp(r'[^a-zA-Z0-9_]'), '');
          _tagCtrl.text = '@${base.isEmpty ? 'user' : base}';
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorText = _ru
            ? 'Google Sign-In требует google-services.json. Введите @username и пароль ниже!'
            : 'Google Sign-In requires google-services.json. Enter @username & password below!';
      });
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _submitDaskayAuth() async {
    final cleanTag = DaskayServices.cleanTag(_tagCtrl.text);
    final pass = _passCtrl.text.trim();
    if (cleanTag.length < 3) {
      setState(() => _errorText = _ru ? 'Введите @username (минимум 3 символа)' : 'Enter @username (min 3 chars)');
      return;
    }
    if (pass.length < 4 && _googleEmail == null) {
      setState(() => _errorText = _ru ? 'Придумайте пароль от 4 символов' : 'Enter password (min 4 chars)');
      return;
    }

    setState(() {
      _loading = true;
      _errorText = null;
    });

    final name = _nameCtrl.text.trim().isEmpty ? cleanTag.replaceFirst('@', '') : _nameCtrl.text.trim();
    final res = await DaskayServices.registerOrLoginUser(
      card: DaskayUserCard(tag: cleanTag, name: name, bio: _googleEmail ?? 'Daskay Global'),
      secretKey: pass.isEmpty ? (_googleEmail ?? 'google_auth') : pass,
      visibleInSearch: true,
    );

    if (!mounted) return;
    setState(() => _loading = false);

    if (!res.ok) {
      setState(() => _errorText = _ru ? 'Этот @username уже занят другим пользователем' : 'This @username is already taken');
      return;
    }

    widget.onComplete(
      name: res.card?.name ?? name,
      tag: cleanTag,
      bio: res.card?.bio ?? (_googleEmail ?? ''),
      secretKey: pass,
      isRu: _ru,
      visibleInSearch: true,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF07060D),
      body: Stack(
        children: [
          DaskayLivingBackground(
            bgColor: const Color(0xFF07060D),
            accent: widget.accent,
            style: 0,
            isLight: false,
            phase: 0.35,
          ),
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(22),
                child: DaskayGlassBox(
                  accent: widget.accent,
                  radius: 28,
                  blurSigma: 24,
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          DaskayLiveSymbol(symbolType: 'crystal', size: 26),
                          DaskayButton(
                            accent: widget.accent,
                            primary: false,
                            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                            onTap: () => setState(() => _ru = !_ru),
                            child: Text(_ru ? 'RU' : 'EN', style: const TextStyle(fontSize: 12)),
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text(
                        'Daskay Global',
                        style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold, letterSpacing: 0.5),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        _ru ? 'Общение без языковых границ' : 'Communication without borders',
                        style: TextStyle(color: Colors.white.withValues(alpha: 0.65), fontSize: 13),
                      ),
                      const SizedBox(height: 22),
                      SizedBox(
                        width: double.infinity,
                        child: DaskayButton(
                          accent: widget.accent,
                          primary: false,
                          padding: const EdgeInsets.symmetric(vertical: 13),
                          onTap: _loading ? () {} : _signInWithGoogle,
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(Icons.account_circle_outlined, size: 20),
                              const SizedBox(width: 8),
                              Text(_googleEmail != null
                                  ? _googleEmail!
                                  : (_ru ? 'Продолжить с Google' : 'Continue with Google')),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: DaskayButton(
                              accent: widget.accent,
                              primary: !_isLoginMode,
                              onTap: () => setState(() => _isLoginMode = false),
                              child: Center(child: Text(_ru ? 'Создать аккаунт' : 'Sign Up', style: const TextStyle(fontSize: 12))),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Expanded(
                            child: DaskayButton(
                              accent: widget.accent,
                              primary: _isLoginMode,
                              onTap: () => setState(() => _isLoginMode = true),
                              child: Center(child: Text(_ru ? 'Войти' : 'Sign In', style: const TextStyle(fontSize: 12))),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 14),
                      if (!_isLoginMode) ...[
                        _glassField(_nameCtrl, _ru ? 'Ваше имя' : 'Display name', Icons.person_outline_rounded),
                        const SizedBox(height: 10),
                      ],
                      _glassField(_tagCtrl, '@username', Icons.alternate_email_rounded),
                      const SizedBox(height: 10),
                      _glassField(_passCtrl, _ru ? 'Пароль / секретный ключ' : 'Password / secret key', Icons.lock_outline_rounded, obscure: true),
                      if (_errorText != null) ...[
                        const SizedBox(height: 10),
                        Text(_errorText!, style: const TextStyle(color: Color(0xFFFDA4AF), fontSize: 12), textAlign: TextAlign.center),
                      ],
                      const SizedBox(height: 18),
                      SizedBox(
                        width: double.infinity,
                        child: DaskayButton(
                          accent: widget.accent,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          onTap: _loading ? () {} : _submitDaskayAuth,
                          child: Center(
                            child: Text(
                              _loading
                                  ? '...'
                                  : (_isLoginMode
                                      ? (_ru ? 'Войти в Daskay' : 'Enter Daskay')
                                      : (_ru ? 'Начать общение' : 'Start Messaging')),
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold),
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _glassField(TextEditingController ctrl, String hint, IconData icon, {bool obscure = false}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
      ),
      child: TextField(
        controller: ctrl,
        obscureText: obscure,
        style: const TextStyle(color: Colors.white, fontSize: 14),
        decoration: InputDecoration(
          icon: Icon(icon, color: Colors.white70, size: 19),
          hintText: hint,
          hintStyle: const TextStyle(color: Colors.white38, fontSize: 13),
          border: InputBorder.none,
        ),
      ),
    );
  }
}

class DaskayCallOverlay extends StatefulWidget {
  final String peerName;
  final String peerTag;
  final bool withVideo;
  final bool isWorldStage;
  final Color accent;
  final bool isRu;
  final VoidCallback onEndCall;

  const DaskayCallOverlay({
    super.key,
    required this.peerName,
    required this.peerTag,
    required this.withVideo,
    required this.isWorldStage,
    required this.accent,
    required this.isRu,
    required this.onEndCall,
  });

  @override
  State<DaskayCallOverlay> createState() => _DaskayCallOverlayState();
}

class _DaskayCallOverlayState extends State<DaskayCallOverlay> {
  bool _muted = false;
  bool _speaker = true;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF06070D),
      body: Stack(
        children: [
          DaskayLivingBackground(
            bgColor: const Color(0xFF06070D),
            accent: widget.accent,
            style: 3,
            isLight: false,
            phase: 0.5,
          ),
          SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: DaskayGlassBox(
                    accent: widget.accent,
                    radius: 24,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const DaskayLiveSymbol(symbolType: 'sun', size: 18),
                        const SizedBox(width: 8),
                        Text(
                          widget.isWorldStage
                              ? (widget.isRu ? 'Мировой голосовой эфир' : 'World Voice Stage')
                              : (widget.isRu ? 'Живой перевод речи активен' : 'Live Voice Translation Active'),
                          style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.w600),
                        ),
                      ],
                    ),
                  ),
                ),
                Column(
                  children: [
                    DaskayMascotAvatar(radius: 52, accent: widget.accent, frameStyle: 2),
                    const SizedBox(height: 16),
                    Text(widget.peerName, style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(widget.peerTag, style: TextStyle(color: widget.accent, fontSize: 14)),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(24, 0, 24, 34),
                  child: DaskayGlassBox(
                    accent: widget.accent,
                    radius: 30,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        IconButton(
                          icon: Icon(_muted ? Icons.mic_off_rounded : Icons.mic_rounded, color: Colors.white, size: 26),
                          onPressed: () => setState(() => _muted = !_muted),
                        ),
                        IconButton(
                          icon: Icon(_speaker ? Icons.volume_up_rounded : Icons.hearing_rounded, color: Colors.white, size: 26),
                          onPressed: () => setState(() => _speaker = !_speaker),
                        ),
                        DaskayButton(
                          accent: const Color(0xFFE11D48),
                          radius: 24,
                          padding: const EdgeInsets.all(14),
                          onTap: widget.onEndCall,
                          child: const Icon(Icons.call_end_rounded, color: Colors.white, size: 26),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

void openHandwriteCanvasSheet({
  required BuildContext context,
  required Color accent,
  required bool isRu,
  required void Function(String recognizedText, String imagePath) onSendResult,
}) {
  final points = <Offset?>[];
  final ctrl = TextEditingController();

  showGeneralDialog(
    context: context,
    barrierDismissible: true,
    barrierLabel: 'Canvas',
    barrierColor: Colors.black54,
    transitionDuration: const Duration(milliseconds: 340),
    transitionBuilder: (_, anim, __, child) {
      final c = CurvedAnimation(parent: anim, curve: Curves.easeOutQuart);
      return FadeTransition(
        opacity: c,
        child: SlideTransition(position: Tween<Offset>(begin: const Offset(0, 0.2), end: Offset.zero).animate(c), child: child),
      );
    },
    pageBuilder: (ctx, _, __) => Align(
      alignment: Alignment.bottomCenter,
      child: Material(
        color: Colors.transparent,
        child: StatefulBuilder(
          builder: (ctx, setLocal) => Container(
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 14),
            child: DaskayGlassBox(
              accent: accent,
              radius: 28,
              blurSigma: 24,
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(isRu ? 'Живой холст' : 'Live Canvas', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      DaskayButton(
                        accent: accent,
                        primary: false,
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        onTap: () => setLocal(() => points.clear()),
                        child: Text(isRu ? 'Очистить' : 'Clear', style: const TextStyle(fontSize: 11)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  GestureDetector(
                    onPanUpdate: (d) => setLocal(() => points.add(d.localPosition)),
                    onPanEnd: (_) => points.add(null),
                    child: Container(
                      height: 170,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.16)),
                      ),
                      child: CustomPaint(painter: _SketchPainter(points: points, color: Colors.white)),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Row(
                    children: [
                      Expanded(
                        child: TextField(
                          controller: ctrl,
                          style: const TextStyle(color: Colors.white, fontSize: 13),
                          decoration: InputDecoration(
                            hintText: isRu ? 'Подпись к рисунку...' : 'Caption...',
                            hintStyle: const TextStyle(color: Colors.white38),
                            border: InputBorder.none,
                          ),
                        ),
                      ),
                      DaskayButton(
                        accent: accent,
                        onTap: () {
                          Navigator.pop(ctx);
                          onSendResult(ctrl.text.trim(), '');
                        },
                        child: Text(isRu ? 'Отправить' : 'Send', style: const TextStyle(fontSize: 12)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

class _SketchPainter extends CustomPainter {
  final List<Offset?> points;
  final Color color;

  _SketchPainter({required this.points, required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final p = Paint()
      ..color = color
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < points.length - 1; i++) {
      if (points[i] != null && points[i + 1] != null) {
        canvas.drawLine(points[i]!, points[i + 1]!, p);
      }
    }
  }

  @override
  bool shouldRepaint(covariant _SketchPainter old) => true;
}
