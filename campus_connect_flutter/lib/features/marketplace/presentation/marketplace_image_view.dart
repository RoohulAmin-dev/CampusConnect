import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../data/marketplace_service.dart';

class MarketplaceImageView extends StatefulWidget {
  const MarketplaceImageView({
    required this.marketplaceService,
    required this.imageUrl,
    this.height = 220,
    this.fit = BoxFit.cover,
    super.key,
  });

  final MarketplaceService marketplaceService;
  final String imageUrl;
  final double height;
  final BoxFit fit;

  @override
  State<MarketplaceImageView> createState() => _MarketplaceImageViewState();
}

class _MarketplaceImageViewState extends State<MarketplaceImageView> {
  late Future<Uint8List> _imageBytes;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(covariant MarketplaceImageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl ||
        oldWidget.marketplaceService != widget.marketplaceService) {
      _loadImage();
    }
  }

  void _loadImage() {
    _imageBytes = widget.marketplaceService.getImageBytes(widget.imageUrl);
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Uint8List>(
      future: _imageBytes,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return _imagePlaceholder(context, error: true);
        }
        final bytes = snapshot.data;
        if (bytes == null) return _imagePlaceholder(context);
        return Image.memory(
          bytes,
          width: double.infinity,
          height: widget.height,
          fit: widget.fit,
          errorBuilder: (context, error, stackTrace) =>
              _imagePlaceholder(context, error: true),
        );
      },
    );
  }

  Widget _imagePlaceholder(BuildContext context, {bool error = false}) {
    return Container(
      width: double.infinity,
      height: widget.height,
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      alignment: Alignment.center,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            error ? Icons.broken_image_outlined : Icons.image_outlined,
            size: 32,
            color: Theme.of(context).colorScheme.onSurfaceVariant,
          ),
          if (error) ...[
            const SizedBox(height: 6),
            Text(
              'Image unavailable',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
