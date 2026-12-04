import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';

import '../../core/data/avatar_presets.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/widgets/widgets.dart';

/// Вибір користувача: нове посилання на фото або null, щоб прибрати фото.
typedef AvatarChoice = ({String? photoUrl, File? file});

/// Нижня панель вибору фото профілю з набору готових зображень.
/// Повертає null, якщо панель закрито без вибору.
Future<AvatarChoice?> showAvatarPicker(
  BuildContext context, {
  required String initials,
  required String? currentPhotoUrl,
}) {
  return showModalBottomSheet<AvatarChoice>(
    context: context,
    showDragHandle: true,
    builder: (context) => _AvatarPickerSheet(
      initials: initials,
      currentPhotoUrl: currentPhotoUrl,
    ),
  );
}

class _AvatarPickerSheet extends StatelessWidget {
  static const double _avatarSize = 72;

  final String initials;
  final String? currentPhotoUrl;

  const _AvatarPickerSheet({
    required this.initials,
    required this.currentPhotoUrl,
  });

  /// Знімок або файл із галереї; стискається, бо аватар невеликий.
  Future<void> _pick(BuildContext context, ImageSource source) async {
    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    try {
      final picked = await ImagePicker().pickImage(
        source: source,
        maxWidth: 800,
        imageQuality: 80,
      );
      if (picked != null) {
        navigator.pop<AvatarChoice>((photoUrl: null, file: File(picked.path)));
      }
    } on PlatformException {
      messenger.showMessage('Немає доступу до камери чи галереї');
    }
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.formHorizontal,
          0,
          AppSpacing.formHorizontal,
          AppSpacing.medium,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Фото профілю',
              style: TextStyle(fontSize: 22, color: AppColors.onSurface),
            ),
            const SizedBox(height: AppSpacing.medium),
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Зробити фото'),
              onTap: () => _pick(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Вибрати з галереї'),
              onTap: () => _pick(context, ImageSource.gallery),
            ),
            const SizedBox(height: AppSpacing.small),
            Wrap(
              alignment: WrapAlignment.spaceEvenly,
              spacing: AppSpacing.medium,
              runSpacing: AppSpacing.medium,
              children: [
                for (final url in AvatarPresets.urls)
                  InkWell(
                    customBorder: const CircleBorder(),
                    onTap: () => Navigator.of(context).pop<AvatarChoice>(
                      (photoUrl: url, file: null),
                    ),
                    child: UserAvatar(
                      initials: initials,
                      photoUrl: url,
                      size: _avatarSize,
                    ),
                  ),
              ],
            ),
            if (currentPhotoUrl != null) ...[
              const SizedBox(height: AppSpacing.large),
              SecondaryButton(
                label: 'Прибрати фото',
                icon: Icons.delete_outline,
                isDestructive: true,
                onPressed: () => Navigator.of(context).pop<AvatarChoice>(
                  (photoUrl: null, file: null),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
