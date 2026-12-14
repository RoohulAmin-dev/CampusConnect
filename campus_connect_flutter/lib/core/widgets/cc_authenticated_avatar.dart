import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../network/api_client.dart';
import 'cc_avatar.dart';

class CcAuthenticatedAvatar extends StatefulWidget {
  const CcAuthenticatedAvatar({
    required this.name,
    this.imageUrl,

  

    this.apiClient,
    this.size = 40,
    this.refreshToken = 0,
    super.key,
  });

  final String name;
  final String? imageUrl;
  final ApiClient? apiClient;
  final double size;
  final int refreshToken;

  @override  State<CcAuthenticatedAvatar> createState() => _CcAuthenticatedAvatarState();
}

class _CcAuthenticatedAvatarState extends State<CcAuthenticatedAvatar> {
  Future<Uint8List>? _imageBytes;

  @override
  void initState() {
    super.initState();
    _loadImage();
  }

  @override
  void didUpdateWidget(covariant CcAuthenticatedAvatar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.imageUrl != widget.imageUrl ||
        oldWidget.apiClient != widget.apiClient ||
        oldWidget.refreshToken != widget.refreshToken) {
      _loadImage();
    }
  }

  void _loadImage() {
    final imageUrl = widget.imageUrl;
    final apiClient = widget.apiClient;
    if (imageUrl == null || apiClient == null) {
      _imageBytes = null;
      return;
    }
    final uri = Uri.tryParse(imageUrl);
    if (uri == null ||
        uri.hasScheme ||
        uri.hasAuthority ||
        !uri.path.startsWith('/api/users/')) {
      _imageBytes = null;
      return;
    }
    _imageBytes = apiClient.getBytes(imageUrl, authenticated: true);
  }

  @override
  Widget build(BuildContext context) {
    final future = _imageBytes;
    if (future == null) {
      return CcAvatar(name: widget.name, size: widget.size);
    }
    return FutureBuilder<Uint8List>(
      future: future,
      builder: (context, snapshot) {
        final bytes = snapshot.data;
        if (bytes == null) {
          return CcAvatar(name: widget.name, size: widget.size);
        }
        return CircleAvatar(
          radius: widget.size / 2,
          backgroundImage: MemoryImage(bytes),
        );
      },
    );
  }
}
