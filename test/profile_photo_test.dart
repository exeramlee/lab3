import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:lab6/blocs/profile/profile_cubit.dart';
import 'package:lab6/blocs/submission_status.dart';
import 'package:lab6/core/models/app_user.dart';
import 'package:lab6/core/repositories/in_memory_repositories.dart';

import 'support/fakes.dart';

void main() {
  late FakeAuthRepository auth;
  late InMemoryStorageRepository storage;
  late ProfileCubit cubit;

  setUp(() {
    auth = FakeAuthRepository(
      user: const AppUser(uid: 'u1', email: 'a@b.c', displayName: 'Ім Я'),
    );
    storage = InMemoryStorageRepository();
    cubit = ProfileCubit(
      repository: auth,
      profiles: InMemoryUserProfileRepository(),
      storage: storage,
      userId: 'u1',
      analytics: FakeAnalytics(),
    );
  });

  tearDown(() => cubit.close());

  test('власне фото завантажується у сховище, а посилання потрапляє в профіль',
      () async {
    await cubit.uploadPhoto(File('avatar.jpg'));

    expect(storage.uploaded, ['users/u1/avatar.jpg']);
    expect(auth.lastPhotoUrl, 'https://storage.test/users/u1/avatar.jpg');
    expect(cubit.state.submission, SubmissionStatus.success);
  });

  test('помилка сховища не змінює профіль і показує помилку', () async {
    storage.uploadFailure = const SocketException('offline');

    await cubit.uploadPhoto(File('avatar.jpg'));

    expect(auth.lastPhotoUrl, isNull);
    expect(cubit.state.submission, SubmissionStatus.failure);
    expect(cubit.state.failure?.message, 'Не вдалося завантажити фото');
  });
}
