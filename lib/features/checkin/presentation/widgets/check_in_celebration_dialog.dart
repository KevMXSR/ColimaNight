import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/widgets/glass_container.dart';
import '../../domain/models/check_in_record.dart';

class CheckInCelebrationDialog extends StatelessWidget {
  final CheckInRecord checkIn;

  const CheckInCelebrationDialog({
    super.key,
    required this.checkIn,
  });

  static Future<void> show(BuildContext context, CheckInRecord checkIn) {
    return showDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (ctx) => CheckInCelebrationDialog(checkIn: checkIn),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: GlassContainer(
        borderRadius: 24,
        borderColor: AppColors.neonCyan.withOpacity(0.8),
        blur: 20,
        fillColor: AppColors.surfaceElevated.withOpacity(0.92),
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Icono / Medalla Animada
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: const LinearGradient(
                  colors: [AppColors.neonViolet, AppColors.neonCyan],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.neonCyan.withOpacity(0.4),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ],
              ),
              child: Center(
                child: Text(
                  checkIn.medalEmoji,
                  style: const TextStyle(fontSize: 38),
                ),
              ),
            ),
            const SizedBox(height: 18),

            // Título de la Medalla
            Text(
              '¡MEDALLA DESBLOQUEADA!',
              style: AppTypography.badgeLabel.copyWith(
                color: AppColors.neonAmber,
                fontSize: 12,
                letterSpacing: 2,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              checkIn.medalTitle,
              textAlign: TextAlign.center,
              style: AppTypography.h2.copyWith(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 10),

            // Descripción y Local
            Text(
              checkIn.medalDescription,
              textAlign: TextAlign.center,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 16),

            // Badge de TTL (2 Horas)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: AppColors.neonGreen.withOpacity(0.5)),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.timer_outlined, color: AppColors.neonGreen, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    'Presencia activa por 2 horas',
                    style: AppTypography.caption.copyWith(
                      color: AppColors.neonGreen,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 22),

            // Botón de Cierre
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: () => Navigator.of(context).pop(),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.neonCyan,
                  foregroundColor: Colors.black,
                  elevation: 6,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Text(
                  '¡CONTINUAR LA NOCHE!',
                  style: AppTypography.bodyBold.copyWith(
                    color: Colors.black,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
