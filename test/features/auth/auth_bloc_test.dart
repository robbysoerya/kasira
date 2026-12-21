import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos_app_mobile/core/error/failures.dart';
import 'package:pos_app_mobile/core/error/result.dart';
import 'package:pos_app_mobile/features/auth/domain/entities/auth_account.dart';
import 'package:pos_app_mobile/features/auth/domain/repositories/auth_repository.dart';
import 'package:pos_app_mobile/features/auth/presentation/bloc/auth_bloc.dart';

class _MockAuthRepository extends Mock implements AuthRepository {}

void main() {
  late _MockAuthRepository repo;

  const AuthAccount cachedAccount = AuthAccount(
    provider: AuthProviderType.google,
    accountId: 'google-123',
    email: 'owner@store.id',
    displayName: 'Store Owner',
  );

  setUp(() {
    repo = _MockAuthRepository();
  });

  group('AuthBloc', () {
    blocTest<AuthBloc, AuthState>(
      'enters authenticated state directly when offline cached session exists',
      build: () {
        when(() => repo.getCachedAccount())
            .thenAnswer((_) async => cachedAccount);
        return AuthBloc(repository: repo);
      },
      act: (AuthBloc bloc) => bloc.add(const AuthSessionChecked()),
      expect: () => const <AuthState>[
        AuthState(
          status: AuthStatus.authenticated,
          account: cachedAccount,
        ),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'emits unauthenticated with OfflineFailure when cloud sign-in fails offline',
      build: () {
        when(() => repo.signInWithCloudProvider()).thenAnswer(
          (_) async => const ErrorResult<AuthAccount>(OfflineFailure()),
        );
        return AuthBloc(repository: repo);
      },
      act: (AuthBloc bloc) => bloc.add(const AuthCloudSignInRequested()),
      expect: () => const <AuthState>[
        AuthState(status: AuthStatus.loading),
        AuthState(
          status: AuthStatus.unauthenticated,
          failure: OfflineFailure(),
        ),
      ],
    );
  });
}
