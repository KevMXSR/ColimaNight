import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../venues/domain/models/venue_model.dart';
import '../providers/check_in_provider.dart';
import 'check_in_celebration_dialog.dart';

class VenueCheckInButton extends ConsumerWidget {
  final VenueModel venue;
  final EdgeInsetsGeometry? margin;

  const VenueCheckInButton({
    super.key,
    required this.venue,
    this.margin,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final checkInState = ref.watch(checkInProvider);
    final isCheckedIn = checkInState.isCheckedInAt(venue.id);
    final isLoading = checkInState.isLoading;

    // Si ya está registrado en este local y el check-in está vigente (< 2 horas)
    if (isCheckedIn && checkInState.activeCheckIn != null) {
      final remainingMins = checkInState.activeCheckIn!.remainingMinutes;
      return Container(
        margin: margin ?? const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: AppColors.neonGreen.withOpacity(0.12),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.neonGreen.withOpacity(0.6), width: 1.2),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.check_circle_rounded, color: AppColors.neonGreen, size: 20),
            const SizedBox(width: 8),
            Text(
              '¡Estás aquí! • $remainingMins min restantes',
              style: AppTypography.bodyBold.copyWith(
                color: AppColors.neonGreen,
                fontSize: 13,
              ),
            ),
          ],
        ),
      );
    }

    return Container(
      margin: margin ?? const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: AppColors.neonCyan.withOpacity(0.25),
            blurRadius: 14,
            spreadRadius: 1,
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 48,
        child: ElevatedButton(
            onPressed: isLoading
                ? null
                : () async {
                    final success = await ref
                        .read(checkInProvider.notifier)
                        .performCheckIn(venue);

                    if (context.mounted) {
                      if (success) {
                        final record = ref.read(checkInProvider).latestSuccessfulCheckIn;
                        if (record != null) {
                          CheckInCelebrationDialog.show(context, record);
                        }
                      } else {
                        final err = ref.read(checkInProvider).errorMessage;
                        if (err != null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(
                              content: Text(err),
                              backgroundColor: AppColors.surfaceElevated,
                              behavior: SnackBarBehavior.floating,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                                side: BorderSide(color: AppColors.neonAmber.withOpacity(0.8)),
                              ),
                            ),
                          );
                        }
                      }
                    }
                  },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.surfaceElevated,
              foregroundColor: AppColors.neonCyan,
              elevation: 4,
              side: BorderSide(
                color: AppColors.neonCyan.withOpacity(0.8),
                width: 1.4,
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            child: isLoading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: AppColors.neonCyan,
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.pin_drop_rounded, color: AppColors.neonCyan, size: 20),
                      const SizedBox(width: 8),
                      Text(
                        '📍 ¡YA LLEGUÉ! (CHECK-IN 40M)',
                        style: AppTypography.bodyBold.copyWith(
                          color: AppColors.neonCyan,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 1.1,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
    );
  }
}
