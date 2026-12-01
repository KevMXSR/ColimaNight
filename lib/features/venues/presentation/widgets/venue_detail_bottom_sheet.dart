import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/utils/colima_time_context.dart';
import '../../../../core/utils/responsive_breakpoints.dart';
import '../../../../core/widgets/app_venue_image.dart';
import '../../../../core/widgets/glass_container.dart';
import '../../../../core/widgets/neon_badge.dart';
import '../../domain/models/venue_model.dart';
import '../providers/venue_providers.dart';
import '../views/venue_detail_map_view.dart';
import 'faded_red_report_button.dart';
import '../../../transport/presentation/providers/transport_provider.dart';
import '../../../checkin/presentation/widgets/venue_check_in_button.dart';

class VenueDetailBottomSheet extends ConsumerWidget {
  final VenueModel venue;
  final ScrollController scrollController;
  final bool isInsideMapView;
  final VoidCallback? onOpenMap;
  final DateTime? referenceTime;

  const VenueDetailBottomSheet({
    super.key,
    required this.venue,
    required this.scrollController,
    this.isInsideMapView = false,
    this.onOpenMap,
    this.referenceTime,
  });

  static Future<void> show(BuildContext context, VenueModel venue) {
    final parentNavigator = Navigator.of(context);
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetContext) => Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: ResponsiveBreakpoints.maxModalWidth),
          child: DraggableScrollableSheet(
            initialChildSize: 0.92,
            minChildSize: 0.52,
            maxChildSize: 0.96,
            builder: (_, controller) => VenueDetailBottomSheet(
              venue: venue,
              scrollController: controller,
              isInsideMapView: false,
              onOpenMap: () {
                Navigator.of(sheetContext).pop();
                parentNavigator.push(
                  PageRouteBuilder(
                    transitionDuration: const Duration(milliseconds: 350),
                    reverseTransitionDuration: const Duration(milliseconds: 300),
                    pageBuilder: (_, __, ___) => VenueDetailMapView(venue: venue),
                    transitionsBuilder: (_, animation, __, child) => FadeTransition(
                      opacity: animation,
                      child: child,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  void _openNavigation(VenueModel targetVenue) {
    final url =
        'https://www.google.com/maps/dir/?api=1&destination=${targetVenue.latitude},${targetVenue.longitude}';
    _launchUrl(url);
  }

  void _handleOpenMapFallback(BuildContext context, VenueModel targetVenue) {
    if (onOpenMap != null) {
      onOpenMap!();
      return;
    }
    final navigator = Navigator.of(context);
    final route = ModalRoute.of(context);
    if (route is PopupRoute) {
      navigator.pop();
    }
    navigator.push(
      PageRouteBuilder(
        transitionDuration: const Duration(milliseconds: 350),
        pageBuilder: (_, __, ___) => VenueDetailMapView(venue: targetVenue),
        transitionsBuilder: (_, animation, __, child) => FadeTransition(
          opacity: animation,
          child: child,
        ),
      ),
    );
  }

  String _communitySummaryText(VenueModel currentVenue) {
    final count = currentVenue.livePresence;
    if (count >= 20) return '$count+ personas confirmaron presencia hoy';
    if (count >= 5) return 'Ambiente animado (participación en ascenso)';
    if (count > 0) return 'Primeros asistentes disfrutando ahora';
    return 'Aún sin registros ahorita • ¡Sé el primero!';
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final venues = ref.watch(mockVenuesProvider);
    final currentVenue = venues.firstWhere(
      (v) => v.id == venue.id,
      orElse: () => venue,
    );
    final scheduleStatus = currentVenue.dynamicScheduleStatus;
    final bool canDismissModal = !isInsideMapView && (ModalRoute.of(context) is PopupRoute);

    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.96),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: AppColors.glassBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.65),
            blurRadius: 25,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        child: SingleChildScrollView(
          controller: scrollController,
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(18, 10, 18, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Indicador de agarre deslizable
              Center(
                child: Container(
                  width: 44,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: AppColors.textMuted.withOpacity(0.6),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              ),
              const SizedBox(height: 12),

              // 1. HERO VISUAL PANORÁMICO (Fotos reales primero + acceso rápido al Mapa)
              _VenueHeroCarousel(
                venue: currentVenue,
                height: isInsideMapView ? 165.0 : 205.0,
                showMapButton: !isInsideMapView,
                showCloseButton: canDismissModal,
                onOpenMap: () => _handleOpenMapFallback(context, currentVenue),
                onCloseModal: () => Navigator.of(context).pop(),
                onOpenLightbox: (initialIndex) => _openAmbientGalleryLightbox(
                  context,
                  photos: currentVenue.ambientPhotos,
                  initialIndex: initialIndex,
                  venueName: currentVenue.name,
                  instagramHandle: currentVenue.instagramHandle,
                ),
              ),
              const SizedBox(height: 14),

              // 2. IDENTIDAD DEL ESTABLECIMIENTO
              Text(
                currentVenue.name,
                style: AppTypography.h1.copyWith(fontSize: 22),
              ),
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.location_on_rounded, size: 14, color: AppColors.neonCyan),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      currentVenue.zone,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),

              // Chips esenciales compactos (Cover, Horario, Música, Promo, Estacionamiento, VIP)
              Wrap(
                spacing: 6,
                runSpacing: 6,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: currentVenue.hasCover
                            ? AppColors.neonAmber.withOpacity(0.6)
                            : AppColors.neonCyan.withOpacity(0.6),
                      ),
                    ),
                    child: Text(
                      '🎟️ ${currentVenue.coverTag}',
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.bold,
                        color: currentVenue.hasCover ? AppColors.neonAmber : AppColors.neonCyan,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4.5),
                    decoration: BoxDecoration(
                      color: scheduleStatus.badgeType.backgroundColor,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: scheduleStatus.badgeType.borderColor),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          scheduleStatus.badgeType.icon,
                          size: 12,
                          color: scheduleStatus.badgeType.color,
                        ),
                        const SizedBox(width: 4),
                        Flexible(
                          child: Text(
                            scheduleStatus.isOpenNow
                                ? 'Abierto (${currentVenue.schedule})'
                                : scheduleStatus.detailedStatus,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: scheduleStatus.badgeType.color,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (currentVenue.hasLiveMusic)
                    NeonBadge.liveMusic(currentVenue.liveMusicAct ?? 'En vivo'),
                  if (currentVenue.isVipPresent)
                    NeonBadge.vip(currentVenue.vipNote ?? 'VIP Activo'),
                  if (currentVenue.hasPromo)
                    NeonBadge.promo(currentVenue.promoHeadline ?? 'Promo 2x1'),
                  if (currentVenue.parkingAvailable)
                    NeonBadge.parking(currentVenue.parkingDetails ?? 'Estacionamiento'),
                ],
              ),
              const SizedBox(height: 14),

              // 3. TARJETA PROTAGONISTA ABOVE THE FOLD: "ESTOY AQUÍ" (Sin popups molestos)
              VenueCheckInButton(
                venue: currentVenue,
                margin: EdgeInsets.zero,
                onOpenNavigation: () => _openNavigation(currentVenue),
                referenceTime: referenceTime,
              ),
              const SizedBox(height: 12),

              // 4. DOCK COMPACTO DE ACCIONES RÁPIDAS (Cómo llegar | DiDi/Uber | Reservar)
              _buildActionDock(context, ref, currentVenue),

              // 5. AGENDA DE EVENTOS Y CARTELERA
              if (currentVenue.upcomingEvents.isNotEmpty) ...[
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          const Icon(Icons.event_available_rounded, color: AppColors.neonViolet, size: 16),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Text(
                              'EVENTOS & CARTELERA',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.badgeLabel.copyWith(
                                color: AppColors.neonViolet,
                                letterSpacing: 0.8,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Anuncios oficiales',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(color: AppColors.textMuted, fontSize: 10),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ...currentVenue.upcomingEvents.map((event) => _buildEventCard(event)),
              ],

              // 6. GALERÍA VISUAL / AMBIENTE DEL LUGAR (Conserva acceso al Lightbox)
              if (currentVenue.ambientPhotos.isNotEmpty) ...[
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'AMBIENTE',
                      style: AppTypography.badgeLabel.copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(width: 8),
                    Flexible(
                      child: Text(
                        'Fotografías del lugar',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.caption.copyWith(color: AppColors.textMuted, fontSize: 11),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 115,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: currentVenue.ambientPhotos.length,
                    itemBuilder: (context, index) {
                      final photoUrl = currentVenue.ambientPhotos[index];
                      return Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: GestureDetector(
                          onTap: () => _openAmbientGalleryLightbox(
                            context,
                            photos: currentVenue.ambientPhotos,
                            initialIndex: index,
                            venueName: currentVenue.name,
                            instagramHandle: currentVenue.instagramHandle,
                          ),
                          child: Hero(
                            tag: 'ambient_photo_${currentVenue.id}_$index',
                            child: AppVenueImage(
                              imageUrl: photoUrl,
                              width: 145,
                              fit: BoxFit.cover,
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
              ],

              // 7. SOBRE EL LUGAR, ADMISIÓN Y HORARIOS
              const SizedBox(height: 20),
              Text(
                'SOBRE EL LUGAR',
                style: AppTypography.badgeLabel.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              Text(
                currentVenue.description,
                style: AppTypography.bodyMedium.copyWith(height: 1.45),
              ),
              const SizedBox(height: 14),

              GlassContainer(
                blur: 8,
                borderRadius: 16,
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(Icons.auto_awesome_rounded, color: AppColors.neonCyan, size: 18),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                ColimaTimeContext.pulseSectionLabel(referenceTime),
                                style: AppTypography.bodyBold,
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _communitySummaryText(currentVenue),
                                style: AppTypography.bodyMedium.copyWith(
                                  color: currentVenue.livePresence >= 20
                                      ? AppColors.neonRedAlert
                                      : (currentVenue.livePresence >= 5
                                          ? AppColors.neonAmber
                                          : AppColors.neonCyan),
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(Icons.access_time_rounded, color: AppColors.neonAmber, size: 18),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text('Horario:', style: AppTypography.bodyBold),
                              const SizedBox(height: 2),
                              Text(
                                currentVenue.schedule,
                                style: AppTypography.bodyMedium.copyWith(color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Icon(Icons.local_parking_rounded, color: AppColors.neonCyan, size: 18),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            currentVenue.parkingDetails ?? 'Estacionamiento en zona',
                            style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          currentVenue.hasCover
                              ? Icons.confirmation_number_rounded
                              : Icons.check_circle_outline_rounded,
                          color: currentVenue.hasCover ? AppColors.neonAmber : AppColors.neonGreen,
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            currentVenue.hasCover
                                ? (currentVenue.coverDescription ?? 'Cover requerido en puerta')
                                : (currentVenue.coverDescription ?? 'Admisión libre sujeta a capacidad'),
                            style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              // 8. REDES SOCIALES OFICIALES DEL LUGAR
              if (currentVenue.instagramHandle != null ||
                  currentVenue.secondaryInstagramHandle != null ||
                  currentVenue.facebookUrl != null ||
                  currentVenue.tikTokHandle != null ||
                  currentVenue.websiteUrl != null) ...[
                const SizedBox(height: 20),
                Text(
                  'REDES SOCIALES OFICIALES',
                  style: AppTypography.badgeLabel.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 10),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final halfWidth = (constraints.maxWidth - 10) / 2;
                    return Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: [
                        if (currentVenue.instagramHandle != null)
                          SizedBox(
                            width: currentVenue.secondaryInstagramHandle != null ||
                                    currentVenue.facebookUrl != null ||
                                    currentVenue.tikTokHandle != null ||
                                    currentVenue.websiteUrl != null
                                ? halfWidth
                                : constraints.maxWidth,
                            child: _SocialButton(
                              icon: Icons.camera_alt_rounded,
                              label: currentVenue.secondaryInstagramHandle != null
                                  ? 'Instagram Principal'
                                  : 'Instagram Oficial',
                              handle: currentVenue.instagramHandle!,
                              color: const Color(0xFFE1306C),
                              onTap: () => _launchUrl(
                                'https://instagram.com/${currentVenue.instagramHandle!.replaceAll('@', '')}',
                              ),
                            ),
                          ),
                        if (currentVenue.secondaryInstagramHandle != null)
                          SizedBox(
                            width: halfWidth,
                            child: _SocialButton(
                              icon: Icons.camera_alt_rounded,
                              label: currentVenue.secondaryInstagramHandle == '@lapuertadelperreo.dog'
                                  ? 'La Puerta del Perreo'
                                  : 'Instagram Secundario',
                              handle: currentVenue.secondaryInstagramHandle!,
                              color: const Color(0xFF833AB4),
                              onTap: () => _launchUrl(
                                currentVenue.secondaryInstagramUrl ??
                                    'https://instagram.com/${currentVenue.secondaryInstagramHandle!.replaceAll('@', '')}',
                              ),
                            ),
                          ),
                        if (currentVenue.facebookUrl != null)
                          SizedBox(
                            width: halfWidth,
                            child: _SocialButton(
                              icon: Icons.facebook_rounded,
                              label: 'Facebook Oficial',
                              handle: currentVenue.facebookHandle ?? 'Facebook',
                              color: const Color(0xFF1877F2),
                              onTap: () => _launchUrl(currentVenue.facebookUrl!),
                            ),
                          ),
                        if (currentVenue.tikTokHandle != null)
                          SizedBox(
                            width: halfWidth,
                            child: _SocialButton(
                              icon: Icons.music_video_rounded,
                              label: 'TikTok Oficial',
                              handle: currentVenue.tikTokHandle!,
                              color: AppColors.neonCyan,
                              onTap: () => _launchUrl(
                                'https://tiktok.com/@${currentVenue.tikTokHandle!.replaceAll('@', '')}',
                              ),
                            ),
                          ),
                        if (currentVenue.websiteUrl != null)
                          SizedBox(
                            width: halfWidth,
                            child: _SocialButton(
                              icon: Icons.language_rounded,
                              label: 'Sitio Web Oficial',
                              handle: currentVenue.websiteUrl!
                                  .replaceFirst('https://', '')
                                  .replaceFirst('http://', '')
                                  .replaceAll('/', ''),
                              color: const Color(0xFFF2761E),
                              onTap: () => _launchUrl(currentVenue.websiteUrl!),
                            ),
                          ),
                      ],
                    );
                  },
                ),
              ],

              // 9. BOTÓN DISCRETO DE REPORTE ANÓNIMO AL PIE
              FadedRedReportButton(
                venue: currentVenue,
                margin: const EdgeInsets.only(top: 18),
              ),
              const SizedBox(height: 18),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildActionDock(BuildContext context, WidgetRef ref, VenueModel currentVenue) {
    final bool hasReservation = currentVenue.hasTableReservation;
    final bool isCoverManager = currentVenue.reservationUrl != null &&
        (currentVenue.whatsappReservation == null || currentVenue.whatsappReservation!.isEmpty);
    final bool isWalkInOnly =
        currentVenue.id.startsWith('costa_') || currentVenue.id.startsWith('colimita_');

    return Column(
      children: [
        Row(
          children: [
            Expanded(
              child: _CompactActionButton(
                icon: Icons.navigation_rounded,
                label: 'Cómo llegar',
                sublabel: '~${currentVenue.estimatedMinutes} min',
                accentColor: AppColors.neonCyan,
                onTap: () => _openNavigation(currentVenue),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _CompactActionButton(
                icon: Icons.local_taxi_rounded,
                label: 'DiDi / Uber',
                sublabel: 'Pedir viaje',
                accentColor: AppColors.neonMagenta,
                onTap: () => ref.read(transportProvider).handleSmartRideRequest(
                      context,
                      lat: currentVenue.latitude,
                      lng: currentVenue.longitude,
                      destinationName: currentVenue.name,
                    ),
              ),
            ),
            if (hasReservation) ...[
              const SizedBox(width: 8),
              Expanded(
                child: _CompactActionButton(
                  icon: isCoverManager ? Icons.table_bar_rounded : Icons.chat_bubble_rounded,
                  label: 'Reservar',
                  sublabel: isCoverManager ? 'En línea' : 'WhatsApp',
                  accentColor: isCoverManager ? AppColors.neonAmber : const Color(0xFF25D366),
                  onTap: () {
                    if (isCoverManager) {
                      _launchUrl(currentVenue.reservationUrl!);
                      return;
                    }
                    final phone = currentVenue.whatsappReservation ??
                        currentVenue.reservationPhone ??
                        '523121234567';
                    final msg = Uri.encodeComponent(
                      'Hola, me gustaría consultar disponibilidad de mesa para hoy en ${currentVenue.name} que vi en ColimaNight.',
                    );
                    _launchUrl('https://wa.me/$phone?text=$msg');
                  },
                ),
              ),
            ],
          ],
        ),
        if (!hasReservation && isWalkInOnly) ...[
          const SizedBox(height: 8),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.04),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.white12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.info_outline_rounded, color: AppColors.textSecondary, size: 14),
                const SizedBox(width: 6),
                Flexible(
                  child: Text(
                    'Acceso libre por orden de llegada (Sin reservación)',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.textSecondary,
                      fontWeight: FontWeight.w600,
                      fontSize: 11,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildEventCard(VenueEvent event) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      child: GlassContainer(
        borderRadius: 16,
        padding: const EdgeInsets.all(12),
        borderColor: event.isToday
            ? AppColors.neonViolet.withOpacity(0.7)
            : AppColors.glassBorder,
        fillColor: AppColors.surfaceElevated.withOpacity(0.65),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                if (event.isToday) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.neonViolet,
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'HOY',
                      style: TextStyle(
                        fontSize: 9,
                        fontWeight: FontWeight.w900,
                        color: Colors.white,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                if (event.isStoryAnnouncement) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFF833AB4), Color(0xFFFD1D1D), Color(0xFFFCB045)],
                      ),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.camera_alt_rounded, color: Colors.white, size: 9),
                        SizedBox(width: 3),
                        Text(
                          'HISTORIA IG',
                          style: TextStyle(
                            fontSize: 8.5,
                            fontWeight: FontWeight.w900,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                if (event.isSportsMatch) ...[
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: const Color(0xFF10B981),
                      borderRadius: BorderRadius.circular(6),
                    ),
                    child: const Text(
                      'TRANSMISIÓN EN PANTALLA',
                      style: TextStyle(
                        fontSize: 8.5,
                        fontWeight: FontWeight.w900,
                        color: Colors.black,
                      ),
                    ),
                  ),
                  const SizedBox(width: 6),
                ],
                Expanded(
                  child: Text(
                    event.dateDisplay,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.neonCyan,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (event.coverPrice != null)
                  Text(
                    event.coverPrice!,
                    style: AppTypography.caption.copyWith(
                      color: AppColors.neonAmber,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              event.title,
              style: AppTypography.bodyBold.copyWith(fontSize: 14),
            ),
            if (event.artistOrDj != null) ...[
              const SizedBox(height: 3),
              Text(
                '🎵 ${event.artistOrDj}',
                style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
              ),
            ],
            if (event.specialSchedule != null) ...[
              const SizedBox(height: 4),
              Row(
                children: [
                  const Icon(Icons.access_time_rounded, size: 12, color: AppColors.neonCyan),
                  const SizedBox(width: 4),
                  Expanded(
                    child: Text(
                      event.specialSchedule!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.caption.copyWith(
                        color: AppColors.neonCyan,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (venue.hasPromo && event.promoNote != null && event.promoNote!.isNotEmpty) ...[
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.neonAmber.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppColors.neonAmber.withOpacity(0.4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.local_offer_rounded, size: 11, color: AppColors.neonAmber),
                    const SizedBox(width: 4),
                    Flexible(
                      child: Text(
                        event.promoNote!,
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: AppColors.neonAmber,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
            if (event.isPresaleActive) ...[
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.neonViolet.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(color: AppColors.neonViolet.withOpacity(0.5)),
                ),
                child: Row(
                  children: [
                    const Icon(Icons.confirmation_number_rounded, size: 14, color: AppColors.neonViolet),
                    const SizedBox(width: 6),
                    Expanded(
                      child: Text(
                        event.presalePrice ?? 'Preventa Disponible',
                        style: const TextStyle(fontSize: 10.5, fontWeight: FontWeight.bold, color: Colors.white),
                      ),
                    ),
                    if (event.presaleUrl != null)
                      InkWell(
                        onTap: () => _launchUrl(event.presaleUrl!),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                          decoration: BoxDecoration(
                            color: AppColors.neonViolet,
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: const Text(
                            'Comprar',
                            style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ],
            if (event.sourceInstagramUrl != null) ...[
              const SizedBox(height: 8),
              InkWell(
                onTap: () => _launchUrl(event.sourceInstagramUrl!),
                borderRadius: BorderRadius.circular(8),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4.5),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF833AB4), Color(0xFFFD1D1D), Color(0xFFFCB045)],
                    ),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(Icons.camera_alt_rounded, size: 12, color: Colors.white),
                      const SizedBox(width: 5),
                      Text(
                        'Ver Anuncio Oficial ${event.sourceInstagramHandle ?? '@Instagram'}',
                        style: const TextStyle(
                          fontSize: 10.5,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(width: 3),
                      const Icon(Icons.open_in_new_rounded, size: 11, color: Colors.white),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  void _openAmbientGalleryLightbox(
    BuildContext context, {
    required List<String> photos,
    required int initialIndex,
    required String venueName,
    String? instagramHandle,
  }) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.94),
      builder: (ctx) => _AmbientGalleryLightboxDialog(
        photos: photos,
        initialIndex: initialIndex,
        venueName: venueName,
        instagramHandle: instagramHandle,
        onOpenInstagram: instagramHandle != null
            ? () {
                Navigator.of(ctx).pop();
                _launchUrl('https://instagram.com/${instagramHandle.replaceAll('@', '')}');
              }
            : null,
      ),
    );
  }
}

/// Portada panorámica deslizable con las fotografías reales del lugar, rating y salto rápido al mapa.
class _VenueHeroCarousel extends StatefulWidget {
  final VenueModel venue;
  final double height;
  final bool showMapButton;
  final bool showCloseButton;
  final VoidCallback onOpenMap;
  final VoidCallback onCloseModal;
  final ValueChanged<int> onOpenLightbox;

  const _VenueHeroCarousel({
    required this.venue,
    required this.height,
    required this.showMapButton,
    required this.showCloseButton,
    required this.onOpenMap,
    required this.onCloseModal,
    required this.onOpenLightbox,
  });

  @override
  State<_VenueHeroCarousel> createState() => _VenueHeroCarouselState();
}

class _VenueHeroCarouselState extends State<_VenueHeroCarousel> {
  late final PageController _pageController;
  int _currentIndex = 0;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void didUpdateWidget(covariant _VenueHeroCarousel oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.venue.id != widget.venue.id) {
      _currentIndex = 0;
      if (_pageController.hasClients) {
        _pageController.jumpToPage(0);
      }
    }
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.venue.ambientPhotos;
    final scheduleStatus = widget.venue.dynamicScheduleStatus;

    return SizedBox(
      height: widget.height,
      width: double.infinity,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          fit: StackFit.expand,
          children: [
            PageView.builder(
              controller: _pageController,
              itemCount: photos.length,
              onPageChanged: (idx) => setState(() => _currentIndex = idx),
              itemBuilder: (context, index) {
                return GestureDetector(
                  onTap: () => widget.onOpenLightbox(index),
                  child: AppVenueImage(
                    imageUrl: photos[index],
                    fit: BoxFit.cover,
                  ),
                );
              },
            ),

            // Gradiente sutil superior e inferior para contraste legible
            IgnorePointer(
              child: Container(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.black.withOpacity(0.55),
                      Colors.transparent,
                      Colors.black.withOpacity(0.85),
                    ],
                    stops: const [0.0, 0.45, 1.0],
                  ),
                ),
              ),
            ),

            // Fila Superior del Hero: Estado + Controles (Foto N/M, Mapa, Cerrar)
            Positioned(
              top: 10,
              left: 10,
              right: 10,
              child: LayoutBuilder(
                builder: (context, heroConstraints) {
                  final bool isCompactHero = heroConstraints.maxWidth < 310;
                  return Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: isCompactHero ? 7 : 9,
                            vertical: 5,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.68),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(color: scheduleStatus.badgeType.borderColor),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                scheduleStatus.badgeType.icon,
                                size: scheduleStatus.isOpenNow ? 8 : 11,
                                color: scheduleStatus.badgeType.color,
                              ),
                              const SizedBox(width: 4),
                              Flexible(
                                child: Text(
                                  scheduleStatus.badgeLabel,
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: isCompactHero ? 9.5 : 10.5,
                                    fontWeight: FontWeight.w800,
                                    color: scheduleStatus.badgeType.color,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (photos.length > 1)
                            GestureDetector(
                              onTap: () => widget.onOpenLightbox(_currentIndex),
                              child: Container(
                                margin: const EdgeInsets.only(right: 5),
                                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 4.5),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.65),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(color: Colors.white24),
                                ),
                                child: Text(
                                  '${_currentIndex + 1}/${photos.length}',
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          if (widget.showMapButton)
                            GestureDetector(
                              onTap: widget.onOpenMap,
                              child: Container(
                                padding: EdgeInsets.symmetric(
                                  horizontal: isCompactHero ? 8 : 10,
                                  vertical: 5,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.75),
                                  borderRadius: BorderRadius.circular(14),
                                  border: Border.all(color: AppColors.neonCyan.withOpacity(0.7)),
                                  boxShadow: [
                                    BoxShadow(
                                      color: AppColors.neonCyan.withOpacity(0.25),
                                      blurRadius: 8,
                                    ),
                                  ],
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    const Icon(Icons.map_outlined, size: 13, color: AppColors.neonCyan),
                                    const SizedBox(width: 4),
                                    Text(
                                      isCompactHero ? 'Mapa' : 'Ver en Mapa',
                                      style: const TextStyle(
                                        color: AppColors.neonCyan,
                                        fontSize: 10.5,
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          if (widget.showCloseButton) ...[
                            const SizedBox(width: 5),
                            GestureDetector(
                              onTap: widget.onCloseModal,
                              child: Container(
                                padding: const EdgeInsets.all(6),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity(0.7),
                                  shape: BoxShape.circle,
                                  border: Border.all(color: Colors.white24),
                                ),
                                child: const Icon(Icons.close_rounded, color: Colors.white, size: 15),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  );
                },
              ),
            ),

            // Fila Inferior del Hero: Categoría/Vibe + Puntos + Rating
            Positioned(
              bottom: 10,
              left: 10,
              right: 10,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Flexible(
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.neonViolet.withOpacity(0.32),
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: AppColors.neonViolet.withOpacity(0.6)),
                      ),
                      child: Text(
                        '${widget.venue.category.toUpperCase()} • ${widget.venue.vibeGenre.split('/').first.trim()}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.badgeLabel.copyWith(
                          color: AppColors.neonCyan,
                          fontSize: 9.5,
                          letterSpacing: 0.7,
                        ),
                      ),
                    ),
                  ),
                  if (photos.length > 1) ...[
                    const SizedBox(width: 8),
                    Row(
                      mainAxisSize: MainAxisSize.min,
                      children: List.generate(
                        photos.length.clamp(0, 6),
                        (i) => AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          margin: const EdgeInsets.symmetric(horizontal: 2),
                          width: _currentIndex == i ? 14 : 5,
                          height: 5,
                          decoration: BoxDecoration(
                            color: _currentIndex == i ? AppColors.neonCyan : Colors.white38,
                            borderRadius: BorderRadius.circular(3),
                          ),
                        ),
                      ),
                    ),
                  ],
                  const SizedBox(width: 8),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated.withOpacity(0.92),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(color: AppColors.neonAmber.withOpacity(0.55)),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(Icons.star_rounded, color: AppColors.neonAmber, size: 14),
                        const SizedBox(width: 3),
                        Text(
                          widget.venue.rating.toString(),
                          style: AppTypography.bodyBold.copyWith(fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CompactActionButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String sublabel;
  final Color accentColor;
  final VoidCallback onTap;

  const _CompactActionButton({
    required this.icon,
    required this.label,
    required this.sublabel,
    required this.accentColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
        decoration: BoxDecoration(
          color: accentColor.withOpacity(0.12),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: accentColor.withOpacity(0.5), width: 1.1),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: accentColor, size: 19),
            const SizedBox(height: 4),
            Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.bodyBold.copyWith(
                color: Colors.white,
                fontSize: 11.5,
              ),
            ),
            Text(
              sublabel,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: accentColor,
                fontSize: 9.5,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AmbientGalleryLightboxDialog extends StatefulWidget {
  final List<String> photos;
  final int initialIndex;
  final String venueName;
  final String? instagramHandle;
  final VoidCallback? onOpenInstagram;

  const _AmbientGalleryLightboxDialog({
    required this.photos,
    required this.initialIndex,
    required this.venueName,
    this.instagramHandle,
    this.onOpenInstagram,
  });

  @override
  State<_AmbientGalleryLightboxDialog> createState() => _AmbientGalleryLightboxDialogState();
}

class _AmbientGalleryLightboxDialogState extends State<_AmbientGalleryLightboxDialog> {
  late final PageController _pageController;
  late int _currentIndex;

  @override
  void initState() {
    super.initState();
    _currentIndex = widget.initialIndex;
    _pageController = PageController(initialPage: widget.initialIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final screenSize = MediaQuery.of(context).size;

    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: EdgeInsets.zero,
      child: Container(
        width: screenSize.width,
        height: screenSize.height,
        color: Colors.black.withOpacity(0.96),
        child: SafeArea(
          child: Column(
            children: [
              // Barra Superior
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                      decoration: BoxDecoration(
                        color: AppColors.neonViolet.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(6),
                        border: Border.all(color: AppColors.neonViolet.withOpacity(0.4)),
                      ),
                      child: const Text(
                        'AMBIENTE',
                        style: TextStyle(
                          color: AppColors.neonCyan,
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.8,
                        ),
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.venueName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            'Foto ${_currentIndex + 1} de ${widget.photos.length}',
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.65),
                              fontSize: 11,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Material(
                      color: Colors.transparent,
                      child: IconButton(
                        icon: Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.12),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.close_rounded, color: Colors.white, size: 22),
                        ),
                        onPressed: () => Navigator.of(context).pop(),
                        tooltip: 'Cerrar',
                      ),
                    ),
                  ],
                ),
              ),

              // Área Principal de la Imagen
              Expanded(
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    PageView.builder(
                      controller: _pageController,
                      itemCount: widget.photos.length,
                      onPageChanged: (index) {
                        setState(() {
                          _currentIndex = index;
                        });
                      },
                      itemBuilder: (context, index) {
                        final photo = widget.photos[index];
                        return Center(
                          child: InteractiveViewer(
                            minScale: 1.0,
                            maxScale: 4.0,
                            child: SizedBox(
                              width: screenSize.width,
                              height: screenSize.height,
                              child: Center(
                                child: AppVenueImage(
                                  imageUrl: photo,
                                  fit: BoxFit.contain,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),

                    if (widget.photos.length > 1 && _currentIndex > 0)
                      Positioned(
                        left: 12,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(24),
                            onTap: () {
                              _pageController.previousPage(
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeInOut,
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.55),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white24),
                              ),
                              child: const Icon(Icons.chevron_left_rounded, color: Colors.white, size: 28),
                            ),
                          ),
                        ),
                      ),

                    if (widget.photos.length > 1 && _currentIndex < widget.photos.length - 1)
                      Positioned(
                        right: 12,
                        child: Material(
                          color: Colors.transparent,
                          child: InkWell(
                            borderRadius: BorderRadius.circular(24),
                            onTap: () {
                              _pageController.nextPage(
                                duration: const Duration(milliseconds: 280),
                                curve: Curves.easeInOut,
                              );
                            },
                            child: Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.black.withOpacity(0.55),
                                shape: BoxShape.circle,
                                border: Border.all(color: Colors.white24),
                              ),
                              child: const Icon(Icons.chevron_right_rounded, color: Colors.white, size: 28),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // Barra Inferior
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                color: AppColors.surfaceElevated.withOpacity(0.9),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (widget.photos.length > 1) ...[
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(
                          widget.photos.length,
                          (i) => AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            margin: const EdgeInsets.symmetric(horizontal: 3),
                            width: _currentIndex == i ? 18 : 6,
                            height: 6,
                            decoration: BoxDecoration(
                              color: _currentIndex == i ? AppColors.neonCyan : Colors.white24,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                    ],
                    Text(
                      'Desliza para ver todas las fotos • Pellizca para hacer zoom',
                      textAlign: TextAlign.center,
                      style: AppTypography.caption.copyWith(color: Colors.white54, fontSize: 11),
                    ),
                    if (widget.instagramHandle != null && widget.onOpenInstagram != null) ...[
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: widget.onOpenInstagram,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.camera_alt_rounded, color: Color(0xFFE1306C), size: 14),
                            const SizedBox(width: 6),
                            Text(
                              'Ver perfil oficial (${widget.instagramHandle})',
                              style: const TextStyle(
                                color: Color(0xFFE1306C),
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(width: 4),
                            const Icon(Icons.open_in_new_rounded, color: Color(0xFFE1306C), size: 12),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SocialButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final String handle;
  final Color color;
  final VoidCallback onTap;

  const _SocialButton({
    required this.icon,
    required this.label,
    required this.handle,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: AppColors.surfaceElevated,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: color.withOpacity(0.4)),
        ),
        child: Row(
          children: [
            Icon(icon, color: color, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.caption.copyWith(color: AppColors.textMuted, fontSize: 10),
                  ),
                  Text(
                    handle,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppTypography.bodyBold.copyWith(fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
