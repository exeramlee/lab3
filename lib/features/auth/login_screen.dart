import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../blocs/auth/auth_bloc.dart';
import '../../blocs/settings/settings_cubit.dart';
import '../../blocs/submission_status.dart';
import '../../core/errors/auth_failure.dart';
import '../../core/navigation/app_routes.dart';
import '../../core/theme/app_colors.dart';
import '../../core/theme/app_spacing.dart';
import '../../core/utils/validators.dart';
import '../../core/widgets/widgets.dart';
import 'register_screen.dart';
import 'reset_password_screen.dart';

/// Екран входу в акаунт (ФВ-2). Форма лише надсилає подію SignInSubmitted
/// в AuthBloc і показує його стан: індикатор завантаження та помилки полів.
/// Після успішного входу головний екран відкриває AuthGate.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  late final TextEditingController _emailController;
  final _passwordController = TextEditingController();

  AutovalidateMode _autovalidateMode = AutovalidateMode.disabled;
  String? _emailError;

  @override
  void initState() {
    super.initState();
    // Підставляємо email останнього входу (зберігається в SharedPreferences).
    _emailController = TextEditingController(
      text: context.read<SettingsCubit>().state.lastEmail,
    );
  }

  @override
  void dispose() {
    _emailController.dispose();
    _passwordController.dispose();
    super.dispose();
  }

  void _submit() {
    if (context.read<AuthBloc>().state.isBusy(AuthOperation.signIn)) {
      return;
    }
    _emailError = null;
    if (!_formKey.currentState!.validate()) {
      setState(() => _autovalidateMode = AutovalidateMode.onUserInteraction);
      return;
    }

    FocusScope.of(context).unfocus();
    //// Подія для BLoC; результат прийде як новий станКнопка надсилає подію SignInSubmitted////.
    context.read<AuthBloc>().add(
      SignInSubmitted(
        email: _emailController.text.trim(),
        password: _passwordController.text,
      ),
    );
  }

  /// Помилку поля email показує форма, решту – SnackBar в AuthGate.
  void _onAuthState(BuildContext context, AuthState state) {
    final failure = state.failure;
    if (failure != null && failure.field == AuthField.email) {
      _emailError = failure.message;
      _autovalidateMode = AutovalidateMode.onUserInteraction;
      _formKey.currentState!.validate();
    }
  }

  void _openRegister() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.register),
        builder: (context) => const RegisterScreen(),
      ),
    );
  }

  void _openResetPassword() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        settings: const RouteSettings(name: AppRoutes.resetPassword),
        builder: (context) =>
            ResetPasswordScreen(initialEmail: _emailController.text.trim()),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return BlocConsumer<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          current.operation == AuthOperation.signIn &&
          current.submission == SubmissionStatus.failure &&
          previous.submission != current.submission,
      listener: _onAuthState,
      buildWhen: (previous, current) =>
          previous.isBusy(AuthOperation.signIn) !=
          current.isBusy(AuthOperation.signIn),
      builder: (context, state) =>
          _buildForm(state.isBusy(AuthOperation.signIn)),
    );
  }

  Widget _buildForm(bool isLoading) {
    return Scaffold(
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            SliverFillRemaining(
              hasScrollBody: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(
                  AppSpacing.formHorizontal,
                  0,
                  AppSpacing.formHorizontal,
                  40,
                ),
                child: Form(
                  key: _formKey,
                  autovalidateMode: _autovalidateMode,
                  child: AutofillGroup(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 64),
                        const Text(
                          'Гарантія',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 32,
                            height: 40 / 32,
                            fontWeight: FontWeight.w500,
                            color: AppColors.onSurface,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.small),
                        const Text(
                          'Облік покупок і гарантій',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 16,
                            height: 24 / 16,
                            color: AppColors.onSurfaceVariant,
                          ),
                        ),
                        const SizedBox(height: AppSpacing.xxLarge),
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
                          textInputAction: TextInputAction.done,
                          autofillHints: const [AutofillHints.password],
                          validator: Validators.loginPassword,
                          onFieldSubmitted: (_) => _submit(),
                        ),
                        const SizedBox(height: AppSpacing.small),
                        Align(
                          alignment: Alignment.centerRight,
                          child: TextButton(
                            onPressed: isLoading ? null : _openResetPassword,
                            child: const Text('Забули пароль?'),
                          ),
                        ),
                        const SizedBox(height: AppSpacing.small),
                        PrimaryButton(
                          label: 'Увійти',
                          isLoading: isLoading,
                          onPressed: _submit,
                        ),
                        const Spacer(),
                        const SizedBox(height: AppSpacing.large),
                        SecondaryButton(
                          label: 'Створити акаунт',
                          onPressed: isLoading ? null : _openRegister,
                        ),
                      ],
                    ),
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
