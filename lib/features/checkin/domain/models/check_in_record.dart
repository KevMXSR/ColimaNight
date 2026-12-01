import 'dart:convert';

/// Etiqueta opcional de ambiente en 1 toque compartida tras confirmar "Estoy aquí".
enum CheckInQuickVibe {
  prendido(
    id: 'prendido',
    emoji: '🔥',
    label: 'Prendido',
    description: 'Buen ambiente ahora',
  ),
  tranquilo(
    id: 'tranquilo',
    emoji: '🍸',
    label: 'Tranquilo',
    description: 'Ideal para platicar',
  ),
  musicaTop(
    id: 'musica_top',
    emoji: '🎵',
    label: 'Música top',
    description: 'Gran selección musical',
  ),
  hayFila(
    id: 'hay_fila',
    emoji: '⏳',
    label: 'Hay fila',
    description: 'Espera moderada en puerta',
  );

  final String id;
  final String emoji;
  final String label;
  final String description;

  const CheckInQuickVibe({
    required this.id,
    required this.emoji,
    required this.label,
    required this.description,
  });

  static CheckInQuickVibe? fromId(String? id) {
    if (id == null) return null;
    for (final item in values) {
      if (item.id == id) return item;
    }
    return null;
  }
}

/// Representa el registro de presencia voluntaria ("Estoy aquí") de un usuario con TTL de 2 horas.
class CheckInRecord {
  final String venueId;
  final String venueName;
  final DateTime checkedInAt;
  final DateTime expiresAt;
  final double distanceMeters;
  final String medalTitle;
  final String medalEmoji;
  final String medalDescription;
  final String? quickVibeTag;

  const CheckInRecord({
    required this.venueId,
    required this.venueName,
    required this.checkedInAt,
    required this.expiresAt,
    required this.distanceMeters,
    required this.medalTitle,
    required this.medalEmoji,
    required this.medalDescription,
    this.quickVibeTag,
  });

  CheckInQuickVibe? get parsedQuickVibe => CheckInQuickVibe.fromId(quickVibeTag);

  /// Crea un nuevo check-in con expiración estricta de 2 horas
  factory CheckInRecord.create({
    required String venueId,
    required String venueName,
    required double distanceMeters,
    required String medalTitle,
    required String medalEmoji,
    required String medalDescription,
    String? quickVibeTag,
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
      quickVibeTag: quickVibeTag,
    );
  }

  CheckInRecord copyWith({
    String? venueId,
    String? venueName,
    DateTime? checkedInAt,
    DateTime? expiresAt,
    double? distanceMeters,
    String? medalTitle,
    String? medalEmoji,
    String? medalDescription,
    String? quickVibeTag,
  }) {
    return CheckInRecord(
      venueId: venueId ?? this.venueId,
      venueName: venueName ?? this.venueName,
      checkedInAt: checkedInAt ?? this.checkedInAt,
      expiresAt: expiresAt ?? this.expiresAt,
      distanceMeters: distanceMeters ?? this.distanceMeters,
      medalTitle: medalTitle ?? this.medalTitle,
      medalEmoji: medalEmoji ?? this.medalEmoji,
      medalDescription: medalDescription ?? this.medalDescription,
      quickVibeTag: quickVibeTag ?? this.quickVibeTag,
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
      'quickVibeTag': quickVibeTag,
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
      quickVibeTag: map['quickVibeTag'] as String?,
    );
  }

  String toJson() => jsonEncode(toMap());

  factory CheckInRecord.fromJson(String source) =>
      CheckInRecord.fromMap(jsonDecode(source) as Map<String, dynamic>);
}
