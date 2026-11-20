import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:colima_night/core/constants/colima_geo_constants.dart';
import 'package:colima_night/core/widgets/neon_badge.dart';
import 'package:colima_night/features/checkin/domain/models/check_in_record.dart';
import 'package:colima_night/features/checkin/presentation/providers/check_in_provider.dart';
import 'package:colima_night/features/venues/domain/models/venue_model.dart';
import 'package:colima_night/features/venues/presentation/providers/venue_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Check-in Record & 2-Hour TTL Domain Tests', () {
    test('CheckInRecord establishes strict 2-hour TTL', () {
      final now = DateTime(2026, 10, 31, 22, 0); // 10:00 PM
      final record = CheckInRecord.create(
        venueId: 'el_guachi',
        venueName: 'El Guachi',
        distanceMeters: 22.5,
        medalTitle: 'Pionero de la Noche',
        medalEmoji: '🥇',
        medalDescription: 'Llegaste entre los primeros',
        now: now,
      );

      expect(record.expiresAt, equals(DateTime(2026, 11, 1, 0, 0))); // 12:00 AM (2 hrs)
      expect(record.expiresAt.difference(record.checkedInAt).inHours, equals(2));
      expect(record.isExpiredAt(now.add(const Duration(hours: 1))), isFalse);
      expect(record.isExpiredAt(now.add(const Duration(hours: 3))), isTrue);
    });

    test('CheckInRecord serialization roundtrip preserves all fields', () {
      final now = DateTime(2026, 10, 31, 23, 15);
      final record = CheckInRecord.create(
        venueId: 'costa_carranza',
        venueName: 'Cervecería de la Costa Carranza',
        distanceMeters: 14.2,
        medalTitle: 'Clubber Verificado',
        medalEmoji: '🍸',
        medalDescription: 'Presencia verificada a menos de 40m',
        now: now,
      );

      final jsonStr = record.toJson();
      final decoded = CheckInRecord.fromJson(jsonStr);

      expect(decoded.venueId, equals('costa_carranza'));
      expect(decoded.venueName, equals('Cervecería de la Costa Carranza'));
      expect(decoded.medalTitle, equals('Clubber Verificado'));
      expect(decoded.distanceMeters, closeTo(14.2, 0.01));
    });
  });

  group('Smart Vibe NeonBadge Threshold Tests', () {
    test('count <= 0 never shows raw 0 en vivo, renders atmospheric badge', () {
      final badgeZero = NeonBadge.livePresence(0);
      expect(badgeZero.label.toUpperCase(), contains('MÚSICA & BARRA'));

      final badgeNegative = NeonBadge.livePresence(-1);
      expect(badgeNegative.label.toUpperCase(), contains('MÚSICA & BARRA'));
    });

    test('count < 5 renders "Primeros asistentes" welcoming badge', () {
      final badge = NeonBadge.livePresence(2);
      expect(badge.label.toUpperCase(), equals('PRIMEROS ASISTENTES'));
    });

    test('count between 5 and 19 renders "Tomando ritmo" FOMO badge', () {
      final badge = NeonBadge.livePresence(12);
      expect(badge.label.toUpperCase(), equals('TOMANDO RITMO'));
    });

    test('count >= 20 renders numerical verified crowd badge with 40m radius', () {
      final badgeNoRadius = NeonBadge.livePresence(25, showRadius: false);
      expect(badgeNoRadius.label.toUpperCase(), equals('25+ EN VIVO'));

      final badgeWithRadius = NeonBadge.livePresence(25, showRadius: true);
      expect(badgeWithRadius.label.toUpperCase(), equals('25+ EN VIVO (40M)'));
    });
  });

  group('CheckInNotifier 40m Geofence & Digital Medals Flow', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test('Check-in is rejected when user is outside 40m radius', () async {
      final venues = container.read(venuesProvider);
      final testVenue = venues.first;

      // Ubicación simulada a ~150 metros del antro
      final farPosition = Position(
        latitude: testVenue.latitude + 0.0013,
        longitude: testVenue.longitude,
        timestamp: DateTime.now(),
        accuracy: 10.0,
        altitude: 500.0,
        altitudeAccuracy: 5.0,
        heading: 0.0,
        headingAccuracy: 0.0,
        speed: 0.0,
        speedAccuracy: 0.0,
        isMocked: false,
      );

      final success = await container
          .read(checkInProvider.notifier)
          .performCheckIn(testVenue, overridePosition: farPosition);

      expect(success, isFalse);
      final state = container.read(checkInProvider);
      expect(state.activeCheckIn, isNull);
      expect(state.errorMessage, contains('Acércate a menos de 40 m'));
    });

    test('Check-in succeeds within 40m, awards medal and increments live presence', () async {
      final venues = container.read(venuesProvider);
      final testVenue = venues.first;
      final initialPresence = testVenue.livePresence;

      // Ubicación simulada a ~15 metros del antro
      final nearPosition = Position(
        latitude: testVenue.latitude + 0.0001,
        longitude: testVenue.longitude,
        timestamp: DateTime.now(),
        accuracy: 8.0,
        altitude: 500.0,
        altitudeAccuracy: 5.0,
        heading: 0.0,
        headingAccuracy: 0.0,
        speed: 0.0,
        speedAccuracy: 0.0,
        isMocked: false,
      );

      final success = await container
          .read(checkInProvider.notifier)
          .performCheckIn(testVenue, overridePosition: nearPosition);

      expect(success, isTrue);
      final state = container.read(checkInProvider);
      expect(state.activeCheckIn, isNotNull);
      expect(state.activeCheckIn!.venueId, equals(testVenue.id));
      expect(state.earnedMedals, isNotEmpty);
      expect(state.isCheckedInAt(testVenue.id), isTrue);

      // Verificar que se incrementó la presencia en vivo en los providers
      final updatedVenues = container.read(venuesProvider);
      final updatedVenue = updatedVenues.firstWhere((v) => v.id == testVenue.id);
      expect(updatedVenue.livePresenceCount, equals((testVenue.livePresenceCount ?? 0) + 1));
    });
  });
}
