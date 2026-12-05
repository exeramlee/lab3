import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/profile/profile_cubit.dart';
import '../../blocs/submission_status.dart';
import '../../core/config/app_config.dart';
import '../../core/models/app_user.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/navigation/push_screen.dart';
import '../../core/services/crash_reporter.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import 'avatar_picker_sheet.dart';
import 'change_password_screen.dart';

/// Профіль користувача (ФВ-12): дані профілю, зміна пароля, вихід.
class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  void _openChangePassword() {
    pushScreen<void>(
      context,
      name: AppRoutes.changePassword,
      builder: (context) => const ChangePasswordScreen(),
    );
  }

  /// Вихід – це подія для AuthBloc; повідомлення покаже AuthGate.
  void _logout() {
    context.read<AuthBloc>().add(const SignOutRequested());
  }

  /// Повідомлення про збереження імені чи фото (зміна пароля має свій екран).
  void _onProfileState(BuildContext context, ProfileState state) {
    final messenger = ScaffoldMessenger.of(context);
    if (state.submission == SubmissionStatus.failure) {
      messenger.showMessage(state.failure!.message);
      return;
    }
    messenger.showMessage(switch (state.operation) {
      ProfileOperation.updatePhoto => 'Фото профілю оновлено',
      _ => 'Зміни збережено',
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<ProfileCubit, ProfileState>(
      listenWhen: (previous, current) =>
          current.operation != ProfileOperation.changePassword &&
          current.operation != null &&
          previous.submission != current.submission &&
          (current.submission == SubmissionStatus.success ||
              current.submission == SubmissionStatus.failure),
      listener: _onProfileState,
      child: _buildBody(context),
    );
  }

  Widget _buildBody(BuildContext context) {
    final user = context.watch<AppUser>();
    final isSigningOut = context.select(
      (AuthBloc bloc) => bloc.state.isBusy(AuthOperation.signOut),
    );

    return SafeArea(
      bottom: false,
      child: ListView(
        children: [
          const ScreenTitle('Профіль', fontSize: 28),
          Padding(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.formHorizontal,
              AppSpacing.small,
              AppSpacing.formHorizontal,
              AppSpacing.large,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: _ProfileAvatar(user: user)),
                const SizedBox(height: AppSpacing.medium),
                Text(
                  user.fullName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 22,
                    height: 28 / 22,
                    color: AppColors.onSurface,
                  ),
                ),
                Text(
                  user.email,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 14,
                    color: AppColors.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: AppSpacing.xLarge),
                // Новий ключ заповнює форму заново після зміни імені.
                _ProfileForm(key: ValueKey(user.displayName), user: user),
                const SizedBox(height: AppSpacing.medium),
                const Divider(),
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xSmall,
                  ),
                  leading: const Icon(
                    Icons.lock,
                    color: AppColors.onSurfaceVariant,
                  ),
                  title: const Text(
                    'Змінити пароль',
                    style: TextStyle(fontSize: 16, color: AppColors.onSurface),
                  ),
                  trailing: const Icon(
                    Icons.chevron_right,
                    color: AppColors.onSurfaceVariant,
                  ),
                  onTap: _openChangePassword,
                ),
                const Divider(),
                // ЛР № 7: показує, з якою конфігурацією зібрано застосунок.
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.xSmall,
                  ),
                  leading: const Icon(
                    Icons.settings_suggest,
                    color: AppColors.onSurfaceVariant,
                  ),
                  title: const Text(
                    'Середовище',
                    style: TextStyle(fontSize: 16, color: AppColors.onSurface),
                  ),
                  subtitle: Text(
                    '${AppConfig.label} · ${AppConfig.env}'
                    ' · логування: ${AppConfig.enableLogging ? 'увімкнено' : 'вимкнено'}',
                  ),
                ),
                const Divider(),
                const SizedBox(height: AppSpacing.medium),
                SecondaryButton(
                  label: 'Вийти з акаунта',
                  icon: Icons.logout,
                  isDestructive: true,
                  onPressed: isSigningOut ? null : _logout,
                ),
                if (kDebugMode) const _CrashlyticsTestSection(),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Форма редагування імені та прізвища. Email змінити не можна.
class _ProfileForm extends StatefulWidget {
  final AppUser user;

  const _ProfileForm({super.key, required this.user});

  @override
  State<_ProfileForm> createState() => _ProfileFormState();
}

class _ProfileFormState extends State<_ProfileForm> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;

  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController(text: widget.user.firstName);
    _lastNameController = TextEditingController(text: widget.user.lastName);
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    super.dispose();
  }

  void _save() {
    final cubit = context.read<ProfileCubit>();
    if (cubit.state.isBusy(ProfileOperation.updateName)) {
      return;
    }
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    final firstName = _firstNameController.text.trim();
    final lastName = _lastNameController.text.trim();

    FocusScope.of(context).unfocus();
    cubit.updateName('$firstName $lastName');
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _formKey,
      autovalidateMode: _autovalidateMode,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          AppTextField(
            label: "Ім'я",
            controller: _firstNameController,
            keyboardType: TextInputType.name,
            validator: (value) =>
                Validators.namePart(value, emptyMessage: "Введіть ім'я"),
          ),
          const SizedBox(height: AppSpacing.large),
          AppTextField(
            label: 'Прізвище',
            controller: _lastNameController,
            keyboardType: TextInputType.name,
            textInputAction: TextInputAction.done,
            validator: (value) =>
                Validators.namePart(value, emptyMessage: 'Введіть прізвище'),
          ),
          const SizedBox(height: AppSpacing.large),
          AppTextField(
            label: 'Email (змінити не можна)',
            initialValue: widget.user.email,
            readOnly: true,
          ),
          const SizedBox(height: AppSpacing.large),
          BlocBuilder<ProfileCubit, ProfileState>(
            buildWhen: (previous, current) =>
                previous.isBusy(ProfileOperation.updateName) !=
                current.isBusy(ProfileOperation.updateName),
            builder: (context, state) => PrimaryButton(
              label: 'Зберегти зміни',
              isLoading: state.isBusy(ProfileOperation.updateName),
              onPressed: _save,
            ),
          ),
        ],
      ),
    );
  }
}

