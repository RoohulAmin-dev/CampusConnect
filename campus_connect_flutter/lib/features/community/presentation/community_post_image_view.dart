import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../data/community_service.dart';

class CommunityPostImageView extends StatefulWidget {
  const CommunityPostImageView({
    required this.communityService,
    required this.imageUrl,
    this.height = 260,
    this.fit = BoxFit.cover,
    super.key,
  });

  final CommunityService communityService;
  final String imageUrl;
  final double height;
  final BoxFit fit;

  @override
  State<CommunityPostImageView> createState() => _CommunityPostImageViewState();
}

class _CommunityPostImageViewState extends State<CommunityPostImageView> {
  late Future<Uint8List> _imageBytes;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(covariant CommunityPostImageView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl ||
        oldWidget.communityService != widget.communityService) {
      _loadImage();
    }
  }

  void _loadImage() {
    _imageBytes = widget.communityService.getPostImageBytes(widget.imageUrl);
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
