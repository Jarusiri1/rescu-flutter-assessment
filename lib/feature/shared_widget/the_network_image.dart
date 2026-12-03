import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:shimmer/shimmer.dart';

/// Standard network image with a shimmer placeholder.
///
/// The image is decoded at the size it is displayed (in device pixels), not at
/// the original resolution. Decoding a 4000px photo to show it in a 360px card
/// wastes a lot of memory in the image cache.
class TheNetworkImage extends StatelessWidget {
  final String url;
  final double? width;
  final double? height;
  final BoxFit fit;
  final BorderRadius? borderRadius;

  const TheNetworkImage({
    super.key,
    required this.url,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.borderRadius,
  });

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: borderRadius ?? BorderRadius.zero,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final dpr = MediaQuery.devicePixelRatioOf(context);
          return CachedNetworkImage(
            imageUrl: url,
            width: width,
            height: height,
            fit: fit,
            memCacheWidth: _devicePixels(width, constraints.maxWidth, dpr),
            memCacheHeight: _devicePixels(height, constraints.maxHeight, dpr),
            placeholder: (context, _) => Shimmer.fromColors(
              baseColor: Colors.grey.shade300,
              highlightColor: Colors.grey.shade100,
              child: Container(width: width, height: height, color: Colors.white),
            ),
            errorWidget: (context, _, __) => Container(
              width: width,
              height: height,
              color: Colors.grey.shade200,
              child: const Icon(Icons.image_not_supported_outlined),
            ),
          );
        },
      ),
    );
  }

  /// Returns the target size in device pixels, or null if the size is unknown.
  /// [explicit] wins when it is finite; otherwise [fromLayout] is used.
  static int? _devicePixels(double? explicit, double fromLayout, double dpr) {
    final logical = (explicit != null && explicit.isFinite) ? explicit : fromLayout;
    if (!logical.isFinite) return null;
    return (logical * dpr).round();
  }
}