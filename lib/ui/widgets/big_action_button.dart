import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

/// Buton mare, usor de apasat in teren. Apasare lunga = actiune secundara.
class BigActionButton extends StatelessWidget {
  const BigActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.onLongPress,
    this.icon = Icons.play_arrow_rounded,
    this.height = 64,
  });

  final String label;
  final VoidCallback? onPressed;
  final VoidCallback? onLongPress;
  final IconData icon;
  final double height;

  @override
  Widget build(BuildContext context) {
    final enabled = onPressed != null;
    return Material(
      color: enabled ? AppColors.accent : AppColors.surfaceHigh,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: onPressed,
        onLongPress: enabled ? onLongPress : null,
        child: SizedBox(
          height: height,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                icon,
                size: 28,
                color: enabled ? Colors.black : AppColors.textFaint,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 0.5,
                  color: enabled ? Colors.black : AppColors.textFaint,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
