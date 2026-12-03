import 'dart:async';

import 'package:battery_plus/battery_plus.dart';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:wakelock_plus/wakelock_plus.dart';

import '../../core/api_client.dart';
import '../../models/mobile.dart';

enum TrackerState { waiting, tracking, denied, unavailable, offline, closed }

class TrackerService extends ChangeNotifier {
  TrackerService(this.api);

  final ApiClient api;

  TrackerState state = TrackerState.waiting;
  TrackPoint? last;
  int? battery;
  int sent = 0;
  int queued = 0;

  final List<TrackPoint> _queue = [];
  StreamSubscription<Position>? _sub;
  Timer? _timer;
  bool _active = false;
  VoidCallback? onClosed;

  Future<void> start({required int intervalS, VoidCallback? onClosed}) async {
    await stop(notifyServer: false);
    this.onClosed = onClosed;
    _active = true;
    state = TrackerState.waiting;
    notifyListeners();

    final permission = await Geolocator.checkPermission();
    var perm = permission;
    if (perm == LocationPermission.denied) {
      perm = await Geolocator.requestPermission();
    }
    if (perm == LocationPermission.denied || perm == LocationPermission.deniedForever) {
      state = TrackerState.denied;
      notifyListeners();
      return;
    }
    final service = await Geolocator.isLocationServiceEnabled();
    if (!service) {
      state = TrackerState.unavailable;
      notifyListeners();
      return;
    }

    await WakelockPlus.enable();
    final settings = LocationSettings(
      accuracy: LocationAccuracy.high,
      distanceFilter: 5,
    );
    _sub = Geolocator.getPositionStream(locationSettings: settings).listen(
      (pos) {
        final p = TrackPoint(
          lat: pos.latitude,
          lng: pos.longitude,
          accuracy: pos.accuracy,
          speed: pos.speed >= 0 ? (pos.speed * 3.6 * 10).roundToDouble() / 10 : null,
          heading: pos.heading.isNaN ? null : pos.heading,
          at: pos.timestamp,
        );
        _queue.add(p);
        if (_queue.length > 2000) {
          _queue.removeRange(0, _queue.length - 2000);
        }
        last = p;
        queued = _queue.length;
        if (state != TrackerState.offline && state != TrackerState.closed) {
          state = TrackerState.tracking;
        }
        notifyListeners();
      },
      onError: (_) {
        state = TrackerState.unavailable;
        notifyListeners();
      },
    );

    final secs = intervalS < 15 ? 15 : intervalS;
    _timer = Timer.periodic(Duration(seconds: secs), (_) => unawaited(flush()));
    unawaited(Future<void>.delayed(const Duration(seconds: 2), flush));
  }

  Future<void> flush() async {
    if (!_active) return;
    final bat = Battery();
    int? level;
    bool? charging;
    try {
      level = await bat.batteryLevel;
      charging = (await bat.batteryState) == BatteryState.charging;
      battery = level;
    } catch (_) {
      /* qurilmada Battery API bo'lmasligi mumkin */
    }

    final batch = _queue.take(100).toList();
    try {
      final res = await api.post<Map<String, dynamic>>(
        '/api/v1/mobile/my/points',
        data: {
          'points': batch.map((e) => e.toJson()).toList(),
          'device': {
            'battery': level,
            'charging': charging,
            'permission': state == TrackerState.denied ? 'denied' : 'granted',
            'gps_enabled': state != TrackerState.unavailable,
          },
        },
      );
      final saved = (res['saved'] as int?) ?? 0;
      if (batch.isNotEmpty) {
        _queue.removeRange(0, batch.length.clamp(0, _queue.length));
      }
      sent += saved;
      queued = _queue.length;
      if (state == TrackerState.offline) state = TrackerState.tracking;
      notifyListeners();
      if (_queue.isNotEmpty) unawaited(flush());
    } on ApiException catch (e) {
      if (e.code == 'session_closed' || e.code == 'no_session') {
        state = TrackerState.closed;
        notifyListeners();
        onClosed?.call();
        await stop(notifyServer: false);
      } else {
        state = TrackerState.offline;
        notifyListeners();
      }
    } catch (_) {
      state = TrackerState.offline;
      notifyListeners();
    }
  }

  Future<void> stop({bool notifyServer = true}) async {
    _active = false;
    await _sub?.cancel();
    _sub = null;
    _timer?.cancel();
    _timer = null;
    await WakelockPlus.disable();
    if (state != TrackerState.closed) {
      state = TrackerState.waiting;
    }
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(stop(notifyServer: false));
    super.dispose();
  }
}
