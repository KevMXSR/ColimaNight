import 'dart:convert';

/// Representa el registro de check-in activo de un usuario en un local nocturno con TTL de 2 horas.
class CheckInRecord {
  final String venueId;
  final String venueName;
  final DateTime checkedInAt;
  final DateTime expiresAt;
  final double distanceMeters;
  final String medalTitle;
  final String medalEmoji;
  final String medalDescription;

  const CheckInRecord({
    required this.venueId,
    required this.venueName,
    required this.checkedInAt,
    required this.expiresAt,
    required this.distanceMeters,
    required this.medalTitle,
    required this.medalEmoji,
    required this.medalDescription,
  });

  /// Crea un nuevo check-in con expiración estricta de 2 horas
  factory CheckInRecord.create({
    required String venueId,
    required String venueName,
    required double distanceMeters,
    required String medalTitle,
    required String medalEmoji,
    required String medalDescription,
    DateTime? now,
  }) {
    final startTime = now ?? DateTime.now();
    return CheckInRecord(
      venueId: venueId,
      venueName: venueName,
      checkedInAt: startTime,
      expiresAt: startTime.add(const Duration(hours: 2)),
      distanceMeters: distanceMeters,
      medalTitle: medalTitle,
      medalEmoji: medalEmoji,
      medalDescription: medalDescription,
    );
  }

  /// Evalúa si el check-in ya caducó respecto a una fecha de referencia
  bool isExpiredAt([DateTime? referenceTime]) {
    final now = referenceTime ?? DateTime.now();
    return now.isAfter(expiresAt);
  }

  /// Evalúa si el check-in ya caducó (más de 2 horas)
  bool get isExpired => isExpiredAt();

  /// Minutos restantes de validez del check-in
  int get remainingMinutes {
    final diff = expiresAt.difference(DateTime.now()).inMinutes;
    return diff > 0 ? diff : 0;
  }

  Map<String, dynamic> toMap() {
    return {
      'venueId': venueId,
      'venueName': venueName,
      'checkedInAt': checkedInAt.toIso8601String(),
      'expiresAt': expiresAt.toIso8601String(),
      'distanceMeters': distanceMeters,
      'medalTitle': medalTitle,
      'medalEmoji': medalEmoji,
      'medalDescription': medalDescription,
    };
  }

  factory CheckInRecord.fromMap(Map<String, dynamic> map) {
    return CheckInRecord(
      venueId: map['venueId'] as String,
      venueName: map['venueName'] as String,
      checkedInAt: DateTime.parse(map['checkedInAt'] as String),
      expiresAt: DateTime.parse(map['expiresAt'] as String),
      distanceMeters: (map['distanceMeters'] as num).toDouble(),
      medalTitle: map['medalTitle'] as String,
      medalEmoji: map['medalEmoji'] as String,
      medalDescription: map['medalDescription'] as String,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory CheckInRecord.fromJson(String source) =>
      CheckInRecord.fromMap(jsonDecode(source) as Map<String, dynamic>);
}
