import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/app_venue_image.dart';
import '../../../../core/widgets/glass_container.dart';
import '../../../../core/widgets/neon_badge.dart';
import '../../domain/models/venue_model.dart';
import 'faded_red_report_button.dart';
import '../../../transport/presentation/widgets/neon_ride_button.dart';
import '../../../checkin/presentation/widgets/venue_check_in_button.dart';

class VenueDetailBottomSheet extends ConsumerWidget {
  final VenueModel venue;
  final ScrollController scrollController;

  const VenueDetailBottomSheet({
    super.key,
    required this.venue,
    required this.scrollController,
  });

  static Future<void> show(BuildContext context, VenueModel venue) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => DraggableScrollableSheet(
        initialChildSize: 0.9,
        minChildSize: 0.5,
        maxChildSize: 0.95,
        builder: (_, controller) => VenueDetailBottomSheet(
          venue: venue,
          scrollController: controller,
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

  void _openNavigation(BuildContext context) {
    // Abre Google Maps con las coordenadas del establecimiento en Colima
    final url =
        'https://www.google.com/maps/dir/?api=1&destination=${venue.latitude},${venue.longitude}';
    _launchUrl(url);
  }


  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.surface.withOpacity(0.92),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        border: Border.all(color: AppColors.glassBorder, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.6),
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
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Indicador de agarre tipo Uber / DiDi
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
              const SizedBox(height: 16),

              // Encabezado con Categoría, Título y Rating
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          venue.category.toUpperCase(),
                          style: AppTypography.badgeLabel.copyWith(
                            color: AppColors.neonCyan,
                            letterSpacing: 1.0,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          venue.name,
                          style: AppTypography.h1.copyWith(fontSize: 22),
                        ),
                        const SizedBox(height: 4),
                        Row(
                          children: [
                            const Icon(Icons.location_on, size: 14, color: AppColors.textSecondary),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                venue.zone,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: AppColors.neonAmber.withOpacity(0.5)),
                    ),
                    child: Column(
                      children: [
                        Row(
                          children: [
                            const Icon(Icons.star_rounded, color: AppColors.neonAmber, size: 18),
                            const SizedBox(width: 3),
                            Text(
                              venue.rating.toString(),
                              style: AppTypography.bodyBold.copyWith(fontSize: 14),
                            ),
                          ],
                        ),
                        Text(
                          '${venue.reviewsCount} reseñas',
                          style: AppTypography.caption.copyWith(fontSize: 9),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Fila de Insignias y Estatus en Vivo
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  NeonBadge.livePresence(venue.livePresence, showRadius: true),
                  NeonBadge.capacity(venue.capacityPercent),
                  // Badge de Cover
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceElevated,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: venue.hasCover
                            ? AppColors.neonAmber.withOpacity(0.6)
                            : AppColors.neonCyan.withOpacity(0.6),
                      ),
                    ),
                    child: Text(
                      '🎟️ ${venue.coverTag}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.bold,
                        color: venue.hasCover ? AppColors.neonAmber : AppColors.neonCyan,
                      ),
                    ),
                  ),
                  // Badge Dinámico de Horario / Apertura
                  Builder(
                    builder: (context) {
                      final status = venue.dynamicScheduleStatus;
                      return Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                        decoration: BoxDecoration(
                          color: status.badgeType.backgroundColor,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: status.badgeType.borderColor,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              status.badgeType.icon,
                              size: 13,
                              color: status.badgeType.color,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              status.isOpenNow ? 'Abierto (${venue.schedule})' : status.detailedStatus,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                                color: status.badgeType.color,
                              ),
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                  if (venue.hasLiveMusic)
                    NeonBadge.liveMusic(venue.liveMusicAct ?? 'En vivo'),
                  if (venue.isVipPresent)
                    NeonBadge.vip(venue.vipNote ?? 'VIP Activo'),
                  if (venue.hasPromo)
                    NeonBadge.promo(venue.promoHeadline ?? 'Promo 2x1'),
                  if (venue.parkingAvailable)
                    NeonBadge.parking(venue.parkingDetails ?? 'Estacionamiento disponible'),
                ],
              ),
              const SizedBox(height: 18),

              // Botón Principal Estilo Uber/DiDi: "Llevarme Ahí" (Cómo llegar)
              GestureDetector(
                onTap: () => _openNavigation(context),
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    gradient: AppColors.cyanVioletGradient,
                    borderRadius: BorderRadius.circular(18),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.neonCyan.withOpacity(0.4),
                        blurRadius: 16,
                        spreadRadius: 1,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.navigation_rounded, color: Colors.black, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        'LLEVARME AHÍ • ~${venue.estimatedMinutes} MIN',
                        style: AppTypography.bodyBold.copyWith(
                          color: Colors.black,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 10),

              // Botón de Transporte Inteligente Cyber-Night (DiDi / Uber)
              NeonRideButton(
                latitude: venue.latitude,
                longitude: venue.longitude,
                barName: venue.name,
              ),

              // Botón Directo de Reservaciones (WhatsApp o Enlace Online)
              if (venue.hasTableReservation) ...[
                const SizedBox(height: 12),
                GestureDetector(
                  onTap: () {
                    if (venue.reservationUrl != null && (venue.whatsappReservation == null || venue.whatsappReservation!.isEmpty)) {
                      _launchUrl(venue.reservationUrl!);
                      return;
                    }
                    final phone = venue.whatsappReservation ?? venue.reservationPhone ?? '523121234567';
                    final msg = Uri.encodeComponent(
                        'Hola, me gustaría consultar disponibilidad de mesa para hoy en ${venue.name} que vi en ColimaNight.');
                    _launchUrl('https://wa.me/$phone?text=$msg');
                  },
                  child: Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    decoration: BoxDecoration(
                      color: (venue.reservationUrl != null && (venue.whatsappReservation == null || venue.whatsappReservation!.isEmpty))
                          ? AppColors.neonCyan.withOpacity(0.18)
                          : const Color(0xFF25D366).withOpacity(0.18),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: (venue.reservationUrl != null && (venue.whatsappReservation == null || venue.whatsappReservation!.isEmpty))
                            ? AppColors.neonCyan.withOpacity(0.6)
                            : const Color(0xFF25D366).withOpacity(0.6),
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          (venue.reservationUrl != null && (venue.whatsappReservation == null || venue.whatsappReservation!.isEmpty))
                              ? Icons.table_bar_rounded
                              : Icons.chat_bubble_rounded,
                          color: (venue.reservationUrl != null && (venue.whatsappReservation == null || venue.whatsappReservation!.isEmpty))
                              ? AppColors.neonCyan
                              : const Color(0xFF25D366),
                          size: 18,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          (venue.reservationUrl != null && (venue.whatsappReservation == null || venue.whatsappReservation!.isEmpty))
                              ? 'RESERVAR MESA (COVERMANAGER)'
                              : 'RESERVAR MESA POR WHATSAPP',
                          style: AppTypography.bodyBold.copyWith(
                            color: (venue.reservationUrl != null && (venue.whatsappReservation == null || venue.whatsappReservation!.isEmpty))
                                ? AppColors.neonCyan
                                : const Color(0xFF25D366),
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else if (venue.id.startsWith('costa_') || venue.id.startsWith('colimita_')) ...[
                const SizedBox(height: 12),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 14),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.04),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: Colors.white12),
                  ),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.info_outline_rounded, color: AppColors.textSecondary, size: 16),
                      const SizedBox(width: 8),
                      Text(
                        'Acceso libre por orden de llegada (Sin reservación)',
                        style: AppTypography.caption.copyWith(
                          color: AppColors.textSecondary,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ],
                  ),
                ),
              ],

