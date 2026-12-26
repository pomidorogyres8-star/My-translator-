import 'dart:io';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:video_player/video_player.dart';

const List<String> daskayCircleShapeNames = [
  'Круг (TG)',
  'Сквиркл (Liquid)',
  'Кристалл',
  'Сердце',
  'Крылья Серафима',
];

const List<String> daskayCircleFilterNames = [
  'Оригинал',
  'Кибер-Неон',
  'Тёмный винил',
  'Тёплый закат',
  'Ледяной циан',
];

ColorFilter? getDaskayCircleFilter(int idx, Color accent) {
  switch (idx) {
    case 1:
      return ColorFilter.mode(accent.withValues(alpha: 0.30), BlendMode.color);
    case 2:
      return const ColorFilter.matrix([
        0.33, 0.33, 0.33, 0, 0,
        0.33, 0.33, 0.33, 0, 0,
        0.33, 0.33, 0.33, 0, 0,
        0, 0, 0, 1, 0,
      ]);
    case 3:
      return ColorFilter.mode(Colors.deepOrangeAccent.withValues(alpha: 0.25), BlendMode.color);
    case 4:
      return ColorFilter.mode(Colors.cyanAccent.withValues(alpha: 0.28), BlendMode.color);
    default:
      return null;
  }
}

class DaskayVideoCircleWidget extends StatefulWidget {
  final String? videoPath;
  final int shapeIndex;
  final int filterIndex;
  final Color accent;
  final bool isRu;

  const DaskayVideoCircleWidget({
    super.key,
    required this.videoPath,
    required this.shapeIndex,
    required this.filterIndex,
    required this.accent,
    required this.isRu,
  });

  @override
  State<DaskayVideoCircleWidget> createState() => _DaskayVideoCircleWidgetState();
}

class _DaskayVideoCircleWidgetState extends State<DaskayVideoCircleWidget> {
  VideoPlayerController? _ctrl;
  bool _expanded = false;
  bool _muted = true;

  @override
  void initState() {
    super.initState();
    if (widget.videoPath != null && File(widget.videoPath!).existsSync()) {
      _ctrl = VideoPlayerController.file(File(widget.videoPath!))
        ..initialize().then((_) {
          if (mounted) {
            _ctrl!.setLooping(true);
            _ctrl!.setVolume(0.0);
            _ctrl!.play();
            setState(() {});
          }
        });
    }
  }

  @override
  void dispose() {
    _ctrl?.dispose();
    super.dispose();
  }

  Widget _shapedContainer(double size, Widget child) {
    switch (widget.shapeIndex) {
      case 1: // Сквиркл
        return ClipRRect(borderRadius: BorderRadius.circular(size * 0.28), child: child);
      case 2: // Кристалл
        return Transform.rotate(
          angle: pi / 4,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(22),
            child: Transform.rotate(angle: -pi / 4, child: child),
          ),
        );
      case 3: // Сердце-капсула
        return ClipRRect(
          borderRadius: BorderRadius.only(
            topLeft: Radius.circular(size * 0.5),
            topRight: Radius.circular(size * 0.5),
            bottomLeft: Radius.circular(size * 0.45),
            bottomRight: Radius.circular(size * 0.14),
          ),
          child: child,
        );
      default:
        return ClipOval(child: child);
    }
  }

  @override
  Widget build(BuildContext context) {
    final size = _expanded ? 220.0 : 155.0;
    Widget content;

    if (_ctrl != null && _ctrl!.value.isInitialized) {
      content = SizedBox(
        width: size,
        height: size,
        child: FittedBox(
          fit: BoxFit.cover,
          child: SizedBox(
            width: _ctrl!.value.size.width,
            height: _ctrl!.value.size.height,
            child: VideoPlayer(_ctrl!),
          ),
        ),
      );
    } else {
      content = Container(
        width: size,
        height: size,
        color: const Color(0xFF141322),
        child: Icon(Icons.videocam_rounded, color: widget.accent, size: 42),
      );
    }

    final filter = getDaskayCircleFilter(widget.filterIndex, widget.accent);
    if (filter != null) {
      content = ColorFiltered(colorFilter: filter, child: content);
    }

    return GestureDetector(
      onTap: () {
        setState(() {
          _expanded = !_expanded;
          _muted = !_expanded;
        });
        _ctrl?.setVolume(_muted ? 0.0 : 1.0);
      },
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          shape: widget.shapeIndex == 0 || widget.shapeIndex == 4 ? BoxShape.circle : BoxShape.rectangle,
          borderRadius: widget.shapeIndex == 0 || widget.shapeIndex == 4 ? null : BorderRadius.circular(36),
          border: Border.all(color: widget.accent, width: 2.2),
          boxShadow: [BoxShadow(color: widget.accent.withValues(alpha: 0.45), blurRadius: 16)],
        ),
        child: Stack(
          alignment: Alignment.bottomRight,
          children: [
            _shapedContainer(size, content),
            Container(
              margin: const EdgeInsets.all(6),
              padding: const EdgeInsets.all(5),
              decoration: const BoxDecoration(color: Colors.black54, shape: BoxShape.circle),
              child: Icon(_muted ? Icons.volume_off : Icons.volume_up, color: Colors.white, size: 14),
            ),
          ],
        ),
      ),
    );
  }
}

