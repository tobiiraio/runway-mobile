import 'package:flutter/material.dart';
import '../theme/colors.dart';

class RunwayProgressBar extends StatelessWidget {
  final double progress;
  final double? expectedProgress;
  final Color color;
  final double height;

  const RunwayProgressBar({
    super.key,
    required this.progress,
    this.expectedProgress,
    required this.color,
    this.height = 6,
  });

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final clampedProgress = progress.clamp(0.0, 1.0);
        final clampedExpected = expectedProgress?.clamp(0.0, 1.0);

        return Stack(
          children: [
            Container(
              height: height,
              decoration: BoxDecoration(
                color: context.rwBorder,
                borderRadius: BorderRadius.circular(height / 2),
              ),
            ),
            Container(
              height: height,
              width: width * clampedProgress,
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [color, color.withValues(alpha: 0.7)],
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                ),
                borderRadius: BorderRadius.circular(height / 2),
                boxShadow: [
                  BoxShadow(color: color.withValues(alpha: 0.35), blurRadius: 6, offset: const Offset(0, 1)),
                ],
              ),
            ),
            if (clampedExpected != null)
              Positioned(
                left: (width * clampedExpected - 1).clamp(0.0, width - 2),
                child: Container(
                  width: 2,
                  height: height,
                  decoration: BoxDecoration(
                    color: context.rwTextSecondary.withValues(alpha: 0.5),
                    borderRadius: BorderRadius.circular(1),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
