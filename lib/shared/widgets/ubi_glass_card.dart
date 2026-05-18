import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:ubi/core/constants/ubi_colors.dart';

class UbiGlassCard extends StatelessWidget {
  final Widget child;
  final Color? glowColor;
  final double borderRadius;
  final EdgeInsetsGeometry? padding;
  final BoxConstraints? constraints;
  final VoidCallback? onTap;

  const UbiGlassCard({
    super.key,
    required this.child,
    this.glowColor,
    this.borderRadius = 16.0,
    this.padding,
    this.constraints,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(borderRadius),
      child: BackdropFilter(
        filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: onTap,
            borderRadius: BorderRadius.circular(borderRadius),
            child: Container(
              padding: padding,
              constraints: constraints,
              decoration: BoxDecoration(
                color: UbiColors.bgGlass,
                borderRadius: BorderRadius.circular(borderRadius),
                border: Border.all(
                  color: glowColor?.withValues(alpha: 0.3) ?? UbiColors.borderSubtle,
                  width: 1,
                ),
                boxShadow: glowColor != null ? [
                  BoxShadow(
                    color: glowColor!.withValues(alpha: 0.15),
                    blurRadius: 20,
                    spreadRadius: 2,
                  ),
                ] : null,
              ),
              child: child,
            ),
          ),
        ),
      ),
    );
  }
}
