import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/profile/profile_cubit.dart';
import '../../blocs/submission_status.dart';
import '../../core/errors/auth_failure.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';

/// Зміна пароля (ФВ-13).
class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  final _currentPasswordController = TextEditingController();
  final _newPasswordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  String? _currentPasswordError;
  String? _newPasswordError;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateNewPassword(String? value) {
    if (_newPasswordError != null) {
      return _newPasswordError;
    }
    if (value == _currentPasswordController.text && value!.isNotEmpty) {
      return 'Новий пароль має відрізнятися від поточного';
    }
    return Validators.newPassword(value);
  }

  void _submit() {
    final cubit = context.read<ProfileCubit>();
    if (cubit.state.isBusy(ProfileOperation.changePassword)) {
      return;
    }
    _currentPasswordError = null;
    _newPasswordError = null;
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    FocusScope.of(context).unfocus();
    cubit.changePassword(
      currentPassword: _currentPasswordController.text,
      newPassword: _newPasswordController.text,
    );
  }

  /// Результат зміни пароля: успіх закриває екран, помилки – у поля або SnackBar.
  Future<void> _onProfileState(BuildContext context, ProfileState state) async {
    final messenger = ScaffoldMessenger.of(context);
    if (state.submission == SubmissionStatus.success) {
      messenger.showMessage('Пароль змінено');
      Navigator.of(context).pop();
      return;
    }
    await _showFailure(state.failure!, messenger);
  }

  Future<void> _showFailure(
    AuthFailure failure,
    ScaffoldMessengerState messenger,
  ) async {
    if (failure.requiresRecentLogin) {
      await _askToSignInAgain(failure.message);
      return;
    }
    switch (failure.field) {
      case AuthField.currentPassword:
        _currentPasswordError = failure.message;
      case AuthField.password:
        _newPasswordError = failure.message;
      case AuthField.email:
      case null:
        messenger.showMessage(failure.message);
        return;
    }
    _autovalidateMode = AutovalidateMode.onUserInteraction;
    _formKey.currentState!.validate();
  }

  /// Firebase вимагає недавнього входу: сеанс завершується, а користувач
  /// підтверджує особу на екрані входу й повторює зміну пароля.
  Future<void> _askToSignInAgain(String message) async {
    final authBloc = context.read<AuthBloc>();
    final navigator = Navigator.of(context);

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Потрібен повторний вхід'),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('Скасувати'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('Увійти знову'),
          ),
        ],
      ),
    );
    if (confirmed != true) {
      return;
    }
    navigator.popUntil((route) => route.isFirst);
    authBloc.add(const SignOutRequested());
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<ProfileCubit, ProfileState>(
      listenWhen: (previous, current) =>
          current.operation == ProfileOperation.changePassword &&
          previous.submission != current.submission &&
          (current.submission == SubmissionStatus.success ||
              current.submission == SubmissionStatus.failure),
      listener: _onProfileState,
      buildWhen: (previous, current) =>
          previous.isBusy(ProfileOperation.changePassword) !=
          current.isBusy(ProfileOperation.changePassword),
      builder: (context, state) =>
          _buildForm(state.isBusy(ProfileOperation.changePassword)),
    );
  }

  Widget _buildForm(bool isLoading) {
    return Scaffold(
      appBar: AppBar(title: const Text('Зміна пароля')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: _autovalidateMode,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.formHorizontal,
              AppSpacing.medium,
              AppSpacing.formHorizontal,
              AppSpacing.large,
            ),
            children: [
              AppTextField(
                label: 'Поточний пароль',
                controller: _currentPasswordController,
                isPassword: true,
                showPasswordToggle: true,
                autofillHints: const [AutofillHints.password],
                validator: (value) =>
                    _currentPasswordError ?? Validators.loginPassword(value),
                onChanged: (_) => _currentPasswordError = null,
              ),
              const SizedBox(height: AppSpacing.large),
              AppTextField(
                label: 'Новий пароль',
                controller: _newPasswordController,
                isPassword: true,
                showPasswordToggle: true,
                helperText: 'Щонайменше 8 символів, літери та цифри',
                autofillHints: const [AutofillHints.newPassword],
                validator: _validateNewPassword,
                onChanged: (_) => _newPasswordError = null,
              ),
              const SizedBox(height: AppSpacing.large),
              AppTextField(
                label: 'Повторіть новий пароль',
                controller: _confirmPasswordController,
                isPassword: true,
                showPasswordToggle: true,
                textInputAction: TextInputAction.done,
                validator: (value) => Validators.confirmPassword(
                  value,
                  _newPasswordController.text,
                ),
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: AppSpacing.xLarge),
              PrimaryButton(
                label: 'Змінити пароль',
                isLoading: isLoading,
                onPressed: _submit,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
