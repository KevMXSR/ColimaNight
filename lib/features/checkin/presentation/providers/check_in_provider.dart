import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../../core/constants/colima_geo_constants.dart';
import '../../../geolocation/services/colima_location_service.dart';
import '../../../venues/domain/models/venue_model.dart';
import '../../../venues/presentation/providers/venue_providers.dart';
import '../../domain/models/check_in_record.dart';

class CheckInState {
  final CheckInRecord? activeCheckIn;
  final List<String> earnedMedals;
  final int totalVerifiedCheckIns;
  final bool isLoading;
  final String? errorMessage;
  final String? outOfRangeVenueId;
  final double? outOfRangeDistanceMeters;
  final String? permissionPausedVenueId;
  final CheckInRecord? latestSuccessfulCheckIn;

  const CheckInState({
    this.activeCheckIn,
    this.earnedMedals = const [],
    this.totalVerifiedCheckIns = 0,
    this.isLoading = false,
    this.errorMessage,
    this.outOfRangeVenueId,
    this.outOfRangeDistanceMeters,
    this.permissionPausedVenueId,
    this.latestSuccessfulCheckIn,
  });

  CheckInState copyWith({
    CheckInRecord? activeCheckIn,
    bool clearActiveCheckIn = false,
    List<String>? earnedMedals,
    int? totalVerifiedCheckIns,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    String? outOfRangeVenueId,
    double? outOfRangeDistanceMeters,
    bool clearOutOfRange = false,
    String? permissionPausedVenueId,
    bool clearPermissionPaused = false,
    CheckInRecord? latestSuccessfulCheckIn,
  }) {
    return CheckInState(
      activeCheckIn: clearActiveCheckIn ? null : (activeCheckIn ?? this.activeCheckIn),
      earnedMedals: earnedMedals ?? this.earnedMedals,
      totalVerifiedCheckIns: totalVerifiedCheckIns ?? this.totalVerifiedCheckIns,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      outOfRangeVenueId: clearOutOfRange ? null : (outOfRangeVenueId ?? this.outOfRangeVenueId),
      outOfRangeDistanceMeters: clearOutOfRange
          ? null
          : (outOfRangeDistanceMeters ?? this.outOfRangeDistanceMeters),
      permissionPausedVenueId: clearPermissionPaused
          ? null
          : (permissionPausedVenueId ?? this.permissionPausedVenueId),
      latestSuccessfulCheckIn: latestSuccessfulCheckIn ?? this.latestSuccessfulCheckIn,
    );
  }

  bool isCheckedInAt(String venueId) {
    if (activeCheckIn == null) return false;
    if (activeCheckIn!.isExpired) return false;
    return activeCheckIn!.venueId == venueId;
  }

  bool hasOutOfRangeNoticeFor(String venueId) =>
      outOfRangeVenueId == venueId && outOfRangeDistanceMeters != null;

  bool hasPermissionPausedNoticeFor(String venueId) =>
      permissionPausedVenueId == venueId;
}

class CheckInNotifier extends StateNotifier<CheckInState> {
  static const String _activeCheckInKey = 'colima_night_active_checkin_v1';
  static const String _earnedMedalsKey = 'colima_night_earned_medals_v1';
  static const String _totalCheckInsKey = 'colima_night_total_checkins_v1';

  final Ref ref;
  final ColimaLocationService _locationService;

  CheckInNotifier(this.ref, {ColimaLocationService? locationService})
      : _locationService = locationService ?? ColimaLocationService(),
        super(const CheckInState()) {
    _loadStoredData();
  }

  Future<void> _loadStoredData() async {
    try {
      final prefs = await SharedPreferences.getInstance();

      final medalsRaw = prefs.getStringList(_earnedMedalsKey) ?? [];
      final totalRaw = prefs.getInt(_totalCheckInsKey) ?? medalsRaw.length;

      final checkInJson = prefs.getString(_activeCheckInKey);
      CheckInRecord? record;
      if (checkInJson != null && checkInJson.isNotEmpty) {
        final parsed = CheckInRecord.fromJson(checkInJson);
        if (!parsed.isExpired) {
          record = parsed;
          final savedVibe = parsed.parsedQuickVibe;
          if (savedVibe != null) {
            final currentMap = Map<String, CheckInQuickVibe>.from(
              ref.read(venueQuickVibePulseProvider),
            );
            currentMap[parsed.venueId] = savedVibe;
            ref.read(venueQuickVibePulseProvider.notifier).state = currentMap;
          }
        } else {
          await prefs.remove(_activeCheckInKey);
        }
      }

      state = state.copyWith(
        activeCheckIn: record,
        clearActiveCheckIn: record == null,
        earnedMedals: medalsRaw,
        totalVerifiedCheckIns: totalRaw,
      );
    } catch (e) {
      debugPrint('[CheckInNotifier] Error al restaurar datos: $e');
    }
  }

