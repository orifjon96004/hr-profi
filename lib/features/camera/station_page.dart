import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:image/image.dart' as img;
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/api_client.dart';
import '../../core/error_text.dart';
import '../../core/theme.dart';
import '../../models/mobile.dart';

class StationPage extends StatefulWidget {
  const StationPage({super.key, required this.token});

  final String token;

  @override
  State<StationPage> createState() => _StationPageState();
}

class _StationPageState extends State<StationPage> with WidgetsBindingObserver {
  CameraStationInfo? _info;
  String? _error;
  bool _loading = true;
  bool _on = false;
  bool _live = false;
  bool _wantOn = false;
  DateTime? _last;
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  int _cameraIndex = 0;
  Timer? _timer;
  bool _sending = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _bootstrap();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    unawaited(_controller?.dispose());
    unawaited(WakelockPlus.disable());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (!_wantOn) return;
    if (state == AppLifecycleState.resumed) {
      unawaited(_startCamera());
    } else if (state == AppLifecycleState.inactive || state == AppLifecycleState.paused) {
      unawaited(_pauseCamera());
    }
  }

  Future<void> _bootstrap() async {
    try {
      final raw = await context.read<ApiClient>().get<Map<String, dynamic>>(
            '/api/v1/public/camera/${widget.token}',
          );
      _info = CameraStationInfo.fromJson(raw);
      _cameras = await availableCameras();
      final prefs = await SharedPreferences.getInstance();
      final facing = prefs.getString('cam-station:${widget.token}:facing') ?? 'environment';
      _cameraIndex = _pickCamera(facing);
      final auto = prefs.getString('cam-station:${widget.token}:auto');
      setState(() => _loading = false);
      if (auto != '0') {
        await _startSharing();
      }
    } catch (e) {
      setState(() {
        _loading = false;
        _error = errorText(e);
      });
    }
  }

  int _pickCamera(String facing) {
    if (_cameras.isEmpty) return 0;
    final wantBack = facing != 'user';
    final idx = _cameras.indexWhere(
      (c) => wantBack
          ? c.lensDirection == CameraLensDirection.back
          : c.lensDirection == CameraLensDirection.front,
    );
    return idx >= 0 ? idx : 0;
  }

  Future<void> _startSharing() async {
    setState(() {
      _wantOn = true;
      _error = null;
    });
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cam-station:${widget.token}:auto', '1');
    await WakelockPlus.enable();
    await _startCamera();
    _schedule(false, delayMs: 1500);
  }

  Future<void> _startCamera() async {
    if (_cameras.isEmpty) {
      setState(() => _error = 'Kamera topilmadi');
      return;
    }
    await _pauseCamera();
    final cam = _cameras[_cameraIndex];
    final controller = CameraController(
      cam,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.jpeg,
    );
    try {
      await controller.initialize();
      if (!mounted) {
        await controller.dispose();
        return;
      }
      setState(() {
        _controller = controller;
        _on = true;
      });
    } catch (_) {
      setState(() => _error = 'Kameraga ruxsat berilmadi');
    }
  }

  Future<void> _pauseCamera() async {
    _timer?.cancel();
    final c = _controller;
    _controller = null;
    if (c != null) {
      await c.dispose();
    }
    if (mounted) setState(() => _on = false);
  }

  Future<void> _stopSharing({bool notify = true}) async {
    final api = notify && mounted ? context.read<ApiClient>() : null;
    _wantOn = false;
    _timer?.cancel();
    await _pauseCamera();
    await WakelockPlus.disable();
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cam-station:${widget.token}:auto', '0');
    if (api != null) {
      try {
        await api.post('/api/v1/public/camera/${widget.token}/stop');
      } catch (_) {
        /* oflayn bo'lishi mumkin */
      }
    }
    if (mounted) {
      setState(() {
        _live = false;
        _last = null;
      });
    }
  }

  Future<void> _switchCamera() async {
    if (_cameras.length < 2) return;
    _cameraIndex = (_cameraIndex + 1) % _cameras.length;
    final facing = _cameras[_cameraIndex].lensDirection == CameraLensDirection.front ? 'user' : 'environment';
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('cam-station:${widget.token}:facing', facing);
    if (_wantOn) await _startCamera();
  }

  void _schedule(bool fast, {int? delayMs}) {
    _timer?.cancel();
    final ms = delayMs ?? (fast ? 1500 : (_info?.interval ?? 60) * 1000);
    _timer = Timer(Duration(milliseconds: ms), () => unawaited(_tick()));
  }

  Future<void> _tick() async {
    if (!_wantOn || _sending) {
      if (_wantOn) _schedule(_live);
      return;
    }
    _sending = true;
    var nextLive = false;
    final api = context.read<ApiClient>();
    try {
      final snap = await _snapshot(fast: _live);
      final res = await api.post<Map<String, dynamic>>(
        '/api/v1/public/camera/${widget.token}/beat',
        data: {
          'device': 'hr-profi-flutter',
          'snapshot': snap,
        },
      );
      nextLive = res['live'] == true;
      if (mounted) {
        setState(() {
          _live = nextLive;
          _last = DateTime.now();
          _error = null;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _error = errorText(e));
    } finally {
      _sending = false;
      if (_wantOn) _schedule(nextLive);
    }
  }

  Future<String?> _snapshot({required bool fast}) async {
    final c = _controller;
    if (c == null || !c.value.isInitialized) return null;
    try {
      final file = await c.takePicture();
      final bytes = await file.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (decoded == null) return null;
      final targetW = fast ? 640 : 480;
      final resized = img.copyResize(decoded, width: targetW);
      final jpg = img.encodeJpg(resized, quality: fast ? 55 : 60);
      return 'data:image/jpeg;base64,${base64Encode(Uint8List.fromList(jpg))}';
    } catch (_) {
      return null;
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(_info?.name ?? 'Kamera stansiya'),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: Colors.white))
          : _info == null
              ? Center(child: Text(_error ?? 'Topilmadi', style: const TextStyle(color: Colors.white)))
              : Column(
                  children: [
                    Expanded(
                      child: Stack(
                        fit: StackFit.expand,
                        children: [
                          if (_controller != null && _controller!.value.isInitialized)
                            CameraPreview(_controller!)
                          else
                            Container(
                              color: const Color(0xFF111111),
                              alignment: Alignment.center,
                              child: Text(
                                _on ? 'Kamera ochilmoqda…' : 'Kamera o‘chiq',
                                style: const TextStyle(color: Colors.white70),
                              ),
                            ),
                          Positioned(
                            left: 16,
                            right: 16,
                            top: 16,
                            child: Container(
                              padding: const EdgeInsets.all(12),
                              decoration: BoxDecoration(
                                color: Colors.black.withValues(alpha: 0.55),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    _info!.name,
                                    style: GoogleFonts.manrope(color: Colors.white, fontWeight: FontWeight.w700),
                                  ),
                                  Text(
                                    [
                                      if (_info!.branch != null) _info!.branch!,
                                      if (_info!.location != null) _info!.location!,
                                    ].join(' · '),
                                    style: const TextStyle(color: Colors.white70, fontSize: 12),
                                  ),
                                  const SizedBox(height: 6),
                                  Row(
                                    children: [
                                      Icon(Icons.circle, size: 10, color: _on ? (_live ? Colors.orange : Colors.greenAccent) : Colors.white38),
                                      const SizedBox(width: 6),
                                      Text(
                                        !_on
                                            ? 'To‘xtatilgan'
                                            : _live
                                                ? 'Jonli rejim (~1.5s)'
                                                : 'Oddiy rejim',
                                        style: const TextStyle(color: Colors.white, fontSize: 12),
                                      ),
                                      const Spacer(),
                                      if (_last != null)
                                        Text(
                                          '${_last!.hour.toString().padLeft(2, '0')}:${_last!.minute.toString().padLeft(2, '0')}:${_last!.second.toString().padLeft(2, '0')}',
                                          style: const TextStyle(color: Colors.white70, fontSize: 12),
                                        ),
                                    ],
                                  ),
                                  if (_error != null)
                                    Padding(
                                      padding: const EdgeInsets.only(top: 6),
                                      child: Text(_error!, style: const TextStyle(color: Color(0xFFFFB4A8), fontSize: 12)),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    SafeArea(
                      top: false,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
                        child: Row(
                          children: [
                            Expanded(
                              child: _on
                                  ? FilledButton.icon(
                                      style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
                                      onPressed: () => _stopSharing(),
                                      icon: const Icon(Icons.stop),
                                      label: const Text('To‘xtatish'),
                                    )
                                  : FilledButton.icon(
                                      onPressed: _startSharing,
                                      icon: const Icon(Icons.videocam),
                                      label: const Text('Ulash'),
                                    ),
                            ),
                            const SizedBox(width: 10),
                            IconButton.filledTonal(
                              onPressed: _cameras.length > 1 ? _switchCamera : null,
                              icon: const Icon(Icons.cameraswitch),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
    );
  }
}
