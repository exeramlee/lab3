import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Круглий аватар: фото за посиланням або ініціали, якщо фото немає
/// чи його не вдалося завантажити.
class UserAvatar extends StatelessWidget {
  final String initials;
  final String? photoUrl;
  final double size;

  const UserAvatar({
    super.key,
    required this.initials,
    this.photoUrl,
    this.size = 96,
  });

  @override
  Widget build(BuildContext context) {
    final url = photoUrl;

    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(
        color: AppColors.primaryContainer,
        shape: BoxShape.circle,
      ),
      child: url == null
          ? _buildInitials()
          : Image.network(
              url,
              width: size,
              height: size,
              fit: BoxFit.cover,
              errorBuilder: (context, error, stackTrace) => _buildInitials(),
            ),
    );
  }

  Widget _buildInitials() {
    return Text(
      initials,
      style: TextStyle(
        fontSize: size / 3,
        fontWeight: FontWeight.w500,
        color: AppColors.onPrimaryContainer,
      ),
    );
  }
}
