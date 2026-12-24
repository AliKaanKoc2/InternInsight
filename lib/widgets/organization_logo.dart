import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';

/// Organization logo with a building icon as fallback, for organizations
/// without a logo and for images that cannot be loaded (e.g. offline).
class OrganizationLogo extends StatelessWidget {
  const OrganizationLogo({super.key, required this.url, this.size = 48});

  final String url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = SizedBox(
      width: size,
      height: size,
      child: Icon(
        Icons.business_outlined,
        size: size * 0.6,
        color: AppColors.primary,
      ),
    );
    if (url.trim().isEmpty) return fallback;

    return Image.network(
      url,
      width: size,
      height: size,
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }
}