              // Agenda de Eventos y Cartelera
              if (venue.upcomingEvents.isNotEmpty) ...[
                const SizedBox(height: 20),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.event_available_rounded, color: AppColors.neonViolet, size: 16),
                        const SizedBox(width: 6),
                        Text(
                          'EVENTOS & CARTELERA',
                          style: AppTypography.badgeLabel.copyWith(
                            color: AppColors.neonViolet,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                    Text(
                      'Anuncios oficiales en redes',
                      style: AppTypography.caption.copyWith(color: AppColors.textMuted, fontSize: 10),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                ...venue.upcomingEvents.map((event) {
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
                                        child: const Text('Comprar', style: TextStyle(fontSize: 10, fontWeight: FontWeight.bold, color: Colors.white)),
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
                }),
              ],

              // Información de Admisión y Cover
              const SizedBox(height: 20),
              Text(
                'INFORMACIÓN DE ADMISIÓN & COVER',
                style: AppTypography.badgeLabel.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 10),
              GlassContainer(
                borderRadius: 14,
                padding: const EdgeInsets.all(12),
                borderColor: AppColors.glassBorder,
                fillColor: AppColors.surfaceElevated.withOpacity(0.6),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: (venue.hasCover ? AppColors.neonAmber : AppColors.neonCyan).withOpacity(0.15),
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        venue.hasCover ? Icons.confirmation_number_rounded : Icons.check_circle_outline_rounded,
                        color: venue.hasCover ? AppColors.neonAmber : AppColors.neonCyan,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            venue.hasCover ? 'Cover Requerido' : 'Admisión Libre / Sin Cover',
                            style: AppTypography.bodyBold.copyWith(fontSize: 14),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            venue.coverDescription ??
                                (venue.hasCover
                                    ? 'Consulta detalles en puerta o reservación'
                                    : 'Entrada libre sujeta a capacidad'),
                            style: AppTypography.caption.copyWith(color: AppColors.textSecondary),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              // Redes Sociales Oficiales del Lugar (Solo si cuenta con canales verificados)
              if (venue.instagramHandle != null ||
                  venue.secondaryInstagramHandle != null ||
                  venue.facebookUrl != null ||
                  venue.tikTokHandle != null ||
                  venue.websiteUrl != null) ...[
                const SizedBox(height: 20),
                Text(
                  'REDES SOCIALES & AMBIENTE EN VIVO',
                  style: AppTypography.badgeLabel.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: [
                    if (venue.instagramHandle != null)
                      SizedBox(
                        width: venue.secondaryInstagramHandle != null ? (MediaQuery.of(context).size.width - 50) / 2 : double.infinity,
                        child: _SocialButton(
                          icon: Icons.camera_alt_rounded,
                          label: venue.secondaryInstagramHandle != null ? 'Instagram Principal' : 'Instagram Oficial',
                          handle: venue.instagramHandle!,
                          color: const Color(0xFFE1306C),
                          onTap: () => _launchUrl('https://instagram.com/${venue.instagramHandle!.replaceAll('@', '')}'),
                        ),
                      ),
                    if (venue.secondaryInstagramHandle != null)
                      SizedBox(
                        width: (MediaQuery.of(context).size.width - 50) / 2,
                        child: _SocialButton(
                          icon: Icons.camera_alt_rounded,
                          label: venue.secondaryInstagramHandle == '@lapuertadelperreo.dog'
                              ? 'La Puerta del Perreo'
                              : 'Instagram Secundario',
                          handle: venue.secondaryInstagramHandle!,
                          color: const Color(0xFF833AB4),
                          onTap: () => _launchUrl(venue.secondaryInstagramUrl ?? 'https://instagram.com/${venue.secondaryInstagramHandle!.replaceAll('@', '')}'),
                        ),
                      ),
                    if (venue.facebookUrl != null)
                      SizedBox(
                        width: (MediaQuery.of(context).size.width - 50) / 2,
                        child: _SocialButton(
                          icon: Icons.facebook_rounded,
                          label: 'Facebook Oficial',
                          handle: venue.facebookHandle ?? 'Facebook',
                          color: const Color(0xFF1877F2),
                          onTap: () => _launchUrl(venue.facebookUrl!),
                        ),
                      ),
                    if (venue.tikTokHandle != null)
                      SizedBox(
                        width: (MediaQuery.of(context).size.width - 50) / 2,
                        child: _SocialButton(
                          icon: Icons.music_video_rounded,
                          label: 'TikTok Oficial',
                          handle: venue.tikTokHandle!,
                          color: AppColors.neonCyan,
                          onTap: () => _launchUrl('https://tiktok.com/@${venue.tikTokHandle!.replaceAll('@', '')}'),
                        ),
                      ),
                    if (venue.websiteUrl != null)
                      SizedBox(
                        width: (MediaQuery.of(context).size.width - 50) / 2,
                        child: _SocialButton(
                          icon: Icons.language_rounded,
                          label: 'Sitio Web Oficial',
                          handle: venue.websiteUrl!.replaceFirst('https://', '').replaceFirst('http://', '').replaceAll('/', ''),
                          color: const Color(0xFFF2761E),
                          onTap: () => _launchUrl(venue.websiteUrl!),
                        ),
                      ),
                  ],
                ),
              ],
              const SizedBox(height: 20),

              // Galería Visual / Ambiente del Lugar
              if (venue.ambientPhotos.isNotEmpty) ...[
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'AMBIENTE',
                      style: AppTypography.badgeLabel.copyWith(color: AppColors.textSecondary),
                    ),
                    Text(
                      'Fotografías del lugar',
                      style: AppTypography.caption.copyWith(color: AppColors.textMuted, fontSize: 11),
                    ),
                  ],
                ),
                const SizedBox(height: 10),
                SizedBox(
                  height: 120,
                  child: ListView.builder(
                    scrollDirection: Axis.horizontal,
                    itemCount: venue.ambientPhotos.length,
                    itemBuilder: (context, index) {
                      final photoUrl = venue.ambientPhotos[index];
                      return Padding(
                        padding: const EdgeInsets.only(right: 10),
                        child: GestureDetector(
                          onTap: () => _openAmbientGalleryLightbox(
                            context,
                            photos: venue.ambientPhotos,
                            initialIndex: index,
                            venueName: venue.name,
                            instagramHandle: venue.instagramHandle,
                          ),
                          child: Hero(
                            tag: 'ambient_photo_${venue.id}_$index',
                            child: AppVenueImage(
                              imageUrl: photoUrl,
                              width: 150,
                              fit: BoxFit.cover,
                              borderRadius: BorderRadius.circular(14),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 20),
              ],

              // Descripción y Horario
              Text(
                'SOBRE EL LUGAR',
                style: AppTypography.badgeLabel.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 8),
              Text(
                venue.description,
                style: AppTypography.bodyMedium.copyWith(height: 1.45),
              ),
              const SizedBox(height: 16),

              // Ficha de Horario & Estacionamiento
              GlassContainer(
                blur: 8,
                borderRadius: 16,
                padding: const EdgeInsets.all(14),
                child: Column(
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.wifi_tethering_rounded, color: AppColors.neonCyan, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Presencia Comunitaria:',
                          style: AppTypography.bodyBold,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            venue.livePresence >= 20
                                ? '${venue.livePresence}+ personas en radio de 40m'
                                : (venue.livePresence >= 5
                                    ? 'Ambiente animado (en ascenso)'
                                    : (venue.livePresence > 0
                                        ? 'Primeros asistentes en radio de 40m'
                                        : 'Ambiente en formación')),
                            style: AppTypography.bodyMedium.copyWith(
                              color: venue.livePresence >= 20
                                  ? AppColors.neonRedAlert
                                  : (venue.livePresence >= 5 ? AppColors.neonAmber : AppColors.neonCyan),
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        const Icon(Icons.access_time_rounded, color: AppColors.neonAmber, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Horario:',
                          style: AppTypography.bodyBold,
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            venue.schedule,
                            style: AppTypography.bodyMedium.copyWith(color: Colors.white),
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
                            venue.parkingDetails ?? 'Estacionamiento en zona',
                            style: AppTypography.bodyMedium.copyWith(color: AppColors.textSecondary),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 16),

              // Botón de Check-in Activo con Validación de 40m y Recompensa Digital
              VenueCheckInButton(
                venue: venue,
                margin: const EdgeInsets.only(top: 8, bottom: 4),
              ),

              // Botón con tono rojo desvanecido al final para reportes anónimos
              FadedRedReportButton(
                venue: venue,
                margin: const EdgeInsets.only(top: 8),
              ),
              const SizedBox(height: 32),
            ],
          ),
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

              // Área Principal de la Imagen (Adaptable a la pantalla con PageView e InteractiveViewer)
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

                    // Botón Anterior (para web / desktop / touch)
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

                    // Botón Siguiente (para web / desktop / touch)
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

              // Barra Inferior con Indicadores y Redes Oficiales
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                color: AppColors.surfaceElevated.withOpacity(0.9),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Indicador de Puntos (Dots)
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
