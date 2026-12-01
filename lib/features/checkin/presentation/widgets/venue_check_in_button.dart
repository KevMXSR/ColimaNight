import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../transport/presentation/providers/transport_provider.dart';
import '../../../venues/domain/models/venue_model.dart';
import '../../../venues/domain/utils/venue_schedule_evaluator.dart';
import '../../../venues/presentation/providers/venue_providers.dart';
import '../../domain/models/check_in_record.dart';
import '../providers/check_in_provider.dart';

/// Tarjeta protagonista y no invasiva para participar en el pulso nocturno ("Estoy aquí").
/// Diseñada para motivar con recompensas discretas y feedback en la misma tarjeta
/// sin mostrar popups bloqueantes, permisos en segundo plano ni alertas punitivas.
class VenueCheckInButton extends ConsumerWidget {
  final VenueModel venue;
  final EdgeInsetsGeometry? margin;
  final VoidCallback? onOpenNavigation;

  const VenueCheckInButton({
    super.key,
    required this.venue,
    this.margin,
    this.onOpenNavigation,
  });

  Future<void> _openGoogleMapsDirections() async {
    if (onOpenNavigation != null) {
      onOpenNavigation!();
      return;
    }
    final uri = Uri.parse(
      'https://www.google.com/maps/dir/?api=1&destination=${venue.latitude},${venue.longitude}',
    );
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  String _formatDistance(double meters) {
    if (meters < 1000) return '${meters.round()} m';
    return '${(meters / 1000).toStringAsFixed(1)} km';
  }

  String _communityPulseHeadline(VenueModel venue) {
    final count = venue.livePresence;
    if (count >= 20) return '🔥 ¡Noche encendida! $count+ personas aquí';
    if (count >= 5) return '✨ Ambiente tomando ritmo ahorita';
    if (count > 0) return '👋 Primeros asistentes disfrutando hoy';
    return '¿Ya llegaste a ${venue.name}?';
  }

  double _pulseProgress(int count) {
    if (count <= 0) return 0.12;
    if (count < 5) return 0.32;
    if (count < 15) return 0.58;
    if (count < 25) return 0.80;
    return 1.0;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (venue.isPermanentlyClosed) {
      return const SizedBox.shrink();
    }

    final checkInState = ref.watch(checkInProvider);
    final quickVibesMap = ref.watch(venueQuickVibePulseProvider);
    final scheduleStatus = venue.dynamicScheduleStatus;

    final bool isCheckedIn = checkInState.isCheckedInAt(venue.id);
    final bool isLoading = checkInState.isLoading;
    final bool hasOutOfRange = checkInState.hasOutOfRangeNoticeFor(venue.id);
    final bool hasPermissionPaused = checkInState.hasPermissionPausedNoticeFor(venue.id);
    final CheckInQuickVibe? communityVibe = quickVibesMap[venue.id];

    return Container(
      margin: margin ?? const EdgeInsets.symmetric(vertical: 8),
      child: AnimatedSize(
        duration: const Duration(milliseconds: 280),
        curve: Curves.easeOutCubic,
        child: AnimatedSwitcher(
          duration: const Duration(milliseconds: 260),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _buildCurrentCard(
            context: context,
            ref: ref,
            checkInState: checkInState,
            scheduleStatus: scheduleStatus,
            isCheckedIn: isCheckedIn,
            isLoading: isLoading,
            hasOutOfRange: hasOutOfRange,
            hasPermissionPaused: hasPermissionPaused,
            communityVibe: communityVibe,
          ),
        ),
      ),
    );
  }

  Widget _buildCurrentCard({
    required BuildContext context,
    required WidgetRef ref,
    required CheckInState checkInState,
    required VenueScheduleStatus scheduleStatus,
    required bool isCheckedIn,
    required bool isLoading,
    required bool hasOutOfRange,
    required bool hasPermissionPaused,
    required CheckInQuickVibe? communityVibe,
  }) {
    // 1. Estado Activo: ¡Estás aquí! (Transformación In-Place sin diálogo bloqueante)
    if (isCheckedIn && checkInState.activeCheckIn != null) {
      final active = checkInState.activeCheckIn!;
      final selectedVibe = active.parsedQuickVibe ?? communityVibe;

      return Container(
        key: ValueKey('checked_in_${venue.id}'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0A241C), Color(0xFF0F1E28)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.neonGreen.withOpacity(0.65), width: 1.3),
          boxShadow: [
            BoxShadow(
              color: AppColors.neonGreen.withOpacity(0.16),
              blurRadius: 16,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.neonGreen.withOpacity(0.15),
                    border: Border.all(color: AppColors.neonGreen.withOpacity(0.6)),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    active.medalEmoji,
                    style: const TextStyle(fontSize: 20),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 7,
                            height: 7,
                            decoration: const BoxDecoration(
                              color: AppColors.neonGreen,
                              shape: BoxShape.circle,
                            ),
                          ),
                          const SizedBox(width: 5),
                          Flexible(
                            child: Text(
                              '¡ESTÁS AQUÍ! • ${active.remainingMinutes} min activos',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: AppTypography.badgeLabel.copyWith(
                                color: AppColors.neonGreen,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.6,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 2),
                      Text(
                        'Insignia: ${active.medalTitle}',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppTypography.bodyBold.copyWith(
                          color: Colors.white,
                          fontSize: 13.5,
                        ),
                      ),
                    ],
                  ),
                ),
                TextButton(
                  onPressed: () => ref.read(checkInProvider.notifier).checkOutEarly(),
                  style: TextButton.styleFrom(
                    foregroundColor: Colors.white60,
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    minimumSize: Size.zero,
                    tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  ),
                  child: const Text(
                    'Ya salí',
                    style: TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Divider(color: Colors.white.withOpacity(0.08), height: 1),
            const SizedBox(height: 10),
            Text(
              '¿Cómo sientes el ambiente ahorita? (Opcional en 1 toque)',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
                fontSize: 11,
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: CheckInQuickVibe.values.map((vibe) {
                final isSelected = selectedVibe == vibe;
                return GestureDetector(
                  onTap: () => ref
                      .read(checkInProvider.notifier)
                      .setQuickVibeTag(venue.id, vibe),
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.neonCyan.withOpacity(0.22)
                          : Colors.white.withOpacity(0.05),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: isSelected ? AppColors.neonCyan : Colors.white12,
                        width: isSelected ? 1.2 : 0.9,
                      ),
                    ),
                    child: Text(
                      '${vibe.emoji} ${vibe.label}',
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                        color: isSelected ? AppColors.neonCyan : Colors.white70,
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),
          ],
        ),
      );
    }

    // 2. Aviso Amigable Fuera de Rango (> 35m): Únicamente guía de llegada y distancia
    if (hasOutOfRange && checkInState.outOfRangeDistanceMeters != null) {
      final distText = _formatDistance(checkInState.outOfRangeDistanceMeters!);
      return Container(
        key: ValueKey('out_of_range_${venue.id}'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF10192A),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.neonCyan.withOpacity(0.45), width: 1.1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: AppColors.neonCyan.withOpacity(0.14),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.near_me_rounded, color: AppColors.neonCyan, size: 17),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Estás a $distText de distancia',
                    style: AppTypography.bodyBold.copyWith(color: Colors.white, fontSize: 14),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18, color: Colors.white54),
                  onPressed: () => ref.read(checkInProvider.notifier).dismissNotice(),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                  tooltip: 'Cerrar aviso',
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'Para cuidar que la guía sea real, "Estoy aquí" se habilita al llegar al establecimiento (dentro de 35 m).',
              style: AppTypography.caption.copyWith(
                color: AppColors.textSecondary,
                fontSize: 11.5,
                height: 1.35,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: _openGoogleMapsDirections,
                    icon: const Icon(Icons.navigation_rounded, size: 16),
                    label: const Text('Cómo llegar', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.neonCyan,
                      side: BorderSide(color: AppColors.neonCyan.withOpacity(0.6)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () {
                      ref.read(transportProvider).handleSmartRideRequest(
                            context,
                            lat: venue.latitude,
                            lng: venue.longitude,
                            destinationName: venue.name,
                          );
                    },
                    icon: const Icon(Icons.local_taxi_rounded, size: 16),
                    label: const Text('DiDi / Uber', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w700)),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: AppColors.neonAmber,
                      side: BorderSide(color: AppColors.neonAmber.withOpacity(0.55)),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      padding: const EdgeInsets.symmetric(vertical: 10),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      );
    }

    // 3. Aviso Suave si Ubicación está Pausada
    if (hasPermissionPaused) {
      return Container(
        key: ValueKey('permission_paused_${venue.id}'),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFF151726),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: Colors.white24),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.location_off_rounded, color: AppColors.textSecondary, size: 18),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Ubicación pausada en tu dispositivo',
                    style: AppTypography.bodyBold.copyWith(color: Colors.white, fontSize: 13.5),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close_rounded, size: 18, color: Colors.white54),
                  onPressed: () => ref.read(checkInProvider.notifier).dismissNotice(),
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'ColimaNight nunca te rastrea en segundo plano. Activa la ubicación un momento solo al pulsar este botón cuando ya estés ahí.',
              style: AppTypography.caption.copyWith(color: AppColors.textSecondary, fontSize: 11.5),
            ),
            const SizedBox(height: 10),
            Align(
              alignment: Alignment.centerRight,
              child: TextButton.icon(
                onPressed: () => ref.read(checkInProvider.notifier).performCheckIn(venue),
                icon: const Icon(Icons.refresh_rounded, size: 15, color: AppColors.neonCyan),
                label: const Text(
                  'Intentar de nuevo',
                  style: TextStyle(color: AppColors.neonCyan, fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ),
          ],
        ),
      );
    }

    // 4. Estado Invitador Protagonista (Disponible siempre salvo locales cerrados permanentemente)
    final double pulseFill = _pulseProgress(venue.livePresence);
    final bool isScheduleOpen = scheduleStatus.isOpenNow;

    return Container(
      key: ValueKey('invite_${venue.id}'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF19162D), Color(0xFF10192A)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: (isScheduleOpen ? AppColors.neonCyan : AppColors.neonViolet).withOpacity(0.45),
          width: 1.2,
        ),
        boxShadow: [
          BoxShadow(
            color: AppColors.neonViolet.withOpacity(0.16),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  isScheduleOpen
                      ? _communityPulseHeadline(venue)
                      : '¿Ya estás en ${venue.name}?',
                  style: AppTypography.bodyBold.copyWith(
                    color: Colors.white,
                    fontSize: 14,
                  ),
                ),
              ),
              const SizedBox(width: 6),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppColors.neonAmber.withOpacity(0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: AppColors.neonAmber.withOpacity(0.4)),
                ),
                child: const Text(
                  '🏅 +Insignia',
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.w800,
                    color: AppColors.neonAmber,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),

          // Termómetro sutil de ambiente comunitario
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: pulseFill,
              minHeight: 5,
              backgroundColor: Colors.white10,
              valueColor: AlwaysStoppedAnimation<Color>(
                venue.livePresence >= 20
                    ? AppColors.neonMagenta
                    : (venue.livePresence >= 5 ? AppColors.neonAmber : AppColors.neonCyan),
              ),
            ),
          ),

          if (!isScheduleOpen) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: scheduleStatus.badgeType.backgroundColor,
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: scheduleStatus.badgeType.borderColor),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(scheduleStatus.badgeType.icon, size: 12, color: scheduleStatus.badgeType.color),
                  const SizedBox(width: 5),
                  Flexible(
                    child: Text(
                      scheduleStatus.detailedStatus,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontSize: 10.5,
                        fontWeight: FontWeight.w700,
                        color: scheduleStatus.badgeType.color,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          if (communityVibe != null) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: AppColors.neonCyan.withOpacity(0.12),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                'Último reporte: ${communityVibe.emoji} ${communityVibe.label}',
                style: const TextStyle(
                  fontSize: 10.5,
                  color: AppColors.neonCyan,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],

          const SizedBox(height: 8),
          Text(
            isScheduleOpen
                ? 'Confirma en 1 toque para ayudar a otros a conocer el ambiente real. Sin registro previo.'
                : 'Si el establecimiento está abierto hoy y te encuentras dentro (35m), puedes confirmar tu visita.',
            style: AppTypography.caption.copyWith(
              color: AppColors.textSecondary,
              fontSize: 11.5,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            height: 46,
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: isLoading ? null : AppColors.cyanVioletGradient,
                color: isLoading ? AppColors.surfaceElevated : null,
                borderRadius: BorderRadius.circular(14),
                boxShadow: isLoading
                    ? null
                    : [
                        BoxShadow(
                          color: AppColors.neonCyan.withOpacity(0.28),
                          blurRadius: 12,
                          offset: const Offset(0, 3),
                        ),
                      ],
              ),
              child: ElevatedButton(
                onPressed: isLoading
                    ? null
                    : () => ref.read(checkInProvider.notifier).performCheckIn(venue),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.transparent,
                  shadowColor: Colors.transparent,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: isLoading
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                          strokeWidth: 2.2,
                          color: AppColors.neonCyan,
                        ),
                      )
                    : Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.waving_hand_rounded, color: Colors.black, size: 19),
                          const SizedBox(width: 8),
                          Text(
                            'Estoy aquí',
                            style: AppTypography.bodyBold.copyWith(
                              color: Colors.black,
                              fontWeight: FontWeight.w900,
                              letterSpacing: 0.4,
                              fontSize: 14.5,
                            ),
                          ),
                        ],
                      ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
