import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/errors/auth_failure.dart';
import '../../core/models/app_user.dart';
import '../../core/repositories/auth_repository.dart';
import '../../core/services/analytics_service.dart';
import '../submission_status.dart';

part 'auth_event.dart';
part 'auth_state.dart';

/// Керує реєстрацією, входом, виходом, відновленням пароля та сеансом.
///
/// Потік: екран надсилає подію -> BLoC викликає [AuthRepository] ->
/// BLoC емітить новий стан -> BlocBuilder / BlocListener оновлюють екран.
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository _repository;
  final AnalyticsService _analytics;

  AuthBloc({
    required this._repository,
    required this._analytics,
  }) : super(const AuthState()) {
    on<AuthStarted>(_onStarted);
    on<SignInSubmitted>(_onSignIn);
    on<SignUpSubmitted>(_onSignUp);
    on<PasswordResetSubmitted>(_onPasswordReset);
    on<SignOutRequested>(_onSignOut);
  }

  /// Підписка на сеанс: кожна зміна користувача стає новим станом.
  Future<void> _onStarted(AuthStarted event, Emitter<AuthState> emit) {
    return emit.forEach<AppUser?>(
      _repository.userChanges(),
      onData: (user) => state.withUser(user),
    );
  }
/////////////////Стан: виконується, потім успіх або помилка////
  Future<void> _onSignIn(
    SignInSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.inProgress(AuthOperation.signIn));
    try {
      await _repository.signIn(email: event.email, password: event.password);
      unawaited(_analytics.logLogin());
      emit(state.succeeded());
    } on AuthFailure catch (failure) {
      unawaited(
        _analytics.logEvent(
          AnalyticsEvents.loginFailed,
          parameters: {'reason': failure.code},
        ),
      );
      emit(state.failed(failure));
    }
  }

  Future<void> _onSignUp(
    SignUpSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.inProgress(AuthOperation.signUp));
    try {
      await _repository.signUp(
        fullName: event.fullName,
        email: event.email,
        password: event.password,
      );
      unawaited(_analytics.logSignUp());
      emit(state.succeeded());
    } on AuthFailure catch (failure) {
      emit(state.failed(failure));
    }
  }

  Future<void> _onPasswordReset(
    PasswordResetSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.inProgress(AuthOperation.resetPassword));
    try {
      await _repository.sendPasswordResetEmail(email: event.email);
      unawaited(_analytics.logEvent(AnalyticsEvents.passwordResetRequested));
      emit(state.succeeded());
    } on AuthFailure catch (failure) {
      emit(state.failed(failure));
    }
  }

  Future<void> _onSignOut(
    SignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.inProgress(AuthOperation.signOut));
    try {
      await _repository.signOut();
      emit(state.succeeded());
    } on AuthFailure catch (failure) {
      emit(state.failed(failure));
    }
  }
}
