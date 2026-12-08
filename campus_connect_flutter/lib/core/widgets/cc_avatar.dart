import 'package:material_ui/material_ui.dart';

import '../theme/app_colors.dart';

class CcAvatar extends StatelessWidget {
  const CcAvatar({this.name, this.imageUrl, this.size = 40, super.key});

  final String? name;
  final String? imageUrl;
  final double size;

  String get _initials {
    final parts = (name ?? '').trim().split(RegExp(r'\s+'));
    if (parts.isEmpty || parts.first.isEmpty) return '?';
    final firstInitial = String.fromCharCode(parts.first.runes.first);
    if (parts.length == 1) return firstInitial.toUpperCase();
    final lastInitial = String.fromCharCode(parts.last.runes.first);
    return '$firstInitial$lastInitial'.toUpperCase();
  }

  @override
  Widget build(BuildContext context) {
    return CircleAvatar(
      radius: size / 2,
      backgroundColor: AppColors.indigoContainer,
      foregroundColor: AppColors.indigo,
      backgroundImage: imageUrl == null ? null : NetworkImage(imageUrl!),
      child: imageUrl == null
          ? Text(
              _initials,
              style: TextStyle(
                fontSize: size * 0.34,
                fontWeight: FontWeight.w700,
              ),
            )
          : null,
    );
  }
}
