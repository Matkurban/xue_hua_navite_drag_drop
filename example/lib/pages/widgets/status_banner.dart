import 'package:material_ui/material_ui.dart';

/// Shared status banner used across pages to highlight live drag/drop status.
class StatusBanner extends StatelessWidget {
  const StatusBanner({
    super.key,
    required this.icon,
    required this.message,
    this.textKey,
    this.isHighlighted = false,
  });

  final IconData icon;
  final String message;
  final Key? textKey;
  final bool isHighlighted;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final backgroundColor = isHighlighted
        ? colors.primaryContainer
        : colors.surfaceContainerHighest;
    final foregroundColor = isHighlighted
        ? colors.onPrimaryContainer
        : colors.onSurfaceVariant;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: backgroundColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Icon(icon, size: 18, color: foregroundColor),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              message,
              key: textKey,
              style: TextStyle(
                color: foregroundColor,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
