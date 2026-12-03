class MobileSession {
  const MobileSession({
    required this.id,
    required this.status,
    required this.startedAt,
    required this.endedAt,
    required this.distanceKm,
    required this.pointsCount,
    required this.lastPointAt,
    required this.lastBattery,
    required this.endReason,
  });

  final int id;
  final String status;
  final DateTime startedAt;
  final DateTime? endedAt;
  final double distanceKm;
  final int pointsCount;
  final DateTime? lastPointAt;
  final int? lastBattery;
  final String? endReason;

  factory MobileSession.fromJson(Map<String, dynamic> json) {
    return MobileSession(
      id: json['id'] as int,
      status: '${json['status']}',
      startedAt: DateTime.parse('${json['started_at']}'),
      endedAt: json['ended_at'] == null ? null : DateTime.tryParse('${json['ended_at']}'),
      distanceKm: (json['distance_km'] as num?)?.toDouble() ?? 0,
      pointsCount: (json['points_count'] as int?) ?? 0,
      lastPointAt: json['last_point_at'] == null ? null : DateTime.tryParse('${json['last_point_at']}'),
      lastBattery: json['last_battery'] as int?,
      endReason: json['end_reason'] as String?,
    );
  }

  bool get isActive => status == 'active';
}

class MobileMy {
  const MobileMy({
    required this.employeeId,
    required this.employeeName,
    required this.permit,
    required this.session,
    required this.canStart,
    required this.reason,
    required this.retentionDays,
  });

  final int employeeId;
  final String employeeName;
  final MobilePermit? permit;
  final MobileSession? session;
  final bool canStart;
  final String? reason;
  final int retentionDays;

  factory MobileMy.fromJson(Map<String, dynamic> json) {
    final emp = (json['employee'] as Map?)?.cast<String, dynamic>() ?? {};
    final permit = json['permit'] == null
        ? null
        : MobilePermit.fromJson((json['permit'] as Map).cast<String, dynamic>());
    final session = json['session'] == null
        ? null
        : MobileSession.fromJson((json['session'] as Map).cast<String, dynamic>());
    final privacy = (json['privacy'] as Map?)?.cast<String, dynamic>() ?? {};
    return MobileMy(
      employeeId: emp['id'] as int? ?? 0,
      employeeName: '${emp['name'] ?? ''}',
      permit: permit,
      session: session,
      canStart: json['can_start'] == true,
      reason: json['reason'] as String?,
      retentionDays: (privacy['retention_days'] as int?) ?? 30,
    );
  }
}

class MobilePermit {
  const MobilePermit({
    required this.enabled,
    required this.intervalS,
    required this.windowStart,
    required this.windowEnd,
    required this.consentAt,
  });

  final bool enabled;
  final int intervalS;
  final String windowStart;
  final String windowEnd;
  final DateTime? consentAt;

  factory MobilePermit.fromJson(Map<String, dynamic> json) {
    return MobilePermit(
      enabled: json['enabled'] == true,
      intervalS: (json['interval_s'] as int?) ?? 60,
      windowStart: '${json['window_start'] ?? '08:00'}',
      windowEnd: '${json['window_end'] ?? '20:00'}',
      consentAt: json['consent_at'] == null ? null : DateTime.tryParse('${json['consent_at']}'),
    );
  }

  bool get hasConsent => consentAt != null;
}

class TrackPoint {
  const TrackPoint({
    required this.lat,
    required this.lng,
    required this.accuracy,
    required this.speed,
    required this.heading,
    required this.at,
  });

  final double lat;
  final double lng;
  final double? accuracy;
  final double? speed;
  final double? heading;
  final DateTime at;

  Map<String, dynamic> toJson() => {
        'lat': lat,
        'lng': lng,
        'accuracy': accuracy,
        'speed': speed,
        'heading': heading,
        'at': at.toUtc().toIso8601String(),
      };
}

class CameraStationInfo {
  const CameraStationInfo({
    required this.name,
    required this.kind,
    required this.branch,
    required this.location,
    required this.interval,
  });

  final String name;
  final String kind;
  final String? branch;
  final String? location;
  final int interval;

  factory CameraStationInfo.fromJson(Map<String, dynamic> json) {
    return CameraStationInfo(
      name: '${json['name']}',
      kind: '${json['kind']}',
      branch: json['branch'] as String?,
      location: json['location'] as String?,
      interval: (json['interval'] as int?) ?? 60,
    );
  }
}
