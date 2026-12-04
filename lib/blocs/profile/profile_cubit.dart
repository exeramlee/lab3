import 'dart:async';
import 'dart:io';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/errors/auth_failure.dart';
import '../../core/repositories/auth_repository.dart';
import '../../core/repositories/storage_repository.dart';
import '../../core/repositories/user_profile_repository.dart';
import '../../core/services/analytics_service.dart';
import '../submission_status.dart';

enum ProfileOperation { updateName, updatePhoto, changePassword }

/// Стан збереження даних профілю.
class ProfileState {
  final ProfileOperation? operation;
  final SubmissionStatus submission;
  final AuthFailure? failure;

  const ProfileState({
    this.operation,
    this.submission = SubmissionStatus.idle,
    this.failure,
  });

  bool isBusy(ProfileOperation operation) =>
      this.operation == operation && submission == SubmissionStatus.inProgress;
}

/// Завантаження та редагування профілю: ім'я, фото, пароль.
/// Оновлений користувач приходить в AuthBloc зі стріму сеансу.
class ProfileCubit extends Cubit<ProfileState> {
  final AuthRepository _repository;
  final UserProfileRepository _profiles;
  final StorageRepository _storage;
  final String _userId;
  final AnalyticsService _analytics;

  ProfileCubit({
    required this._repository,
    required this._profiles,
    required this._storage,
    required this._userId,
    required this._analytics,
  }) : super(const ProfileState());

  Future<void> updateName(String fullName) {
    return _run(
      ProfileOperation.updateName,
      () async {
        await _repository.updateDisplayName(fullName: fullName);
        // Ім'я дублюється в документі профілю у Firestore. Запис не чекаємо:
        // без мережі Firestore відправить його пізніше, а джерело істини
        // для імені – Authentication.
        unawaited(
          _profiles
              .updateName(uid: _userId, fullName: fullName)
              .catchError((Object _) {}),
        );
      },
      AnalyticsEvents.profileUpdated,
    );
  }

  Future<void> updatePhoto(String? photoUrl) {
    return _run(
      ProfileOperation.updatePhoto,
      () => _repository.updatePhotoUrl(photoUrl: photoUrl),
      AnalyticsEvents.avatarChanged,
    );
  }

  /// Власне фото: завантажується у хмарне сховище, а посилання записується
  /// в профіль Authentication і в документ users/{uid} у Firestore.
  Future<void> uploadPhoto(File file) {
    return _run(ProfileOperation.updatePhoto, () async {
      final String url;
      try {
        url = (await _storage.uploadAvatar(userId: _userId, file: file)).url;
      } on Exception {
        throw const AuthFailure(
          code: AuthFailure.unknownCode,
          message: 'Не вдалося завантажити фото',
        );
      }
      await _repository.updatePhotoUrl(photoUrl: url);
      unawaited(
        _profiles
            .updatePhoto(uid: _userId, photoUrl: url)
            .catchError((Object _) {}),
      );
    }, AnalyticsEvents.avatarChanged);
  }

  Future<void> changePassword({
    required String currentPassword,
    required String newPassword,
  }) {
    return _run(
      ProfileOperation.changePassword,
      () => _repository.changePassword(
        currentPassword: currentPassword,
        newPassword: newPassword,
      ),
      AnalyticsEvents.passwordChanged,
    );
  }

  Future<void> _run(
    ProfileOperation operation,
    Future<void> Function() action,
    String analyticsEvent,
  ) async {
    emit(ProfileState(operation: operation, submission: SubmissionStatus.inProgress));
    try {
      await action();
      unawaited(_analytics.logEvent(analyticsEvent));
      emit(ProfileState(operation: operation, submission: SubmissionStatus.success));
    } on AuthFailure catch (failure) {
      emit(
        ProfileState(
          operation: operation,
          submission: SubmissionStatus.failure,
          failure: failure,
        ),
      );
    }
  }
}
