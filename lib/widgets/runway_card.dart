import 'package:flutter/material.dart';
import '../theme/colors.dart';
import '../theme/spacing.dart';

class RunwayCard extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry? padding;
  final VoidCallback? onTap;

  const RunwayCard({super.key, required this.child, this.padding, this.onTap});

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        gradient: context.rwCardGradient,
        borderRadius: BorderRadius.circular(Spacing.radiusLg),
        border: Border.all(color: context.rwBorder),
        boxShadow: [
          BoxShadow(color: Colors.black.withValues(alpha: context.isDark ? 0.3 : 0.06), offset: const Offset(0, 4), blurRadius: 16),
          BoxShadow(color: Colors.black.withValues(alpha: context.isDark ? 0.1 : 0.03), offset: const Offset(0, 1), blurRadius: 2),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(Spacing.radiusLg),
        child: InkWell(
          borderRadius: BorderRadius.circular(Spacing.radiusLg),
          onTap: onTap,
          splashColor: RunwayColors.brandGlow,
          highlightColor: Colors.transparent,
          child: Padding(
            padding: padding ?? const EdgeInsets.all(Spacing.base),
            child: child,
          ),
        ),
      ),
    );
  }
}

/// Pill-shaped row button: label left, chevron right.
class PillRow extends StatelessWidget {
  final String label;
  final String? subtitle;
  final IconData? leadingIcon;
  final Color? accentColor;
  final VoidCallback? onTap;

  const PillRow({
    super.key,
    required this.label,
    this.subtitle,
    this.leadingIcon,
    this.accentColor,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final color = accentColor ?? RunwayColors.brand;
    return Container(
      decoration: BoxDecoration(
        color: context.rwSurfaceElevated,
        borderRadius: BorderRadius.circular(100),
        border: Border.all(color: context.rwBorder),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(100),
        child: InkWell(
          borderRadius: BorderRadius.circular(100),
          onTap: onTap,
          splashColor: color.withValues(alpha: 0.12),
          highlightColor: Colors.transparent,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
            child: Row(
              children: [
                if (leadingIcon != null) ...[
                  Icon(leadingIcon, size: 18, color: color),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: subtitle != null
                      ? Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600)),
                            Text(subtitle!, style: Theme.of(context).textTheme.bodySmall),
                          ],
                        )
                      : Text(label, style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w500)),
                ),
                Icon(Icons.chevron_right_rounded, size: 20, color: context.rwTextSecondary),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