/// Аватар із кнопкою зміни фото профілю.
class _ProfileAvatar extends StatefulWidget {
  final AppUser user;

  const _ProfileAvatar({required this.user});

  @override
  State<_ProfileAvatar> createState() => _ProfileAvatarState();
}

class _ProfileAvatarState extends State<_ProfileAvatar> {
  Future<void> _changePhoto() async {
    final cubit = context.read<ProfileCubit>();

    final choice = await showAvatarPicker(
      context,
      initials: widget.user.initials,
      currentPhotoUrl: widget.user.photoUrl,
    );
    if (choice == null || !mounted) {
      return;
    }
    final file = choice.file;
    await (file != null
        ? cubit.uploadPhoto(file)
        : cubit.updatePhoto(choice.photoUrl));

  }

  @override
  Widget build(BuildContext context) {
    final isLoading = context.select(
      (ProfileCubit cubit) => cubit.state.isBusy(ProfileOperation.updatePhoto),
    );

    return SizedBox(
      width: 108,
      height: 108,
      child: Stack(
        children: [
          UserAvatar(
            initials: widget.user.initials,
            photoUrl: widget.user.photoUrl,
          ),
          if (isLoading)
            const SizedBox.square(
              dimension: 96,
              child: Center(child: CircularProgressIndicator()),
            ),
          Positioned(
            right: 0,
            bottom: 0,
            child: Material(
              color: AppColors.primary,
              shape: const CircleBorder(
                side: BorderSide(color: AppColors.surface, width: 2),
              ),
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: isLoading ? null : _changePhoto,
                child: const SizedBox(
                  width: 44,
                  height: 44,
                  child: Icon(
                    Icons.photo_camera,
                    size: 20,
                    color: AppColors.onPrimary,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Кнопки для перевірки Crashlytics. Показуються лише в debug-збірці.
class _CrashlyticsTestSection extends StatelessWidget {
  const _CrashlyticsTestSection();

  Future<void> _sendNonFatal(BuildContext context) async {
    final crashReporter = context.read<CrashReporter>();
    final messenger = ScaffoldMessenger.of(context);

    await crashReporter.recordNonFatal(
      StateError('Тестова нефатальна помилка ЛР № 4'),
      StackTrace.current,
      reason: 'Перевірка інтеграції Crashlytics',
    );
    messenger.showMessage('Нефатальну помилку зареєстровано');
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: AppSpacing.large),
        const Text(
          'Перевірка Crashlytics (лише debug)',
          style: TextStyle(fontSize: 14, color: AppColors.onSurfaceVariant),
        ),
        const SizedBox(height: AppSpacing.small),
        SecondaryButton(
          label: 'Надіслати нефатальну помилку',
          onPressed: () => _sendNonFatal(context),
        ),
        const SizedBox(height: AppSpacing.small),
        SecondaryButton(
          label: 'Викликати збій застосунку',
          isDestructive: true,
          onPressed: context.read<CrashReporter>().crash,
        ),
      ],
    );
  }
}
