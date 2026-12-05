import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/submission_status.dart';
import '../../core/errors/auth_failure.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';

/// Екран реєстрації (ФВ-1).
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  String? _emailError;
  String? _passwordError;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (context.read<AuthBloc>().state.isBusy(AuthOperation.signUp)) {
      return;
    }
    _emailError = null;
    _passwordError = null;
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    FocusScope.of(context).unfocus();
    context.read<AuthBloc>().add(
      SignUpSubmitted(
        fullName: _nameController.text.trim(),
        email: _emailController.text.trim(),
        password: _passwordController.text,
      ),
    );
  }

  /// Реакція на результат реєстрації: помилки полів показує форма
  /// (решту – AuthGate), після успіху екран закривається.
  void _onAuthState(BuildContext context, AuthState state) {
    if (state.submission == SubmissionStatus.success) {
      Navigator.of(context).popUntil((route) => route.isFirst);
      return;
    }
    switch (state.failure?.field) {
      case AuthField.email:
        _emailError = state.failure!.message;
      case AuthField.password:
        _passwordError = state.failure!.message;
      case AuthField.currentPassword:
      case null:
        return;
    }
    _autovalidateMode = AutovalidateMode.onUserInteraction;
    _formKey.currentState!.validate();
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          current.operation == AuthOperation.signUp &&
          previous.submission != current.submission &&
          (current.submission == SubmissionStatus.success ||
              current.submission == SubmissionStatus.failure),
      listener: _onAuthState,
      buildWhen: (previous, current) =>
          previous.isBusy(AuthOperation.signUp) !=
          current.isBusy(AuthOperation.signUp),
      builder: (context, state) =>
          _buildForm(state.isBusy(AuthOperation.signUp)),
    );
  }

  Widget _buildForm(bool isLoading) {
    return Scaffold(
      appBar: AppBar(title: const Text('Створити акаунт')),
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.formHorizontal,
                  AppSpacing.small,
                  AppSpacing.formHorizontal,
                  AppSpacing.large,
                ),
                child: Form(
                  key: _formKey,
                  autovalidateMode: _autovalidateMode,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      const Text(
                        'Зареєструйтесь, щоб зберігати чеки та гарантії й мати '
                        'до них доступ з усіх своїх пристроїв.',
                        style: TextStyle(
                          fontSize: 14,
                          height: 20 / 14,
                          color: AppColors.onSurfaceVariant,
                        ),
                      ),
                      const SizedBox(height: AppSpacing.large),
                      AppTextField(
                        label: "Ім'я та прізвище",
                        controller: _nameController,
                        keyboardType: TextInputType.name,
                        autofillHints: const [AutofillHints.name],
                        validator: Validators.fullName,
                      ),
                      const SizedBox(height: AppSpacing.large),
                      AppTextField(
                        label: 'Email',
                        controller: _emailController,
                        keyboardType: TextInputType.emailAddress,
                        autofillHints: const [AutofillHints.email],
                        validator: (value) =>
                            _emailError ?? Validators.email(value),
                        onChanged: (_) => _emailError = null,
                      ),
                      const SizedBox(height: AppSpacing.large),
                      AppTextField(
                        label: 'Пароль',
                        controller: _passwordController,
                        isPassword: true,
                        showPasswordToggle: true,
                        helperText: 'Щонайменше 8 символів, літери та цифри',
                        autofillHints: const [AutofillHints.newPassword],
                        validator: (value) =>
                            _passwordError ?? Validators.newPassword(value),
                        onChanged: (_) => _passwordError = null,
                      ),
                      const SizedBox(height: AppSpacing.large),
                      AppTextField(
                        label: 'Повторіть пароль',
                        controller: _confirmPasswordController,
                        isPassword: true,
                        showPasswordToggle: true,
                        textInputAction: TextInputAction.done,
                        validator: (value) => Validators.confirmPassword(
                          value,
                          _passwordController.text,
                        ),
                        onFieldSubmitted: (_) => _submit(),
                      ),
                      const SizedBox(height: AppSpacing.xLarge),
                      PrimaryButton(
                        label: 'Зареєструватися',
                        isLoading: isLoading,
                        onPressed: _submit,
                      ),
                      const Spacer(),
                      const SizedBox(height: AppSpacing.large),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            'Вже маєте акаунт?',
                            style: TextStyle(
                              fontSize: 14,
                              color: AppColors.onSurfaceVariant,
                            ),
                          ),
                          TextButton(
                            onPressed: isLoading
                                ? null
                                : () => Navigator.of(context).pop(),
                            child: const Text('Увійти'),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
