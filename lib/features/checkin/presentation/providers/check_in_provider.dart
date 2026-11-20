import 'dart:convert';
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
  final bool isLoading;
  final String? errorMessage;
  final CheckInRecord? latestSuccessfulCheckIn;

  const CheckInState({
    this.activeCheckIn,
    this.earnedMedals = const [],
    this.isLoading = false,
    this.errorMessage,
    this.latestSuccessfulCheckIn,
  });

  CheckInState copyWith({
    CheckInRecord? activeCheckIn,
    bool clearActiveCheckIn = false,
    List<String>? earnedMedals,
    bool? isLoading,
    String? errorMessage,
    bool clearError = false,
    CheckInRecord? latestSuccessfulCheckIn,
  }) {
    return CheckInState(
      activeCheckIn: clearActiveCheckIn ? null : (activeCheckIn ?? this.activeCheckIn),
      earnedMedals: earnedMedals ?? this.earnedMedals,
      isLoading: isLoading ?? this.isLoading,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      latestSuccessfulCheckIn: latestSuccessfulCheckIn ?? this.latestSuccessfulCheckIn,
    );
  }

  bool isCheckedInAt(String venueId) {
    if (activeCheckIn == null) return false;
    if (activeCheckIn!.isExpired) return false;
    return activeCheckIn!.venueId == venueId;
  }
}

class CheckInNotifier extends StateNotifier<CheckInState> {
  static const String _activeCheckInKey = 'colima_night_active_checkin_v1';
  static const String _earnedMedalsKey = 'colima_night_earned_medals_v1';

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
      
      // Cargar medallas acumuladas
      final medalsRaw = prefs.getStringList(_earnedMedalsKey) ?? [];
      
      // Cargar check-in activo
      final checkInJson = prefs.getString(_activeCheckInKey);
      CheckInRecord? record;
      if (checkInJson != null && checkInJson.isNotEmpty) {
        final parsed = CheckInRecord.fromJson(checkInJson);
        if (!parsed.isExpired) {
          record = parsed;
        } else {
          await prefs.remove(_activeCheckInKey);
        }
      }

      state = state.copyWith(
        activeCheckIn: record,
        clearActiveCheckIn: record == null,
        earnedMedals: medalsRaw,
      );
    } catch (e) {
      debugPrint('[CheckInNotifier] Error al restaurar datos: $e');
    }
  }

  /// Realiza el check-in voluntario validando geocerca de 40m en primer plano
  Future<bool> performCheckIn(VenueModel venue, {Position? overridePosition}) async {
    state = state.copyWith(isLoading: true, clearError: true);

    try {
      // 1. Obtener posición GPS del usuario
      Position? position = overridePosition;
      if (position == null) {
        final hasPermission = await _locationService.checkAndRequestPermissions();
        if (!hasPermission) {
          state = state.copyWith(
            isLoading: false,
            errorMessage: 'Activa los permisos de ubicación para registrar tu presencia.',
          );
          return false;
        }
        position = await _locationService.getCurrentPosition();
      }

      if (position == null) {
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'No se pudo obtener la señal GPS actual. Intenta de nuevo.',
        );
        return false;
      }

      // 2. Calcular distancia al local
      final double distanceMeters = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        venue.latitude,
        venue.longitude,
      );

      // 3. Validar geocerca estricta de 40 metros
      const double maxRadius = ColimaGeoConstants.proofOfProximityRadiusMeters; // 40.0m
      if (distanceMeters > maxRadius) {
        final int distInt = distanceMeters.round();
        state = state.copyWith(
          isLoading: false,
          errorMessage: 'Estás a $distInt m del lugar. Acércate a menos de ${maxRadius.toInt()} m para registrar tu check-in.',
        );
        return false;
      }

      // 4. Asignar medalla digital
      final String medalTitle;
      final String medalEmoji;
      final String medalDesc;

      if (venue.livePresence < 5) {
        medalTitle = 'Pionero de la Noche';
        medalEmoji = '🥇';
        medalDesc = '¡Llegaste entre los primeros a ${venue.name} y encendiste el ambiente!';
      } else if (state.earnedMedals.length >= 3) {
        medalTitle = 'Explorador Nocturno VIP';
        medalEmoji = '👑';
        medalDesc = '¡Presencia verificada en los mejores corredores de Colima!';
      } else {
        medalTitle = 'Clubber Verificado';
        medalEmoji = '🍸';
        medalDesc = '¡Presencia física confirmada a menos de 40m en ${venue.name}!';
      }

      // 5. Crear registro con expiración de 2 horas
      final checkIn = CheckInRecord.create(
        venueId: venue.id,
        venueName: venue.name,
        distanceMeters: distanceMeters,
        medalTitle: medalTitle,
        medalEmoji: medalEmoji,
        medalDescription: medalDesc,
      );

      // 6. Persistir localmente
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_activeCheckInKey, checkIn.toJson());

      final updatedMedals = List<String>.from(state.earnedMedals);
      if (!updatedMedals.contains(medalTitle)) {
        updatedMedals.add(medalTitle);
        await prefs.setStringList(_earnedMedalsKey, updatedMedals);
      }

      // 7. Actualizar el aforo comunitario en los providers de la app
      ref.read(venuesProvider.notifier).incrementLivePresence(venue.id);

      state = state.copyWith(
        isLoading: false,
        activeCheckIn: checkIn,
        latestSuccessfulCheckIn: checkIn,
        earnedMedals: updatedMedals,
      );

      return true;
    } catch (e) {
      debugPrint('[CheckInNotifier] Error en check-in: $e');
      state = state.copyWith(
        isLoading: false,
        errorMessage: 'Ocurrió un error al procesar el check-in: $e',
      );
      return false;
    }
  }

  /// Limpia cualquier mensaje de error
  void clearError() {
    state = state.copyWith(clearError: true);
  }
}

final checkInProvider = StateNotifierProvider<CheckInNotifier, CheckInState>((ref) {
  return CheckInNotifier(ref);
});
