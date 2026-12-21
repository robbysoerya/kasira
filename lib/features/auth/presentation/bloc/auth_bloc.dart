import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/auth_account.dart';
import '../../domain/repositories/auth_repository.dart';

part 'auth_event.dart';
part 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({required this._repository})
      : super(const AuthState()) {
    on<AuthSessionChecked>(_onSessionChecked);
    on<AuthCloudSignInRequested>(_onCloudSignInRequested);
    on<AuthOfflineContinueRequested>(_onOfflineContinueRequested);
    on<AuthSignOutRequested>(_onSignOutRequested);
  }

  final AuthRepository _repository;

  Future<void> _onSessionChecked(
    AuthSessionChecked event,
    Emitter<AuthState> emit,
  ) async {
    final AuthAccount? cached = await _repository.getCachedAccount();
    if (cached != null) {
      emit(
        AuthState(
          status: AuthStatus.authenticated,
          account: cached,
        ),
      );
    } else {
      emit(const AuthState(status: AuthStatus.unauthenticated));
    }
  }

  Future<void> _onCloudSignInRequested(
    AuthCloudSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading, clearFailure: true));
    final Result<AuthAccount> result =
        await _repository.signInWithCloudProvider();
    result.fold(
      onSuccess: (AuthAccount account) {
        emit(
          AuthState(
            status: AuthStatus.authenticated,
            account: account,
          ),
        );
      },
      onFailure: (Failure failure) {
        emit(
          AuthState(
            status: AuthStatus.unauthenticated,
            failure: failure,
          ),
        );
      },
    );
  }

  Future<void> _onOfflineContinueRequested(
    AuthOfflineContinueRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading, clearFailure: true));
    final Result<AuthAccount> result = await _repository.continueOfflineLocal();
    result.fold(
      onSuccess: (AuthAccount account) {
        emit(
          AuthState(
            status: AuthStatus.authenticated,
            account: account,
          ),
        );
      },
      onFailure: (Failure failure) {
        emit(
          AuthState(
            status: AuthStatus.unauthenticated,
            failure: failure,
          ),
        );
      },
    );
  }

  Future<void> _onSignOutRequested(
    AuthSignOutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(state.copyWith(status: AuthStatus.loading, clearFailure: true));
    await _repository.signOut();
    emit(const AuthState(status: AuthStatus.unauthenticated));
  }
}
