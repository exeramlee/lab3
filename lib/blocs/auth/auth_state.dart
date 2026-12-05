part of 'auth_bloc.dart';

/// Стан сеансу: unknown – поки Firebase ще відновлює сеанс.
enum AuthStatus { unknown, authenticated, unauthenticated }

/// Операція автентифікації, результат якої описує стан.
enum AuthOperation { signIn, signUp, resetPassword, signOut }

/// Стан автентифікації: хто увійшов і що відбувається з поточною дією.
class AuthState {
  final AuthStatus status;
  final AppUser? user;

  /// Остання операція та її етап. Екрани форм реагують на пару
  /// [operation] + [submission] через BlocListener.
  final AuthOperation? operation;
  final SubmissionStatus submission;
  final AuthFailure? failure;

  const AuthState({
    this.status = AuthStatus.unknown,
    this.user,
    this.operation,
    this.submission = SubmissionStatus.idle,
    this.failure,
  });

  /// Чи виконується саме ця операція.
  bool isBusy(AuthOperation operation) =>
      this.operation == operation && submission == SubmissionStatus.inProgress;

  AuthState withUser(AppUser? user) => AuthState(
    status: user == null ? AuthStatus.unauthenticated : AuthStatus.authenticated,
    user: user,
    operation: operation,
    submission: submission,
    failure: failure,
  );

  AuthState inProgress(AuthOperation operation) => AuthState(
    status: status,
    user: user,
    operation: operation,
    submission: SubmissionStatus.inProgress,
  );

  AuthState succeeded() => AuthState(
    status: status,
    user: user,
    operation: operation,
    submission: SubmissionStatus.success,
  );

  AuthState failed(AuthFailure failure) => AuthState(
    status: status,
    user: user,
    operation: operation,
    submission: SubmissionStatus.failure,
    failure: failure,
  );
}
