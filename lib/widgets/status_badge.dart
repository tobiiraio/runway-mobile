import 'package:flutter/material.dart';
import '../theme/colors.dart';
import '../theme/typography.dart';

class StatusBadge extends StatelessWidget {
  final String status;

  const StatusBadge({super.key, required this.status});

  String get _label => switch (status) {
    'complete' => 'Complete',
    'ahead' => 'Ahead',
    'on-pace' => 'On Pace',
    'behind' => 'Behind',
    _ => status,
  };

  @override
  Widget build(BuildContext context) {
    final color = RunwayColors.forStatus(status);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.3), width: 0.8),
      ),
      child: Text(
        _label,
        style: TextStyle(
          fontFamily: RunwayTypography.fontFamily,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: color,
          letterSpacing: 0.4,
        ),
      ),
    );
  }
}
