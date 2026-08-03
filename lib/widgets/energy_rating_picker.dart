import 'package:flutter/material.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';

class EnergyRatingPicker extends StatelessWidget {
  final int? value;
  final ValueChanged<int> onChanged;

  const EnergyRatingPicker({super.key, required this.value, required this.onChanged});

  Color _colorForIndex(int i) {
    if (i <= 1) return RunwayColors.accentPink;
    if (i <= 2) return RunwayColors.accentYellow;
    if (i <= 3) return RunwayColors.accentYellow;
    if (i <= 4) return RunwayColors.accentGreen;
    return RunwayColors.accentBlue;
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: List.generate(5, (i) {
        final index = i + 1;
        final filled = value != null && index <= value!;
        final color = _colorForIndex(index);
        return GestureDetector(
          onTap: () => onChanged(index),
          child: Padding(
            padding: const EdgeInsets.only(right: Spacing.sm),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 28,
              height: 28,
              decoration: BoxDecoration(
                color: filled ? color : Colors.transparent,
                shape: BoxShape.circle,
                border: Border.all(color: filled ? color : context.rwBorder, width: 2),
              ),
              child: Center(
                child: Text(
                  '$index',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: filled ? Colors.white : context.rwTextSecondary,
                  ),
                ),
              ),
            ),
          ),
        );
      }),
    );
  }
}