  String _formatDistance(double meters) {
    if (meters < 1000) {
      return '${meters.round()} m';
    }
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  /// Realiza el registro voluntario "Estoy aquí" validando geocerca de 35m en primer plano
  Future<bool> performCheckIn(VenueModel venue, {Position? overridePosition}) async {
    state = state.copyWith(
      isLoading: true,
      clearError: true,
      clearOutOfRange: true,
      clearPermissionPaused: true,
    );

    try {
      // 1. Obtener posición GPS bajo demanda (solo al pulsar el botón)
      Position? position = overridePosition;
      if (position == null) {
        final hasPermission = await _locationService.checkAndRequestPermissions();
        if (!hasPermission) {
          state = state.copyWith(
            isLoading: false,
            permissionPausedVenueId: venue.id,
            errorMessage:
                'Ubicación pausada en tu dispositivo. Actívala solo al pulsar este botón cuando estés en el lugar.',
          );
          return false;
        }
        position = await _locationService.getCurrentPosition();
      }

      if (position == null) {
        state = state.copyWith(
          isLoading: false,
          permissionPausedVenueId: venue.id,
          errorMessage: 'No detectamos señal GPS en este momento. Intenta de nuevo en unos segundos.',
        );
        return false;
      }

      // 2. Calcular distancia al establecimiento
      final double distanceMeters = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        venue.latitude,
        venue.longitude,
      );

      // 3. Validar geocerca estricta de 35 metros
      const double maxRadius = ColimaGeoConstants.proofOfProximityRadiusMeters; // 35.0m
      if (distanceMeters > maxRadius) {
        final formattedDist = _formatDistance(distanceMeters);
        state = state.copyWith(
          isLoading: false,
          outOfRangeVenueId: venue.id,
          outOfRangeDistanceMeters: distanceMeters,
          errorMessage:
              'Estás a $formattedDist del lugar. El botón "Estoy aquí" se activa al llegar (menos de ${maxRadius.toInt()} m).',
        );
        return false;
      }

      // 4. Si había un registro activo en otro establecimiento, cerrarlo suavemente en silencio
      final previous = state.activeCheckIn;
      if (previous != null && !previous.isExpired && previous.venueId != venue.id) {
        ref.read(venuesProvider.notifier).decrementLivePresence(previous.venueId);
      }

      // 5. Asignar insignia progresiva según contexto de la noche
      final int nextTotal = state.totalVerifiedCheckIns + 1;
      final String medalTitle;
      final String medalEmoji;
      final String medalDesc;

      if (venue.livePresence < 5 && !state.earnedMedals.contains('Pionero de la Noche')) {
        medalTitle = 'Pionero de la Noche';
        medalEmoji = '🥇';
        medalDesc = '¡Encendiste el ambiente entre los primeros en ${venue.name}!';
      } else if (venue.hasLiveMusic && !state.earnedMedals.contains('Melómano Nocturno')) {
        medalTitle = 'Melómano Nocturno';
        medalEmoji = '🎵';
        medalDesc = '¡Disfrutando la música en vivo desde ${venue.name}!';
      } else if (nextTotal >= 5 && !state.earnedMedals.contains('Leyenda Colima Night')) {
        medalTitle = 'Leyenda Colima Night';
        medalEmoji = '🌋';
        medalDesc = '¡5+ noches verificadas apoyando la guía nocturna de Colima!';
      } else if (nextTotal >= 3 && !state.earnedMedals.contains('Explorador de Corredores')) {
        medalTitle = 'Explorador de Corredores';
        medalEmoji = '👑';
        medalDesc = '¡Presencia confirmada en múltiples establecimientos de Colima!';
      } else if (venue.livePresence < 5) {
        medalTitle = 'Pionero de la Noche';
        medalEmoji = '🥇';
        medalDesc = '¡Llegaste entre los primeros a ${venue.name} y encendiste el ambiente!';
      } else {
        medalTitle = 'Clubber Verificado';
        medalEmoji = '🍸';
        medalDesc = '¡Presencia confirmada en ${venue.name} dentro de ${maxRadius.toInt()}m!';
      }

      // 6. Crear registro con expiración de 2 horas
      final checkIn = CheckInRecord.create(
        venueId: venue.id,
        venueName: venue.name,
        distanceMeters: distanceMeters,
        medalTitle: medalTitle,
        medalEmoji: medalEmoji,
        medalDescription: medalDesc,
      );

      // 7. Persistir localmente (Modo Invitado o autenticado)
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_activeCheckInKey, checkIn.toJson());
      await prefs.setInt(_totalCheckInsKey, nextTotal);

      final updatedMedals = List<String>.from(state.earnedMedals);
      if (!updatedMedals.contains(medalTitle)) {
        updatedMedals.add(medalTitle);
        await prefs.setStringList(_earnedMedalsKey, updatedMedals);
      }

      // 8. Sumar presencia voluntaria (solo si no estaba ya registrado en el mismo lugar)
      if (previous == null || previous.isExpired || previous.venueId != venue.id) {
        ref.read(venuesProvider.notifier).incrementLivePresence(venue.id);
      }

      state = state.copyWith(
        isLoading: false,
        activeCheckIn: checkIn,
        latestSuccessfulCheckIn: checkIn,
        earnedMedals: updatedMedals,
        totalVerifiedCheckIns: nextTotal,
        clearError: true,
        clearOutOfRange: true,
        clearPermissionPaused: true,
      );

      return true;
    } catch (e) {
      debugPrint('[CheckInNotifier] Error en registro Estoy aquí: $e');
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'No fue posible confirmar tu ubicación ahorita. Intenta de nuevo.',
      );
      return false;
    }
  }

  /// Permite compartir opcionalmente en 1 toque cómo se siente el ambiente en el lugar
  Future<void> setQuickVibeTag(String venueId, CheckInQuickVibe vibe) async {
    final active = state.activeCheckIn;
    if (active == null || active.isExpired || active.venueId != venueId) return;

    final updatedRecord = active.copyWith(quickVibeTag: vibe.id);
    state = state.copyWith(activeCheckIn: updatedRecord);

    final currentMap = Map<String, CheckInQuickVibe>.from(
      ref.read(venueQuickVibePulseProvider),
    );
    currentMap[venueId] = vibe;
    ref.read(venueQuickVibePulseProvider.notifier).state = currentMap;

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_activeCheckInKey, updatedRecord.toJson());
    } catch (e) {
      debugPrint('[CheckInNotifier] Error guardando vibe rápido: $e');
    }
  }

  /// Permite al usuario indicar "Ya salí" voluntariamente antes de las 2 horas
  Future<void> checkOutEarly() async {
    final active = state.activeCheckIn;
    if (active == null) return;

    ref.read(venuesProvider.notifier).decrementLivePresence(active.venueId);

    final currentMap = Map<String, CheckInQuickVibe>.from(
      ref.read(venueQuickVibePulseProvider),
    );
    currentMap.remove(active.venueId);
    ref.read(venueQuickVibePulseProvider.notifier).state = currentMap;

    state = state.copyWith(
      clearActiveCheckIn: true,
      clearError: true,
      clearOutOfRange: true,
      clearPermissionPaused: true,
    );

    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.remove(_activeCheckInKey);
    } catch (e) {
      debugPrint('[CheckInNotifier] Error al limpiar check-in: $e');
    }
  }

  /// Limpia cualquier aviso suave en pantalla
  void dismissNotice() {
    state = state.copyWith(
      clearError: true,
      clearOutOfRange: true,
      clearPermissionPaused: true,
    );
  }

  void clearError() => dismissNotice();
}

final checkInProvider = StateNotifierProvider<CheckInNotifier, CheckInState>((ref) {
  return CheckInNotifier(ref);
});
