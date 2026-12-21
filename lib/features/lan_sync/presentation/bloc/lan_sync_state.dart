part of 'lan_sync_bloc.dart';

enum LanSyncFeedbackType {
  none,
  hostStarted,
  pairedSuccess,
  synced,
  peerRevoked,
  switchedStandalone,
  error,
}

class LanSyncState extends Equatable {
  const LanSyncState({
    this.snapshot = const LanSyncRuntimeSnapshot(),
    this.isBusy = false,
    this.feedbackType = LanSyncFeedbackType.none,
    this.failure,
    this.feedbackNonce = 0,
  });

  final LanSyncRuntimeSnapshot snapshot;
  final bool isBusy;
  final LanSyncFeedbackType feedbackType;
  final Failure? failure;
  final int feedbackNonce;

  LanSyncRole get role => snapshot.role;
  LanSyncConnectionStatus get status => snapshot.status;
  bool get isClientReadOnly => snapshot.isClientReadOnly;
  bool get canPrintViaHost => snapshot.canPrintViaHost;

  LanSyncState copyWith({
    LanSyncRuntimeSnapshot? snapshot,
    bool? isBusy,
    LanSyncFeedbackType? feedbackType,
    Failure? failure,
    bool clearFailure = false,
    int? feedbackNonce,
  }) {
    return LanSyncState(
      snapshot: snapshot ?? this.snapshot,
      isBusy: isBusy ?? this.isBusy,
      feedbackType: feedbackType ?? this.feedbackType,
      failure: clearFailure ? null : (failure ?? this.failure),
      feedbackNonce: feedbackNonce ?? this.feedbackNonce,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        snapshot,
        isBusy,
        feedbackType,
        failure,
        feedbackNonce,
      ];
}
