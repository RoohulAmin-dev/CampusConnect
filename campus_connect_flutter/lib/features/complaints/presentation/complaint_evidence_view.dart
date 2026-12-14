import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../data/complaint_service.dart';

class ComplaintEvidenceView extends StatefulWidget {
  const ComplaintEvidenceView({
    required this.complaintService,
    required this.imageUrl,
    this.height = 180,
    this.fit = BoxFit.cover,
    super.key,
  });

  final ComplaintService complaintService;
  final String imageUrl;
  final double height;
  final BoxFit fit;

  @override
  State<ComplaintEvidenceView> createState() => _ComplaintEvidenceViewState();
}

class _ComplaintEvidenceViewState extends State<ComplaintEvidenceView> {
  Future<Uint8List>? _imageBytes;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(covariant ComplaintEvidenceView oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl ||
        oldWidget.complaintService != widget.complaintService) {
      _loadImage();
    }
  }

  void _loadImage() {
    try {
      _imageBytes = widget.complaintService.getEvidenceImageBytes(
        widget.imageUrl,
      );
    } on Object {
      _imageBytes = Future<Uint8List>.error(
        StateError('Invalid complaint evidence URL.'),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final future = _imageBytes;
    if (future == null) return _imagePlaceholder(context, error: true);
    return FutureBuilder<Uint8List>(
      future: future,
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
              'Evidence image unavailable',
              style: Theme.of(context).textTheme.bodySmall,
            ),
          ],
        ],
      ),
    );
  }
}
