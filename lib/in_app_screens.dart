import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

// Экран аудио- и видеозвонков прямо ВНУТРИ приложения Duskay
class InAppCallScreen extends StatefulWidget {
  final String roomCode;
  final bool isVideo;
  final Color topColor;

  const InAppCallScreen({
    super.key,
    required this.roomCode,
    required this.isVideo,
    required this.topColor,
  });

  @override
  State<InAppCallScreen> createState() => _InAppCallScreenState();
}

class _InAppCallScreenState extends State<InAppCallScreen> {
  late final WebViewController _ctrl;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    final clean = widget.roomCode.replaceAll(RegExp(r'[^a-zA-Z0-9]'), '');
    final videoMuted = widget.isVideo ? 'false' : 'true';
    final host = ['meet', 'jit', 'si'].join('.');
    final uri = Uri.parse(
      'https://$host/duskay-$clean#config.startWithVideoMuted=$videoMuted&config.prejoinPageEnabled=false&config.transcribingEnabled=true',
    );

    _ctrl = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (_) {
            if (mounted) setState(() => _loading = false);
          },
        ),
      )
      ..loadRequest(uri);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: widget.topColor,
        foregroundColor: Colors.white,
        title: Text('${widget.isVideo ? "Видеозвонок" : "Аудиозвонок"} • ${widget.roomCode}'),
        actions: [
          IconButton(
            icon: const Icon(Icons.call_end, color: Colors.redAccent),
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: Stack(
        children: [
          WebViewWidget(controller: _ctrl),
          if (_loading)
            const Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircularProgressIndicator(),
                  SizedBox(height: 12),
                  Text('Подключаем защищённую комнату...'),
                ],
              ),
            ),
        ],
      ),
    );
  }
}

// Экран встроенной интерактивной карты прямо ВНУТРИ Duskay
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
    final osmHost = ['tile', 'openstreetmap', 'org'].join('.');
    return Scaffold(
      appBar: AppBar(
        backgroundColor: topColor,
        foregroundColor: Colors.white,
        title: const Text('Геолокация на карте 📍'),
      ),
      body: FlutterMap(
        options: MapOptions(initialCenter: point, initialZoom: 15.5),
        children: [
          TileLayer(
            urlTemplate: 'https://$osmHost/{z}/{x}/{y}.png',
            userAgentPackageName: 'com.duskay.app',
          ),
          MarkerLayer(
            markers: [
              Marker(
                point: point,
                width: 50,
                height: 50,
                child: const Icon(Icons.location_pin, color: Colors.red, size: 46),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
