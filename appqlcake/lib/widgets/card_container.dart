import 'package:flutter/material.dart';
import '../core/colors.dart';

class CardContainer extends StatelessWidget {
  final Widget child;
  final double? elevation;
  final EdgeInsets? padding;

  const CardContainer({
    super.key,
    required this.child,
    this.elevation = 4,
    this.padding,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: elevation,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      color: AppColors.card,
      child: Padding(
        padding: padding ?? const EdgeInsets.all(16),
        child: child,
      ),
    );
  }
}
