import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../core/theme/app_theme.dart';
import '../models/passenger_models.dart';

/// Shared website-matched yellow oval brand pill for GoTurant.
class GoTurantOvalBadge extends StatelessWidget {
  final String label;
  final String? sublabel;
  final double fontSize;

  const GoTurantOvalBadge({
    super.key,
    this.label = 'GoTurant',
    this.sublabel,
    this.fontSize = 18,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: sublabel != null ? 16 : 16,
        vertical: sublabel != null ? 6 : 7,
      ),
      decoration: BoxDecoration(
        color: AppTheme.primaryYellow,
        borderRadius: BorderRadius.circular(999),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFFCA20).withAlpha(80),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              color: const Color(0xFF111827),
              fontWeight: FontWeight.w900,
              fontSize: fontSize,
              letterSpacing: -0.5,
              height: 1.05,
            ),
          ),
          if (sublabel != null)
            Text(
              sublabel!,
              style: const TextStyle(
                color: Color(0xFF111827),
                fontWeight: FontWeight.w800,
                fontSize: 9.5,
                letterSpacing: 0.4,
                height: 1.1,
              ),
            ),
        ],
      ),
    );
  }
}

/// 3D-shaded vehicle art matching the GoTurant website Our Services visuals.
class VehicleArt3D extends StatelessWidget {
  final VehicleCategory category;
  final double width;
  final double height;
  final bool podium;

  const VehicleArt3D({
    super.key,
    required this.category,
    this.width = 66,
    this.height = 46,
    this.podium = false,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final art = SvgPicture.asset(
      category.svgAsset,
      width: width,
      height: height,
      fit: BoxFit.contain,
    );
    if (!podium) return art;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E1E24) : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isDark ? Colors.white12 : const Color(0xFFE2E8F0),
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withAlpha(isDark ? 65 : 14),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: art,
    );
  }
}
