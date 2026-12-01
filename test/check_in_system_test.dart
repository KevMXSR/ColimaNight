import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:geolocator/geolocator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:colima_night/core/utils/colima_time_context.dart';
import 'package:colima_night/core/widgets/neon_badge.dart';
import 'package:colima_night/features/checkin/domain/models/check_in_record.dart';
import 'package:colima_night/features/checkin/presentation/providers/check_in_provider.dart';
import 'package:colima_night/features/checkin/presentation/widgets/venue_check_in_button.dart';
import 'package:colima_night/features/venues/domain/models/venue_model.dart';
import 'package:colima_night/features/venues/presentation/providers/venue_providers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('Check-in Record & 2-Hour TTL Domain Tests', () {
    test('CheckInRecord establishes strict 2-hour TTL', () {
      final now = DateTime(2026, 10, 31, 22, 0);
      final record = CheckInRecord.create(
        venueId: 'el_guachi',
        venueName: 'El Guachi',
        distanceMeters: 22.5,
        medalTitle: 'Pionero de la Noche',
        medalEmoji: '🥇',
        medalDescription: 'Llegaste entre los primeros',
        now: now,
      );

      expect(record.expiresAt, equals(DateTime(2026, 11, 1, 0, 0)));
      expect(record.expiresAt.difference(record.checkedInAt).inHours, equals(2));
      expect(record.isExpiredAt(now.add(const Duration(hours: 1))), isFalse);
      expect(record.isExpiredAt(now.add(const Duration(hours: 3))), isTrue);
    });

    test('CheckInRecord serialization roundtrip preserves all fields including quickVibeTag', () {
      final now = DateTime(2026, 10, 31, 23, 15);
      final record = CheckInRecord.create(
        venueId: 'costa_carranza',
        venueName: 'Cervecería de la Costa Carranza',
        distanceMeters: 14.2,
        medalTitle: 'Clubber Verificado',
        medalEmoji: '🍸',
        medalDescription: 'Presencia verificada a menos de 35m',
        quickVibeTag: CheckInQuickVibe.prendido.id,
        now: now,
      );

      final jsonStr = record.toJson();
      final decoded = CheckInRecord.fromJson(jsonStr);

      expect(decoded.venueId, equals('costa_carranza'));
      expect(decoded.venueName, equals('Cervecería de la Costa Carranza'));
      expect(decoded.medalTitle, equals('Clubber Verificado'));
      expect(decoded.quickVibeTag, equals('prendido'));
      expect(decoded.parsedQuickVibe, equals(CheckInQuickVibe.prendido));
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

    test('count >= 20 renders numerical verified crowd badge with 35m radius', () {
      final badgeNoRadius = NeonBadge.livePresence(25, showRadius: false);
      expect(badgeNoRadius.label.toUpperCase(), equals('25+ EN VIVO'));

      final badgeWithRadius = NeonBadge.livePresence(25, showRadius: true);
      expect(badgeWithRadius.label.toUpperCase(), equals('25+ EN VIVO (35M)'));
    });
  });

  group('CheckInNotifier 35m Geofence, Quick Vibe & Early Checkout Flow', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    Position makePos(double lat, double lng) => Position(
          latitude: lat,
          longitude: lng,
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

    test('Check-in outside 35m stores friendly distance notice for arrival guidance', () async {
      final venues = container.read(venuesProvider);
      final testVenue = venues.firstWhere((v) => v.isOpenNow);

      // Ubicación simulada a ~145 metros del lugar
      final farPosition = makePos(testVenue.latitude + 0.0013, testVenue.longitude);

      final success = await container
          .read(checkInProvider.notifier)
          .performCheckIn(testVenue, overridePosition: farPosition);

      expect(success, isFalse);
      final state = container.read(checkInProvider);
      expect(state.activeCheckIn, isNull);
      expect(state.hasOutOfRangeNoticeFor(testVenue.id), isTrue);
      expect(state.outOfRangeDistanceMeters, greaterThan(35.0));
      expect(state.errorMessage, contains('35 m'));
    });

    test('Check-in succeeds within 35m, supports 1-tap quick vibe and early checkout', () async {
      final venues = container.read(venuesProvider);
      final testVenue = venues.firstWhere((v) => v.isOpenNow);
      final initialPresenceCount = testVenue.livePresence;

      // Ubicación simulada a ~11 metros del establecimiento
      final nearPosition = makePos(testVenue.latitude + 0.0001, testVenue.longitude);

      final success = await container
          .read(checkInProvider.notifier)
          .performCheckIn(testVenue, overridePosition: nearPosition);

      expect(success, isTrue);
      final state = container.read(checkInProvider);
      expect(state.activeCheckIn, isNotNull);
      expect(state.activeCheckIn!.venueId, equals(testVenue.id));
      expect(state.earnedMedals, isNotEmpty);
      expect(state.totalVerifiedCheckIns, equals(1));
      expect(state.isCheckedInAt(testVenue.id), isTrue);

      // Presencia comunitaria incrementada
      var updatedVenue = container.read(venuesProvider).firstWhere((v) => v.id == testVenue.id);
      expect(updatedVenue.livePresence, equals(initialPresenceCount + 1));

      // Elegir chip opcional de vibe en 1 toque
      await container
          .read(checkInProvider.notifier)
          .setQuickVibeTag(testVenue.id, CheckInQuickVibe.prendido);

      expect(
        container.read(checkInProvider).activeCheckIn?.parsedQuickVibe,
        equals(CheckInQuickVibe.prendido),
      );
      expect(
        container.read(venueQuickVibePulseProvider)[testVenue.id],
        equals(CheckInQuickVibe.prendido),
      );

      // Salir voluntariamente ("Ya salí") decrementa presencia y limpia registro
      await container.read(checkInProvider.notifier).checkOutEarly();
      expect(container.read(checkInProvider).activeCheckIn, isNull);
      expect(container.read(venueQuickVibePulseProvider)[testVenue.id], isNull);

      updatedVenue = container.read(venuesProvider).firstWhere((v) => v.id == testVenue.id);
      expect(updatedVenue.livePresence, equals(initialPresenceCount));
    });
  });

  group('VenueCheckInButton UI & Non-Intrusive States Tests', () {
    const openVenue = VenueModel(
      id: 'test_bar_open',
      name: 'Bar Prueba Colima',
      category: 'Rooftop',
      zone: 'Av. Constitución',
      description: 'Lugar de prueba',
      coverImageUrl: 'assets/images/venues/torna.jpg',
      galleryUrls: ['assets/images/venues/torna.jpg'],
      rating: 4.8,
      reviewsCount: 50,
      capacityPercent: 45,
      latitude: 19.2433,
      longitude: -103.7247,
      vibeGenre: 'Indie & Vinyl',
      schedule: 'Lun-Dom 12:00 AM - 11:59 PM',
      isOpenNow: true,
      livePresenceCount: 2,
    );

    testWidgets('Renders inviting "Estoy aquí" button without surveillance jargon', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: VenueCheckInButton(venue: openVenue),
            ),
          ),
        ),
      );

      await tester.pump();
      expect(find.text('Estoy aquí'), findsOneWidget);
      expect(find.textContaining('40M'), findsNothing);
      expect(find.textContaining('Insignia'), findsOneWidget);
    });

    testWidgets('Transforms in-place when checked in and shows optional vibe chips + Ya salí', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final nearPos = Position(
        latitude: openVenue.latitude,
        longitude: openVenue.longitude,
        timestamp: DateTime.now(),
        accuracy: 6.0,
        altitude: 500.0,
        altitudeAccuracy: 5.0,
        heading: 0.0,
        headingAccuracy: 0.0,
        speed: 0.0,
        speedAccuracy: 0.0,
        isMocked: false,
      );

      await container
          .read(checkInProvider.notifier)
          .performCheckIn(openVenue, overridePosition: nearPos);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: VenueCheckInButton(venue: openVenue),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('¡ESTÁS AQUÍ!'), findsOneWidget);
      expect(find.text('Ya salí'), findsOneWidget);
      expect(find.text('🔥 Prendido'), findsOneWidget);
      expect(find.text('🍸 Tranquilo'), findsOneWidget);
    });

    testWidgets('Shows friendly arrival guidance when tapped outside 35m without extra intent clutter', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final farPos = Position(
        latitude: openVenue.latitude + 0.005,
        longitude: openVenue.longitude,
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

      await container
          .read(checkInProvider.notifier)
          .performCheckIn(openVenue, overridePosition: farPos);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const MaterialApp(
            home: Scaffold(
              body: VenueCheckInButton(venue: openVenue),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.textContaining('de distancia'), findsOneWidget);
      expect(find.textContaining('35 m'), findsOneWidget);
      expect(find.text('Cómo llegar'), findsOneWidget);
      expect(find.text('DiDi / Uber'), findsOneWidget);
      expect(find.textContaining('Voy para allá'), findsNothing);
    });
  });

  group('ColimaTimeContext Time-of-Day Adaptation Tests (Morning / Afternoon / 6 PM Night Cutoff)', () {
    test('Adapts pulse label, feed title and check-in headline across morning, afternoon and 6:00 PM night cutoff', () {
      final morning = DateTime(2026, 12, 1, 10, 30);
      final afternoon = DateTime(2026, 12, 1, 15, 30);
      final lateAfternoon = DateTime(2026, 12, 1, 17, 59);
      final nightStart = DateTime(2026, 12, 1, 18, 0);
      final midnight = DateTime(2026, 12, 2, 1, 30);

      expect(ColimaTimeContext.currentPeriod(morning), DayPeriodSegment.morning);
      expect(ColimaTimeContext.pulseSectionLabel(morning), 'El pulso del momento:');
      expect(ColimaTimeContext.exploreFeedTitle(morning), 'EXPLORA EL MOMENTO');
      expect(
        ColimaTimeContext.checkInHeadline('Cervecería de la Costa', 24, referenceTime: morning),
        '🔥 ¡Ambiente al 100 ahora! 24+ personas aquí',
      );

      expect(ColimaTimeContext.currentPeriod(afternoon), DayPeriodSegment.afternoon);
      expect(ColimaTimeContext.currentPeriod(lateAfternoon), DayPeriodSegment.afternoon);
      expect(ColimaTimeContext.pulseSectionLabel(afternoon), 'Cómo va la tarde:');
      expect(ColimaTimeContext.exploreFeedTitle(afternoon), 'EXPLORA ESTA TARDE');
      expect(
        ColimaTimeContext.checkInHeadline('La Chintola', 24, referenceTime: afternoon),
        '🔥 ¡Tarde prendida! 24+ personas aquí',
      );
      expect(
        ColimaTimeContext.checkInHeadline('La Chintola', 8, referenceTime: afternoon),
        '✨ La tarde está tomando ritmo',
      );

      expect(ColimaTimeContext.currentPeriod(nightStart), DayPeriodSegment.night);
      expect(ColimaTimeContext.currentPeriod(midnight), DayPeriodSegment.night);
      expect(ColimaTimeContext.pulseSectionLabel(nightStart), 'El pulso de la noche:');
      expect(ColimaTimeContext.exploreFeedTitle(nightStart), 'EXPLORA LA NOCHE');
      expect(
        ColimaTimeContext.checkInHeadline('El Guachi', 24, referenceTime: nightStart),
        '🔥 ¡Noche encendida! 24+ personas aquí',
      );
    });

    testWidgets('VenueCheckInButton renders afternoon headline without night jargon when open during afternoon', (tester) async {
      const afternoonVenue = VenueModel(
        id: 'costa_tercer_anillo',
        name: 'Cervecería de la Costa - Tercer Anillo',
        category: 'Taproom & Terraza',
        zone: 'Tercer Anillo',
        description: 'Terraza vespertina',
        coverImageUrl: 'assets/images/venues/costa_tercer_anillo.jpg',
        galleryUrls: ['assets/images/venues/costa_tercer_anillo.jpg'],
        rating: 4.8,
        reviewsCount: 100,
        capacityPercent: 75,
        latitude: 19.2433,
        longitude: -103.7247,
        vibeGenre: 'Craft & Rock',
        schedule: '11:00 AM - 11:00 PM',
        isOpenNow: true,
        livePresenceCount: 25,
      );

      final afternoonRef = DateTime(2026, 12, 1, 15, 30);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: VenueCheckInButton(
                venue: afternoonVenue,
                referenceTime: afternoonRef,
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      expect(find.textContaining('¡Tarde prendida!'), findsOneWidget);
      expect(find.textContaining('Noche encendida'), findsNothing);
    });
  });
}
