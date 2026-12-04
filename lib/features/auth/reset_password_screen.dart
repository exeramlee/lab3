import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/submission_status.dart';
import '../../core/errors/auth_failure.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';

/// Екран відновлення пароля через електронну пошту (ФВ-3).
class ResetPasswordScreen extends StatefulWidget {
  final String initialEmail;

  const ResetPasswordScreen({super.key, this.initialEmail = ''});

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;

  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  String? _emailError;

  @override
  void initState() {
    super.initState();
    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  void _submit() {
    if (context.read<AuthBloc>().state.isBusy(AuthOperation.resetPassword)) {
      return;
    }
    _emailError = null;
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    FocusScope.of(context).unfocus();
    context.read<AuthBloc>().add(
      PasswordResetSubmitted(_emailController.text.trim()),
    );
  }

  /// Успіх закриває екран (повідомлення покаже AuthGate); помилку поля
  /// email показує форма.
  void _onAuthState(BuildContext context, AuthState state) {
    if (state.submission == SubmissionStatus.success) {
      Navigator.of(context).pop();
      return;
    }
    if (state.failure?.field == AuthField.email) {
      _emailError = state.failure!.message;
      _autovalidateMode = AutovalidateMode.onUserInteraction;
      _formKey.currentState!.validate();
    }
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          current.operation == AuthOperation.resetPassword &&
          previous.submission != current.submission &&
          (current.submission == SubmissionStatus.success ||
              current.submission == SubmissionStatus.failure),
      listener: _onAuthState,
      buildWhen: (previous, current) =>
          previous.isBusy(AuthOperation.resetPassword) !=
          current.isBusy(AuthOperation.resetPassword),
      builder: (context, state) =>
          _buildForm(state.isBusy(AuthOperation.resetPassword)),
    );
  }

  Widget _buildForm(bool isLoading) {
    return Scaffold(
      appBar: AppBar(title: const Text('Відновлення пароля')),
      body: SafeArea(
        child: Form(
          key: _formKey,
          autovalidateMode: _autovalidateMode,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.formHorizontal,
              AppSpacing.small,
              AppSpacing.formHorizontal,
              AppSpacing.large,
            ),
            children: [
              const Text(
                'Введіть email, і ми надішлемо посилання для створення '
                'нового пароля.',
                style: TextStyle(
                  fontSize: 16,
                  height: 24 / 16,
                  color: AppColors.onSurfaceVariant,
                ),
              ),
              const SizedBox(height: AppSpacing.large),
              AppTextField(
                label: 'Email',
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.email],
                validator: (value) => _emailError ?? Validators.email(value),
                onChanged: (_) => _emailError = null,
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: AppSpacing.large),
              PrimaryButton(
                label: 'Надіслати посилання',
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
