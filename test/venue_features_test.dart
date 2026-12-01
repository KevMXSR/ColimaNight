import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:colima_night/features/venues/domain/models/venue_model.dart';
import 'package:colima_night/features/venues/domain/utils/event_date_helper.dart';
import 'package:colima_night/features/venues/presentation/providers/venue_providers.dart';
import 'package:colima_night/features/venues/presentation/widgets/venue_detail_bottom_sheet.dart';
import 'package:colima_night/features/map/domain/models/venue_location.dart';
import 'package:colima_night/core/constants/colima_geo_constants.dart';

void main() {
  group('Venue Data & Deduplication Tests', () {
    test('mockVenuesProvider contains new venues Casa Colima and Los Toros', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final venues = container.read(mockVenuesProvider);

      final casaColima = venues.firstWhere((v) => v.id == 'mezcaleria_casa_colima');
      expect(casaColima.name, 'Casa Colima Mezcalería');
      expect(casaColima.zone, 'Calle Venustiano Carranza 60, Centro, 28000 Colima, Col.');
      expect(casaColima.instagramHandle, '@casa.colima.mezcaleria');
      expect(casaColima.latitude, 19.244704192799993);
      expect(casaColima.longitude, -103.72786144335059);

      final losToros = venues.firstWhere((v) => v.id == 'los_toros_barra_taurina');
      expect(losToros.name, 'Los Toros Barra Taurina');
      expect(losToros.zone, 'Emilio Carranza #164, Centro, 28000 Colima, Col.');
      expect(losToros.latitude, 19.24266787069572);
      expect(losToros.longitude, -103.722301619548);
    });

    test('Preserves ambient reference images for DMT Rock Bar and La Puerta Bar', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final venues = container.read(mockVenuesProvider);

      final dmt = venues.firstWhere((v) => v.id == 'dmt_rock_bar');
      expect(dmt.coverImageUrl, 'assets/images/venues/dmt_rock_bar.jpg');

      final laPuerta = venues.firstWhere((v) => v.id == 'la_puerta_bar');
      expect(laPuerta.coverImageUrl, 'assets/images/venues/bar_la_puerta.jpg');
    });

    test('All venues have verified local ambient photos and zero Unsplash / external URLs in gallery', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final venues = container.read(mockVenuesProvider);

      for (final v in venues) {
        // Ninguna foto de portada ni de galería debe ser de Unsplash o remota
        expect(v.coverImageUrl.startsWith('assets/images/venues/'), isTrue,
            reason: '${v.name} coverImageUrl debe ser local en assets/images/venues/');
        expect(v.coverImageUrl.contains('unsplash'), isFalse,
            reason: '${v.name} no debe contener imágenes de Unsplash');

        for (final g in v.galleryUrls) {
          expect(g.startsWith('assets/images/venues/'), isTrue,
              reason: '${v.name} gallery item ($g) debe ser local');
          expect(g.contains('unsplash'), isFalse,
              reason: '${v.name} galería no debe contener imágenes de Unsplash');
        }

        // ambientPhotos debe contener al menos 1 foto oficial local
        expect(v.ambientPhotos, isNotEmpty);
        expect(v.ambientPhotos.every((p) => p.startsWith('assets/images/venues/')), isTrue);
      }

      // Verificación específica de los foros con eventos
      final guachi = venues.firstWhere((v) => v.id == 'el_guachi');
      expect(guachi.ambientPhotos, contains('assets/images/venues/el_guachi.jpg'));
      expect(guachi.galleryUrls.any((p) => p.contains('unsplash')), isFalse);

      final foroDmt = venues.firstWhere((v) => v.id == 'foro_dmt');
      expect(foroDmt.ambientPhotos, contains('assets/images/venues/foro_dmt.jpg'));
      expect(foroDmt.ambientPhotos, contains('assets/images/venues/foro_dmt_2.jpg'));

      // Verificación de fotos reales de TORNA (5) y El Secreto Karaoke Bar (3)
      final torna = venues.firstWhere((v) => v.id == 'torna');
      expect(torna.ambientPhotos.length, equals(5));
      expect(torna.ambientPhotos, contains('assets/images/venues/torna_5.jpg'));

      final secreto = venues.firstWhere((v) => v.id == 'el_secreto_karaoke');
      expect(secreto.ambientPhotos.length, equals(3));
      expect(secreto.coverImageUrl, equals('assets/images/venues/el_secreto_karaoke.webp'));
      expect(secreto.ambientPhotos, contains('assets/images/venues/el_secreto_karaoke.webp'));
      expect(secreto.ambientPhotos.any((p) => p.endsWith('.jpg') && p.contains('el_secreto_karaoke_4')), isFalse,
          reason: 'No debe existir imagen de relleno el_secreto_karaoke_4.jpg');
    });

    test('Verified addresses match reference folder names', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final venues = container.read(mockVenuesProvider);

      expect(venues.firstWhere((v) => v.id == 'el_guachi').zone,
          'Calle Ignacio Sandoval 1943, Paseo de La Cantera, La Cantera, 28018 Colima, Col.');
      expect(venues.firstWhere((v) => v.id == 'almada_cantina').zone,
          'Calle Ignacio Sandoval 1906-Loc 4-5, Las Pergolas, 28018 Colima, Col.');
      expect(venues.firstWhere((v) => v.id == 'dos_puntos').zone,
          'C. Santos Degollado 34, Centro, 28000 Colima, Col.');
      expect(venues.firstWhere((v) => v.id == 'la_regional').zone,
          'Calle Ignacio Sandoval 1866, Real Vista Hermosa, 28000 Colima, Col.');
      expect(venues.firstWhere((v) => v.id == 'la_chintola').zone,
          '28010, Felipe Sevilla del Río 601, José María Morelos, 28000 Colima, Col.');
    });

    test('Hot right now venue is excluded from displayVenues list in feed', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final hotVenue = container.read(hotRightNowVenueProvider);
      final filteredVenues = container.read(filteredVenuesProvider);
      final searchQuery = container.read(searchQueryProvider);

      expect(hotVenue, isNotNull);
      expect(searchQuery, isEmpty);

      final displayVenues = hotVenue != null && searchQuery.isEmpty
          ? filteredVenues.where((v) => v.id != hotVenue.id).toList()
          : filteredVenues;

      expect(displayVenues.any((v) => v.id == hotVenue!.id), isFalse);
      expect(displayVenues.length, filteredVenues.length - 1);
    });
    test('Local ambient reference images are mapped to assets/images/venues/', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final venues = container.read(mockVenuesProvider);

      final elGuachi = venues.firstWhere((v) => v.id == 'el_guachi');
      expect(elGuachi.coverImageUrl, 'assets/images/venues/el_guachi.jpg');

      final almada = venues.firstWhere((v) => v.id == 'almada_cantina');
      expect(almada.coverImageUrl, 'assets/images/venues/almada_cantina.jpg');

      final casaColima = venues.firstWhere((v) => v.id == 'mezcaleria_casa_colima');
      expect(casaColima.coverImageUrl, 'assets/images/venues/mezcaleria_casa_colima.jpg');

      final losToros = venues.firstWhere((v) => v.id == 'los_toros_barra_taurina');
      expect(losToros.coverImageUrl, 'assets/images/venues/los_toros_barra_taurina.jpg');

      final dosPuntos = venues.firstWhere((v) => v.id == 'dos_puntos');
      expect(dosPuntos.coverImageUrl, 'assets/images/venues/dos_puntos.jpg');

      final carranza2 = venues.firstWhere((v) => v.id == 'costa_carranza_2');
      expect(carranza2.coverImageUrl, 'assets/images/venues/costa_carranza_2.jpg');

      final laPaz2 = venues.firstWhere((v) => v.id == 'costa_la_paz_2');
      expect(laPaz2.coverImageUrl, 'assets/images/venues/costa_la_paz_2.jpg');
    });

    test('Geographic coordinates are aligned to actual venue landmarks', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final venues = container.read(mockVenuesProvider);

      final sanFernando = venues.firstWhere((v) => v.id == 'costa_san_fernando');
      expect(sanFernando.latitude, 19.25238924521272);
      expect(sanFernando.longitude, -103.72060620420548);

      final elTaurino = venues.firstWhere((v) => v.id == 'el_taurino');
      expect(elTaurino.latitude, 19.241001022989938);
      expect(elTaurino.longitude, -103.72426068358524);

      final low = venues.firstWhere((v) => v.id == 'low_social_club');
      expect(low.latitude, 19.241007671540903);
      expect(low.longitude, -103.72559862649845);
    });

    test('Venues count is exactly 30 verified establishments, excludes Taverna and Barezzito', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final venues = container.read(mockVenuesProvider);
      expect(venues.length, equals(30));
      expect(venues.any((v) => v.id == 'cerveceria_chapultepec'), isTrue);
      expect(venues.any((v) => v.id == 'torna'), isTrue);
      expect(venues.any((v) => v.id == 'el_secreto_karaoke'), isTrue);
      expect(venues.any((v) => v.name.toLowerCase().contains('taverna')), isFalse);
      expect(venues.any((v) => v.id == 'barezzito_easter_egg'), isFalse);
      expect(venues.any((v) => v.name.toLowerCase().contains('barezzito')), isFalse);
      expect(VenueLocation.verifiedColimaVenues.length, equals(30));
      expect(VenueLocation.verifiedColimaVenues.any((v) => v.id == 'cerveceria_chapultepec'), isTrue);
      expect(VenueLocation.verifiedColimaVenues.any((v) => v.id == 'torna'), isTrue);
      expect(VenueLocation.verifiedColimaVenues.any((v) => v.id == 'el-secreto-karaoke'), isTrue);
      expect(VenueLocation.verifiedColimaVenues.any((v) => v.name.toLowerCase().contains('taverna')), isFalse);
    });

    test('Social media audit: zero placeholder/hallucinated TikTok handles and accurate official links', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final venues = container.read(mockVenuesProvider);

      // Verify fake TikTok handles are NOT present anywhere
      final fakeHandles = [
        '@costacerveza',
        '@dospuntoscolima',
        '@barlapuertacolima',
        '@laregionalcolima',
        '@elgustitocolima',
        '@paraisodrinkscol',
      ];
      for (final fake in fakeHandles) {
        expect(venues.any((v) => v.tikTokHandle == fake), isFalse,
            reason: 'Fake handle $fake should not exist in catalog');
      }

      // Verify official TikTok links
      final low = venues.firstWhere((v) => v.id == 'low_social_club');
      expect(low.tikTokHandle, equals('@low.social.club'));

      final costa = venues.firstWhere((v) => v.id == 'costa_carranza');
      expect(costa.tikTokHandle, equals('@cerveceriadelacosta'));

      final colimita = venues.firstWhere((v) => v.id == 'colimita_centro');
      expect(colimita.tikTokHandle, equals('@cerveceriadecolima__'));

      // Verify venues with no TikTok have null handle
      final regional = venues.firstWhere((v) => v.id == 'la_regional');
      expect(regional.tikTokHandle, isNull);

      final dosPuntos = venues.firstWhere((v) => v.id == 'dos_puntos');
      expect(dosPuntos.tikTokHandle, isNull);

      final puerta = venues.firstWhere((v) => v.id == 'la_puerta_bar');
      expect(puerta.tikTokHandle, isNull);

      final gustito = venues.firstWhere((v) => v.id == 'el_gustito');
      expect(gustito.tikTokHandle, isNull);

      final paraiso = venues.firstWhere((v) => v.id == 'paraiso_drinks');
      expect(paraiso.tikTokHandle, isNull);
    });
    test('Barezzito Easter Egg is correctly positioned on map at Av. Constitucion 1450', () {
      const barezzito = VenueLocation.barezzitoEasterEgg;
      expect(barezzito.coordinates.latitude, equals(19.257904781349012));
      expect(barezzito.coordinates.longitude, equals(-103.7152190343091));
      expect(barezzito.address, contains('Constitución 1450'));
      expect(barezzito.currentStatus, equals(VenueStatus.memorial));
    });

    test('Foro DMT and Paraíso Drinks Colima metadata, Instagram, and events are verified', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final venues = container.read(mockVenuesProvider);

      final foroDmt = venues.firstWhere((v) => v.id == 'foro_dmt');
      expect(foroDmt.name, equals('Foro DMT'));
      expect(foroDmt.coverImageUrl, equals('assets/images/venues/foro_dmt.jpg'));
      expect(foroDmt.galleryUrls, contains('assets/images/venues/foro_dmt_2.jpg'));
      expect(foroDmt.instagramHandle, equals('@foro_dmt'));
      expect(foroDmt.latitude, equals(19.243385050696823));
      expect(foroDmt.longitude, equals(-103.72907994355953));
      expect(foroDmt.zone, equals('C. Santos Degollado 50, Centro, 28000 Colima, Col.'));
      expect(foroDmt.hasCover, isTrue);
      expect(foroDmt.coverTag, contains('evento en vivo'));
      expect(foroDmt.whatsappReservation, isNotNull);
      expect(foroDmt.upcomingEvents, isEmpty);

      final paraisoDrinks = venues.firstWhere((v) => v.id == 'paraiso_drinks');
      expect(paraisoDrinks.name, equals('Paraíso Drinks Colima'));
      expect(paraisoDrinks.coverImageUrl, equals('assets/images/venues/paraiso_drinks.jpg'));
      expect(paraisoDrinks.instagramHandle, equals('@paraisodrinkscolima'));
      expect(paraisoDrinks.latitude, equals(19.278276708508628));
      expect(paraisoDrinks.longitude, equals(-103.70990174232882));
      expect(paraisoDrinks.zone, equals('Av. de los Diamantes 140, Residencial Esmeralda Nte., 28017 Colima, Col.'));
      expect(paraisoDrinks.hasCover, isFalse);
      expect(paraisoDrinks.coverTag, equals('Sin Cover'));
      expect(paraisoDrinks.whatsappReservation, isNotNull);
      expect(paraisoDrinks.upcomingEvents.length, equals(0));
    });

    test('Cervecería de la Costa and Estación Colimita do not allow table reservations', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final venues = container.read(mockVenuesProvider);
      final noReservationVenues = venues.where((v) =>
          v.id.startsWith('costa_') || v.id.startsWith('colimita_'));

      expect(noReservationVenues, isNotEmpty);
      for (final v in noReservationVenues) {
        expect(v.hasTableReservation, isFalse,
            reason: '${v.name} should NOT allow table reservations');
        expect(v.whatsappReservation, isNull,
            reason: '${v.name} whatsappReservation must be null');
      }
    });

    test('Real-time operational status correctly reflects open and desenergizado venues', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final venues = container.read(mockVenuesProvider);

      // Venues open on Tuesday afternoon (cantinas / cervecerías with kitchen)
      final elTaurino = venues.firstWhere((v) => v.id == 'el_taurino');
      expect(elTaurino.isOpenNow, isTrue);
      expect(elTaurino.livePresence, greaterThan(0));

      final costaTercerAnillo = venues.firstWhere((v) => v.id == 'costa_tercer_anillo');
      expect(costaTercerAnillo.isOpenNow, isTrue);
      expect(costaTercerAnillo.livePresence, greaterThan(0));

      // Venues closed on Tuesday (nightclubs / rock bars opening later/weekend)
      final elGuachi = venues.firstWhere((v) => v.id == 'el_guachi');
      expect(elGuachi.isOpenNow, isFalse);
      expect(elGuachi.livePresence, equals(0));
      expect(elGuachi.closedReason, isNotNull);

      final lowClub = venues.firstWhere((v) => v.id == 'low_social_club');
      expect(lowClub.isOpenNow, isFalse);
      expect(lowClub.livePresence, equals(0));
      expect(lowClub.closedReason, contains('Jueves'));

      final foroDmt = venues.firstWhere((v) => v.id == 'foro_dmt');
      expect(foroDmt.isOpenNow, isFalse);
      expect(foroDmt.livePresence, equals(0));
    });

    test('Feed view mode defaults to compact (Lista Top) and toggles cleanly', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      expect(container.read(feedViewModeProvider), equals(ViewMode.compact));

      container.read(feedViewModeProvider.notifier).state = ViewMode.cards;
      expect(container.read(feedViewModeProvider), equals(ViewMode.cards));

      container.read(feedViewModeProvider.notifier).state = ViewMode.compact;
      expect(container.read(feedViewModeProvider), equals(ViewMode.compact));
    });

    test('Strict cover pricing and free admission verification', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final venues = container.read(mockVenuesProvider);

      // Cervecería de la Costa (todas las 10 sucursales) y Estación Colimita (2) SIN cover
      final costaVenues = venues.where((v) => v.id.startsWith('costa_')).toList();
      expect(costaVenues.length, equals(10));
      for (final v in costaVenues) {
        expect(v.hasCover, isFalse, reason: '${v.name} NO debe cobrar cover');
        expect(v.coverTag, equals('Sin Cover'));
        expect(v.upcomingEvents, isEmpty, reason: '${v.name} sin eventos ficticios');
      }

      final colimitaVenues = venues.where((v) => v.id.startsWith('colimita_')).toList();
      expect(colimitaVenues.length, equals(2));
      for (final v in colimitaVenues) {
        expect(v.hasCover, isFalse, reason: '${v.name} NO debe cobrar cover');
        expect(v.coverTag, equals('Sin Cover'));
        expect(v.upcomingEvents, isEmpty, reason: '${v.name} sin eventos ficticios');
      }

      // Únicos con cover: Guachi, Dos Puntos, Low Social Club, Foro DMT
      final guachi = venues.firstWhere((v) => v.id == 'el_guachi');
      expect(guachi.hasCover, isTrue);
      expect(guachi.coverDescription, contains('100'));

      final dosPuntos = venues.firstWhere((v) => v.id == 'dos_puntos');
      expect(dosPuntos.hasCover, isTrue);
      expect(dosPuntos.coverDescription, contains('180'));

      final low = venues.firstWhere((v) => v.id == 'low_social_club');
      expect(low.hasCover, isTrue);
      expect(low.coverDescription, contains('100'));

      final foroDmt = venues.firstWhere((v) => v.id == 'foro_dmt');
      expect(foroDmt.hasCover, isTrue);
      expect(foroDmt.coverDescription, contains('evento en vivo'));
    });

    test('Strict parking details match verified user specifications', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final venues = container.read(mockVenuesProvider);

      // Sin estacionamiento
      expect(venues.firstWhere((v) => v.id == 'el_taurino').parkingAvailable, isFalse);
      expect(venues.firstWhere((v) => v.id == 'colimita_constitucion').parkingAvailable, isFalse);
      expect(venues.firstWhere((v) => v.id == 'la_chintola').parkingAvailable, isFalse);

      // Plazas comerciales
      expect(venues.firstWhere((v) => v.id == 'costa_tercer_anillo').parkingDetails,
          'Estacionamiento Plaza del Carmen');
      expect(venues.firstWhere((v) => v.id == 'costa_san_fernando').parkingDetails,
          'Estacionamiento Plaza San Fernando');
      expect(venues.firstWhere((v) => v.id == 'el_gustito').parkingDetails,
          'Estacionamiento Plaza Vista Hermosa');
      expect(venues.firstWhere((v) => v.id == 'la_regional').parkingDetails,
          'Estacionamiento Plaza Vista Hermosa');

      // Disponibilidad variable según afluencia
      final variableParking = [
        'costa_sandoval',
        'costa_carranza',
        'costa_carranza_2',
        'costa_santa_fe',
        'costa_pablo_silva',
        'costa_la_paz',
        'costa_la_paz_2',
        'costa_griselda_alvarez',
        'almada_cantina',
        'santo_mezcal',
        'paraiso_drinks',
      ];
      for (final id in variableParking) {
        expect(venues.firstWhere((v) => v.id == id).parkingDetails,
            'Estacionamiento local (Disponibilidad variable según la afluencia)');
      }

      // Ningún establecimiento debe tener valet parking
      for (final v in venues) {
        if (v.parkingDetails != null) {
          expect(v.parkingDetails!.toLowerCase().contains('valet'), isFalse,
              reason: '${v.name} no debe mencionar valet parking');
        }
      }
    });

    test('Weekly events provider aggregates verified events with correct isToday evaluation and active dates in November', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      // El catálogo base no contiene eventos ficticios hardcodeados
      final weeklyEvents = container.read(weeklyEventsProvider);
      expect(weeklyEvents, isEmpty);

      final now = DateTime.now();
      final testEventToday = VenueEvent(
        id: 'test_event_today',
        title: 'Evento Hoy',
        dateDisplay: EventDateHelper.formatEventDate(now),
        eventDate: now,
      );
      final testEventTomorrow = VenueEvent(
        id: 'test_event_tomorrow',
        title: 'Evento Mañana',
        dateDisplay: EventDateHelper.formatEventDate(now.add(const Duration(days: 1))),
        eventDate: now.add(const Duration(days: 1)),
      );

      final dummyVenue = container.read(mockVenuesProvider).first.copyWith(
        upcomingEvents: [testEventTomorrow, testEventToday],
      );

      final testContainer = ProviderContainer(
        overrides: [
          mockVenuesProvider.overrideWith((ref) {
            final notifier = VenuesNotifier();
            notifier.state = [dummyVenue];
            return notifier;
          }),
        ],
      );
      addTearDown(testContainer.dispose);

      final aggregated = testContainer.read(weeklyEventsProvider);
      expect(aggregated.length, equals(2));
      expect(aggregated.first.event.id, equals('test_event_today'));
      expect(aggregated.first.event.isToday, isTrue);
      expect(aggregated.last.event.id, equals('test_event_tomorrow'));
    });

    test('Top ranked venues provider selects top 5 by occupancy/capacity', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final top5 = container.read(topRankedVenuesProvider);
      expect(top5.length, equals(5));

      for (int i = 0; i < top5.length - 1; i++) {
        expect(top5[i].capacityPercent >= top5[i + 1].capacityPercent, isTrue);
      }
    });

    testWidgets('VenueDetailBottomSheet prioritizes Hero photos and "Estoy aquí" above the fold and opens Ambiente lightbox', (tester) async {
      final container = ProviderContainer();
      final venues = container.read(mockVenuesProvider);
      final venueWithPhotos = venues.firstWhere((v) => v.ambientPhotos.isNotEmpty && v.isOpenNow);

      final scrollController = ScrollController();
      addTearDown(scrollController.dispose);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: VenueDetailBottomSheet(
                venue: venueWithPhotos,
                scrollController: scrollController,
              ),
            ),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Hero "Ver en Mapa" button, Action Dock, and "Estoy aquí" must appear immediately above the fold
      expect(find.text('Ver en Mapa'), findsOneWidget);
      expect(find.text('Estoy aquí'), findsOneWidget);
      expect(find.text('Cómo llegar'), findsOneWidget);
      expect(find.text('DiDi / Uber'), findsOneWidget);

      // Scroll down to the Ambiente strip section cleanly
      final ambienteHeader = find.text('AMBIENTE');
      await tester.ensureVisible(ambienteHeader);
      await tester.pumpAndSettle();

      // Ensure 'AMBIENTE' section header is present
      expect(ambienteHeader, findsOneWidget);
      expect(find.text('Fotografías del lugar'), findsOneWidget);

      // Tap on the first ambient photo thumbnail to open fullscreen lightbox
      final heroThumb = find.byType(Hero).first;
      await tester.ensureVisible(heroThumb);
      await tester.pumpAndSettle();
      await tester.tap(heroThumb);
      await tester.pumpAndSettle();

      // Check fullscreen lightbox header and photo position counter
      expect(find.text('Foto 1 de ${venueWithPhotos.ambientPhotos.length}'), findsOneWidget);
      expect(find.byIcon(Icons.close_rounded), findsWidgets);
    });

    testWidgets('VenueDetailBottomSheet dynamically switches pulse label between afternoon (Cómo va la tarde) and night (El pulso de la noche)', (tester) async {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final venues = container.read(mockVenuesProvider);
      final afternoonVenue = venues.firstWhere((v) => v.id == 'costa_tercer_anillo');

      final scrollAfternoon = ScrollController();
      addTearDown(scrollAfternoon.dispose);

      // 1. Tarde (3:30 PM) -> "Cómo va la tarde:"
      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: VenueDetailBottomSheet(
                venue: afternoonVenue,
                scrollController: scrollAfternoon,
                referenceTime: DateTime(2026, 12, 1, 15, 30),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('Cómo va la tarde:'));
      await tester.pumpAndSettle();
      expect(find.text('Cómo va la tarde:'), findsOneWidget);
      expect(find.text('El pulso de la noche:'), findsNothing);

      // 2. Noche (6:30 PM -> posterior al corte 6:00 PM) -> "El pulso de la noche:"
      final scrollNight = ScrollController();
      addTearDown(scrollNight.dispose);

      await tester.pumpWidget(
        ProviderScope(
          child: MaterialApp(
            home: Scaffold(
              body: VenueDetailBottomSheet(
                venue: afternoonVenue,
                scrollController: scrollNight,
                referenceTime: DateTime(2026, 12, 1, 18, 30),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.ensureVisible(find.text('El pulso de la noche:'));
      await tester.pumpAndSettle();
      expect(find.text('El pulso de la noche:'), findsOneWidget);
      expect(find.text('Cómo va la tarde:'), findsNothing);
    });
  });
}
