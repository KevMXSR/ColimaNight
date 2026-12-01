/// Franjas horarias utilizadas para adaptar el tono y vocabulario de ColimaNight.
enum DayPeriodSegment {
  /// 06:00 AM - 11:59 AM
  morning,

  /// 12:00 PM - 5:59 PM (12:00 - 17:59 hrs)
  afternoon,

  /// 6:00 PM - 5:59 AM (18:00 - 05:59 hrs)
  night,
}

/// Centraliza el contexto horario (mañana, tarde y noche) con corte nocturno a las 6:00 PM (18:00).
class ColimaTimeContext {
  ColimaTimeContext._();

  static const int nightCutoffHour = 18; // 6:00 PM

  /// Evalúa la franja horaria actual o respecto a [referenceTime] para pruebas deterministas.
  static DayPeriodSegment currentPeriod([DateTime? referenceTime]) {
    final hour = (referenceTime ?? DateTime.now()).hour;
    if (hour >= 6 && hour < 12) return DayPeriodSegment.morning;
    if (hour >= 12 && hour < nightCutoffHour) return DayPeriodSegment.afternoon;
    return DayPeriodSegment.night;
  }

  /// Etiqueta del apartado de pulso comunitario dentro del detalle del establecimiento.
  static String pulseSectionLabel([DateTime? referenceTime]) {
    switch (currentPeriod(referenceTime)) {
      case DayPeriodSegment.morning:
        return 'El pulso del momento:';
      case DayPeriodSegment.afternoon:
        return 'Cómo va la tarde:';
      case DayPeriodSegment.night:
        return 'El pulso de la noche:';
    }
  }

  /// Encabezado dinámico de la sección principal en DiscoveryFeedView.
  static String exploreFeedTitle([DateTime? referenceTime]) {
    switch (currentPeriod(referenceTime)) {
      case DayPeriodSegment.morning:
        return 'EXPLORA EL MOMENTO';
      case DayPeriodSegment.afternoon:
        return 'EXPLORA ESTA TARDE';
      case DayPeriodSegment.night:
        return 'EXPLORA LA NOCHE';
    }
  }

  /// Titular de la tarjeta protagonista "Estoy aquí" según concurrencia y franja horaria.
  static String checkInHeadline(
    String venueName,
    int livePresence, {
    DateTime? referenceTime,
  }) {
    final period = currentPeriod(referenceTime);
    if (livePresence >= 20) {
      switch (period) {
        case DayPeriodSegment.morning:
          return '🔥 ¡Ambiente al 100 ahora! $livePresence+ personas aquí';
        case DayPeriodSegment.afternoon:
          return '🔥 ¡Tarde prendida! $livePresence+ personas aquí';
        case DayPeriodSegment.night:
          return '🔥 ¡Noche encendida! $livePresence+ personas aquí';
      }
    }
    if (livePresence >= 5) {
      switch (period) {
        case DayPeriodSegment.morning:
          return '✨ El lugar está tomando ritmo ahorita';
        case DayPeriodSegment.afternoon:
          return '✨ La tarde está tomando ritmo';
        case DayPeriodSegment.night:
          return '✨ Ambiente tomando ritmo ahorita';
      }
    }
    if (livePresence > 0) {
      switch (period) {
        case DayPeriodSegment.morning:
          return '👋 Primeros asistentes disfrutando ahora';
        case DayPeriodSegment.afternoon:
          return '👋 Primeros asistentes disfrutando la tarde';
        case DayPeriodSegment.night:
          return '👋 Primeros asistentes disfrutando hoy';
      }
    }
    return '¿Ya llegaste a $venueName?';
  }
}
