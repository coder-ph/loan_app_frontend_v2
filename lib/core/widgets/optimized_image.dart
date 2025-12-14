import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';

class OptimizedImage extends StatelessWidget {
  final String imageUrl;
  final double? width;
  final double? height;
  final BoxFit fit;
  final Widget? placeholder;
  final Widget? errorWidget;
  final bool useCaching;
  final Duration cacheTimeout;

  const OptimizedImage({
    super.key,
    required this.imageUrl,
    this.width,
    this.height,
    this.fit = BoxFit.cover,
    this.placeholder,
    this.errorWidget,
    this.useCaching = true,
    this.cacheTimeout = const Duration(days: 30),
  });

  @override
  Widget build(BuildContext context) {
    if (!useCaching || imageUrl.isEmpty) {
      return _buildBasicImage();
    }

    return CachedNetworkImage(
      imageUrl: imageUrl,
      width: width,
      height: height,
      fit: fit,
      placeholder: (context, url) => placeholder ?? _buildPlaceholder(),
      errorWidget: (context, url, error) => errorWidget ?? _buildErrorWidget(),
      fadeInDuration: const Duration(milliseconds: 300),
      fadeOutDuration: const Duration(milliseconds: 300),
      cacheManager: _getCacheManager(),
    );
  }

  Widget _buildBasicImage() {
    return Image.network(
      imageUrl,
      width: width,
      height: height,
      fit: fit,
      loadingBuilder: (context, child, loadingProgress) {
        if (loadingProgress == null) return child;
        return placeholder ?? _buildPlaceholder();
      },
      errorBuilder: (context, error, stackTrace) {
        return errorWidget ?? _buildErrorWidget();
      },
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      width: width,
      height: height,
      color: Colors.grey.shade200,
      child: const Icon(Icons.image, color: Colors.grey, size: 40),
    );
  }

  Widget _buildErrorWidget() {
    return Container(
      width: width,
      height: height,
      color: Colors.grey.shade200,
      child: const Icon(Icons.broken_image, color: Colors.grey, size: 40),
    );
  }

  dynamic _getCacheManager() {
    // Custom cache manager with optimized settings
    return null; // Uses default cache manager
  }
}

class PreloadImageBuilder extends StatefulWidget {
  final List<String> imageUrls;
  final Widget child;

  const PreloadImageBuilder({
    super.key,
    required this.imageUrls,
    required this.child,
  });

  @override
  State<PreloadImageBuilder> createState() => _PreloadImageBuilderState();
}

class _PreloadImageBuilderState extends State<PreloadImageBuilder> {
  @override
  void initState() {
    super.initState();
    _preloadImages();
  }

  void _preloadImages() {
    for (final url in widget.imageUrls) {
      precacheImage(NetworkImage(url), context);
    }
  }

  @override
  Widget build(BuildContext context) {
    return widget.child;
  }
}