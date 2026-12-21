part of 'auth_bloc.dart';

sealed class AuthEvent extends Equatable {
  const AuthEvent();

  @override
  List<Object?> get props => <Object?>[];
}

final class AuthSessionChecked extends AuthEvent {
  const AuthSessionChecked();
}

final class AuthCloudSignInRequested extends AuthEvent {
  const AuthCloudSignInRequested();
}

final class AuthOfflineContinueRequested extends AuthEvent {
  const AuthOfflineContinueRequested();
}

final class AuthSignOutRequested extends AuthEvent {
  const AuthSignOutRequested();
}