class InAppCallScreen extends StatefulWidget {
  final String roomCode;
  final String userName;
  final bool videoEnabled;
  final Color topColor;
  final bool isRu;

  const InAppCallScreen({
    super.key,
    required this.roomCode,
    required this.userName,
    required this.videoEnabled,
    required this.topColor,
    this.isRu = true,
  });

  @override
  State<InAppCallScreen> createState() => _InAppCallScreenState();
}

class _InAppCallScreenState extends State<InAppCallScreen> {
  late final WebViewController _controller;

  @override
  void initState() {
    super.initState();
    final room = 'DaskayGlobal_${widget.roomCode}';
    final url =
        'https://jit.si{!widget.videoEnabled}';
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..loadRequest(Uri.parse(url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0A0910),
      appBar: AppBar(
        backgroundColor: const Color(0xFF141322),
        foregroundColor: Colors.white,
        title: Text('${widget.isRu ? "Пати-звонок" : "Party Call"} • ${widget.roomCode}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.call_end, color: Colors.redAccent),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: WebViewWidget(controller: _controller),
    );
  }
}
class DaskayStreamWebView extends StatefulWidget {
  final String url;
  final String title;
  final Color topColor;

  const DaskayStreamWebView({
    super.key,
    required this.url,
    required this.title,
    required this.topColor,
  });

  @override
  State<DaskayStreamWebView> createState() => _DaskayStreamWebViewState();
}

class _DaskayStreamWebViewState extends State<DaskayStreamWebView> {
  late final WebViewController _ctrl;

  @override
  void initState() {
    super.initState();
    _ctrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0E0D17))
      ..loadRequest(Uri.parse(widget.url));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0E0D17),
      appBar: AppBar(
        backgroundColor: const Color(0xFF141322),
        foregroundColor: Colors.white,
        title: Text(widget.title, style: const TextStyle(fontSize: 15)),
      ),
      body: WebViewWidget(controller: _ctrl),
    );
  }
}

class InAppMapScreen extends StatelessWidget {
  final double lat;
  final double lng;
  final Color topColor;

  const InAppMapScreen({
    super.key,
    required this.lat,
    required this.lng,
    required this.topColor,
  });

  @override
  Widget build(BuildContext context) {
    final point = LatLng(lat, lng);
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF141322),
        foregroundColor: Colors.white,
        title: const Text('Daskay Geo'),
      ),
      body: FlutterMap(
        options: MapOptions(initialCenter: point, initialZoom: 15),
        children: [
          TileLayer(
            urlTemplate: 'https://openstreetmap.org{z}/{x}/{y}.png',
            userAgentPackageName: 'com.duskay.app',
          ),
          MarkerLayer(
            markers: [
              Marker(
                point: point,
                width: 44,
                height: 44,
                child: Icon(Icons.location_on, color: topColor, size: 42),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class InAppQrScanner extends StatefulWidget {
  final Color topColor;
  const InAppQrScanner({super.key, required this.topColor});

  @override
  State<InAppQrScanner> createState() => _InAppQrScannerState();
}

class _InAppQrScannerState extends State<InAppQrScanner> {
  bool _scanned = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: const Color(0xFF141322),
        foregroundColor: Colors.white,
        title: const Text('QR Scan'),
      ),
      body: MobileScanner(
        onDetect: (capture) {
          if (_scanned) return;
          final raw = capture.barcodes.first.rawValue;
          if (raw != null && raw.isNotEmpty) {
            _scanned = true;
            Navigator.pop(context, raw);
          }
        },
      ),
    );
  }
}
