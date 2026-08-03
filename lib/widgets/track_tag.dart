import 'package:flutter/material.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';
import '../theme/typography.dart';

class TrackTag extends StatelessWidget {
  final String title;
  final String? hexColor;

  const TrackTag({super.key, required this.title, this.hexColor});

  @override
  Widget build(BuildContext context) {
    final color = RunwayColors.forTrack(title, hexColor);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 8,
          height: 8,
          decoration: BoxDecoration(color: color, shape: BoxShape.circle),
        ),
        const SizedBox(width: Spacing.xs),
        Text(
          title,
          style: TextStyle(
            fontFamily: RunwayTypography.fontFamily,
            fontSize: 12,
            fontWeight: FontWeight.w500,
            color: context.rwTextSecondary,
          ),
        ),
      ],
    );
  }
}
