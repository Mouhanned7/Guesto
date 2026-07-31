import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

/// Image (asset ou réseau) with graceful loading + error fallback.
class AppImage extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final double radius;

  const AppImage(
    this.url, {
    super.key,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.radius = 0,
  });

  @override
  Widget build(BuildContext context) {
    final img = url.startsWith('http')
        ? Image.network(
            url,
            width: width,
            height: height,
            fit: fit,
            loadingBuilder: (c, child, progress) {
              if (progress == null) return child;
              return _placeholder(shimmer: true);
            },
            errorBuilder: (c, e, s) => _placeholder(),
          )
        : Image.asset(
            url,
            width: width,
            height: height,
            fit: fit,
            errorBuilder: (c, e, s) => _placeholder(),
          );
    return radius > 0
        ? ClipRRect(borderRadius: BorderRadius.circular(radius), child: img)
        : img;
  }

  Widget _placeholder({bool shimmer = false}) => Container(
    width: width,
    height: height,
    color: AppColors.surfaceAlt,
    alignment: Alignment.center,
    child: Icon(
      shimmer ? Icons.restaurant : Icons.image_not_supported_outlined,
      color: AppColors.textFaint,
      size: 22,
    ),
  );
}

/// Circular avatar from a URL, falling back to initials on a tinted circle.
class Avatar extends StatelessWidget {
  final String? url;
  final String name;
  final double size;
  final Color? ringColor;

  const Avatar({
    super.key,
    this.url,
    required this.name,
    this.size = 44,
    this.ringColor,
  });

  String get _initials {
    final parts = name.trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    if (parts.length == 1) return parts.first.characters.first.toUpperCase();
    return (parts.first.characters.first + parts.last.characters.first)
        .toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    final ring = ringColor != null
        ? Border.all(color: ringColor!, width: 2)
        : null;
    final child = (url != null && url!.isNotEmpty)
        ? AppImage(url!, width: size, height: size, radius: size)
        : Container(
            width: size,
            height: size,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: AppColors.brandGradient,
            ),
            child: Text(
              _initials,
              style: TextStyle(
                fontSize: size * 0.36,
                fontWeight: FontWeight.w700,
                color: Colors.white,
              ),
            ),
          );
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(shape: BoxShape.circle, border: ring),
      child: ClipOval(child: child),
    );
  }
}
