import 'package:flutter/material.dart';

import '../foundations/lumie_colors.dart';
import '../foundations/lumie_shapes.dart';
import '../foundations/lumie_spacing.dart';

class LumieCard extends StatelessWidget {
  const LumieCard({
    super.key,
    required this.child,
    this.onTap,
    this.selected = false,
    this.padding = const EdgeInsets.all(LumieSpacing.x6),
  });

  final Widget child;
  final VoidCallback? onTap;
  final bool selected;
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context) {
    final card = Material(
      color: selected ? LumieColors.raisedPurple : LumieColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: LumieShapes.cardBorderRadius,
        side: selected
            ? const BorderSide(color: LumieColors.lavender)
            : BorderSide.none,
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Padding(padding: padding, child: child),
      ),
    );

    return Semantics(button: onTap != null, selected: selected, child: card);
  }
}
