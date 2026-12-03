import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';

import '../../core/api_client.dart';
import '../../core/auth_state.dart';
import '../../core/error_text.dart';
import '../../core/theme.dart';
import '../../models/mobile.dart';
import 'tracker_service.dart';

class MyDayPage extends StatefulWidget {
  const MyDayPage({super.key});

  @override
  State<MyDayPage> createState() => _MyDayPageState();
}

class _MyDayPageState extends State<MyDayPage> {
  MobileMy? _data;
  String? _error;
  bool _loading = true;
  bool _busy = false;
  bool _sosSent = false;
  late final TrackerService _tracker;

  @override
  void initState() {
    super.initState();
    _tracker = TrackerService(context.read<ApiClient>());
    _tracker.addListener(_onTracker);
    WidgetsBinding.instance.addPostFrameCallback((_) => _load());
  }

  void _onTracker() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _tracker.removeListener(_onTracker);
    _tracker.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final auth = context.read<AuthState>();
    if (!auth.user!.canMobileOwn) {
      setState(() {
        _loading = false;
        _error = 'Sizda mobile.own ruxsati yo‘q';
      });
      return;
    }
    try {
      final raw = await context.read<ApiClient>().get<Map<String, dynamic>>('/api/v1/mobile/my');
      final data = MobileMy.fromJson(raw);
      setState(() => _data = data);
      if (data.session?.isActive == true) {
        await _tracker.start(
          intervalS: data.permit?.intervalS ?? 60,
          onClosed: () => _load(),
        );
      } else {
        await _tracker.stop(notifyServer: false);
      }
    } catch (e) {
      setState(() => _error = errorText(e));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<Position?> _pos() async {
    try {
      final perm = await Geolocator.checkPermission();
      var p = perm;
      if (p == LocationPermission.denied) p = await Geolocator.requestPermission();
      if (p == LocationPermission.denied || p == LocationPermission.deniedForever) return null;
      return Geolocator.getCurrentPosition(locationSettings: const LocationSettings(accuracy: LocationAccuracy.high));
    } catch (_) {
      return null;
    }
  }

  Future<void> _consent() async {
    final api = context.read<ApiClient>();
    setState(() => _busy = true);
    try {
      await api.post('/api/v1/mobile/my/consent');
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorText(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _revoke() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Rozilikni bekor qilish'),
        content: const Text('Kuzatuv to‘xtaydi. Davom etasizmi?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Yo‘q')),
          TextButton(onPressed: () => Navigator.pop(ctx, true), child: const Text('Ha')),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final api = context.read<ApiClient>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      await api.delete('/api/v1/mobile/my/consent');
      await _load();
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorText(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _start() async {
    final api = context.read<ApiClient>();
    setState(() => _busy = true);
    try {
      final pos = await _pos();
      await api.post(
        '/api/v1/mobile/my/start',
        data: {
          'lat': pos?.latitude,
          'lng': pos?.longitude,
          'permission': pos == null ? 'denied' : 'granted',
          'battery': _tracker.battery,
        },
      );
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorText(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _stop() async {
    final api = context.read<ApiClient>();
    setState(() => _busy = true);
    try {
      final pos = await _pos();
      await api.post(
        '/api/v1/mobile/my/stop',
        data: {'lat': pos?.latitude, 'lng': pos?.longitude},
      );
      await _tracker.stop(notifyServer: false);
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(errorText(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _sos() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('SOS'),
        content: const Text('Favqulodda signal menejerlarga yuboriladi.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx, false), child: const Text('Bekor')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('Yuborish'),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    final api = context.read<ApiClient>();
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _busy = true);
    try {
      final pos = await _pos();
      await api.post(
        '/api/v1/mobile/my/sos',
        data: {
          'lat': pos?.latitude ?? _tracker.last?.lat,
          'lng': pos?.longitude ?? _tracker.last?.lng,
          'battery': _tracker.battery,
        },
      );
      setState(() => _sosSent = true);
    } catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(errorText(e))));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _reasonText(MobileMy m) {
    return switch (m.reason) {
      'no_permit' => 'Sizga ko‘chma kuzatuv ruxsati berilmagan.',
      'consent_required' => 'Avval maxfiylik roziligini bering.',
      'outside_hours' => 'Hozir ish oynasi tashqarisida (${m.permit?.windowStart}–${m.permit?.windowEnd}).',
      _ => 'Ish kunini boshlashingiz mumkin.',
    };
  }

  String _trackerLabel() {
    return switch (_tracker.state) {
      TrackerState.waiting => 'Kutilmoqda',
      TrackerState.tracking => 'Kuzatuv faol',
      TrackerState.denied => 'Joylashuv ruxsati yo‘q',
      TrackerState.unavailable => 'GPS mavjud emas',
      TrackerState.offline => 'Tarmoq yo‘q — navbatda',
      TrackerState.closed => 'Sessiya yopildi',
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Mening ish kunim'),
        actions: [
          IconButton(onPressed: _loading ? null : _load, icon: const Icon(Icons.refresh)),
        ],
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator())
          : _error != null && _data == null
              ? Center(child: Padding(padding: const EdgeInsets.all(24), child: Text(_error!, textAlign: TextAlign.center)))
              : RefreshIndicator(
                  onRefresh: _load,
                  child: ListView(
                    padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                    children: [
                      Text(
                        _data!.employeeName,
                        style: GoogleFonts.manrope(fontSize: 20, fontWeight: FontWeight.w700),
                      ),
                      const SizedBox(height: 12),
                      if (_data!.reason == 'no_permit')
                        _card(child: Text(_reasonText(_data!), style: const TextStyle(color: Colors.black54))),
                      if (_data!.permit != null) ...[
                        _card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  const Icon(Icons.shield_outlined, color: AppTheme.sky),
                                  const SizedBox(width: 8),
                                  Text('Maxfiylik', style: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 16)),
                                ],
                              ),
                              const SizedBox(height: 10),
                              Text('• Faqat ${_data!.permit!.windowStart}–${_data!.permit!.windowEnd} oralig‘ida'),
                              Text('• Faqat ish kuni sessiyasi davomida'),
                              Text('• Saqlash muddati: ${_data!.retentionDays} kun'),
                              const SizedBox(height: 12),
                              if (_data!.permit!.hasConsent)
                                Row(
                                  children: [
                                    const Chip(
                                      label: Text('Rozilik berilgan'),
                                      backgroundColor: Color(0xFFD9F2E5),
                                    ),
                                    const Spacer(),
                                    TextButton(
                                      onPressed: _busy ? null : _revoke,
                                      child: const Text('Bekor qilish', style: TextStyle(color: AppTheme.danger)),
                                    ),
                                  ],
                                )
                              else
                                FilledButton(
                                  onPressed: _busy ? null : _consent,
                                  child: const Text('Rozilik beraman'),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (_data!.permit?.hasConsent == true && _data!.session == null)
                        _card(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Text(_reasonText(_data!), style: const TextStyle(color: Colors.black54)),
                              const SizedBox(height: 12),
                              FilledButton.icon(
                                onPressed: (!_data!.canStart || _busy) ? null : _start,
                                icon: const Icon(Icons.play_arrow),
                                label: const Text('Ish kunini boshlash'),
                              ),
                            ],
                          ),
                        ),
                      if (_data!.session != null) ...[
                        _card(
                          tint: true,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text('Ish kuni faol', style: GoogleFonts.manrope(fontWeight: FontWeight.w700, fontSize: 16)),
                                  ),
                                  const Chip(label: Text('Jonli'), backgroundColor: Color(0xFFFFF0C2)),
                                ],
                              ),
                              const SizedBox(height: 8),
                              Text(_trackerLabel()),
                              if (_tracker.last != null)
                                Text(
                                  '${_tracker.last!.lat.toStringAsFixed(5)}, ${_tracker.last!.lng.toStringAsFixed(5)}'
                                  ' · yuborildi ${_tracker.sent}, navbat ${_tracker.queued}',
                                  style: const TextStyle(fontSize: 12, color: Colors.black54),
                                ),
                              Text(
                                'Batareya: ${_tracker.battery == null ? 'noma’lum' : '${_tracker.battery}%'}',
                                style: const TextStyle(fontSize: 12, color: Colors.black54),
                              ),
                              const SizedBox(height: 12),
                              OutlinedButton.icon(
                                onPressed: _busy ? null : _stop,
                                icon: const Icon(Icons.stop),
                                label: const Text('Ish kunini tugatish'),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (_data!.permit?.hasConsent == true) ...[
                        FilledButton.icon(
                          style: FilledButton.styleFrom(backgroundColor: AppTheme.danger),
                          onPressed: _busy ? null : _sos,
                          icon: const Icon(Icons.sos),
                          label: const Text('SOS'),
                        ),
                        if (_sosSent)
                          const Padding(
                            padding: EdgeInsets.only(top: 8),
                            child: Text('SOS yuborildi', textAlign: TextAlign.center, style: TextStyle(color: AppTheme.success)),
                          ),
                      ],
                    ],
                  ),
                ),
    );
  }

  Widget _card({required Widget child, bool tint = false}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tint ? const Color(0xFFE7F5EE) : Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppTheme.mist),
      ),
      child: child,
    );
  }
}
