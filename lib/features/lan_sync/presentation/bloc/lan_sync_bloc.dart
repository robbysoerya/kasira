import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/lan_sync_models.dart';
import '../../domain/repositories/lan_sync_repository.dart';

part 'lan_sync_event.dart';
part 'lan_sync_state.dart';

class LanSyncBloc extends Bloc<LanSyncEvent, LanSyncState> {
  LanSyncBloc({required this._repository})
      : super(LanSyncState(snapshot: _repository.currentSnapshot)) {
    on<LanSyncStarted>(_onStarted);
    on<LanSyncStartHostRequested>(_onStartHost);
    on<LanSyncRefreshQrRequested>(_onRefreshQr);
    on<LanSyncPairWithQrRequested>(_onPairWithQr);
    on<LanSyncManualSyncRequested>(_onManualSync);
    on<LanSyncRevokePeerRequested>(_onRevokePeer);
    on<LanSyncStandaloneRequested>(_onStandalone);
    on<LanSyncOpenBatterySettingsRequested>(_onOpenBatterySettings);
    on<LanSyncHostPrinterStatusUpdated>(_onHostPrinterUpdated);
    on<_LanSyncSnapshotReceived>(_onSnapshotReceived);
  }

  final LanSyncRepository _repository;
  StreamSubscription<LanSyncRuntimeSnapshot>? _sub;

  Future<void> _onStarted(
    LanSyncStarted event,
    Emitter<LanSyncState> emit,
  ) async {
    unawaited(_sub?.cancel());
    _sub = _repository.watchSnapshot().listen((LanSyncRuntimeSnapshot snap) {
      if (!isClosed) {
        add(_LanSyncSnapshotReceived(snap));
      }
    });
    await _repository.initialize();
  }

  void _onSnapshotReceived(
    _LanSyncSnapshotReceived event,
    Emitter<LanSyncState> emit,
  ) {
    emit(state.copyWith(snapshot: event.snapshot));
  }

  Future<void> _onStartHost(
    LanSyncStartHostRequested event,
    Emitter<LanSyncState> emit,
  ) async {
    if (state.isBusy) return;
    emit(state.copyWith(isBusy: true, clearFailure: true));
    final Result<PairingPayload> res =
        await _repository.startHost(hostName: event.hostName);
    res.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          isBusy: false,
          feedbackType: LanSyncFeedbackType.hostStarted,
          clearFailure: true,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          isBusy: false,
          feedbackType: LanSyncFeedbackType.error,
          failure: failure,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onRefreshQr(
    LanSyncRefreshQrRequested event,
    Emitter<LanSyncState> emit,
  ) async {
    final Result<PairingPayload> res = await _repository.refreshPairingQr();
    res.fold(
      onSuccess: (_) {},
      onFailure: (Failure failure) => emit(
        state.copyWith(
          feedbackType: LanSyncFeedbackType.error,
          failure: failure,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onPairWithQr(
    LanSyncPairWithQrRequested event,
    Emitter<LanSyncState> emit,
  ) async {
    if (state.isBusy) return;
    emit(state.copyWith(isBusy: true, clearFailure: true));
    final Result<void> res = await _repository.pairWithQr(
      event.rawQr,
      deviceName: event.deviceName,
    );
    res.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          isBusy: false,
          feedbackType: LanSyncFeedbackType.pairedSuccess,
          clearFailure: true,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          isBusy: false,
          feedbackType: LanSyncFeedbackType.error,
          failure: failure,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onManualSync(
    LanSyncManualSyncRequested event,
    Emitter<LanSyncState> emit,
  ) async {
    final Result<void> res = await _repository.syncNow();
    res.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          feedbackType: LanSyncFeedbackType.synced,
          clearFailure: true,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          feedbackType: LanSyncFeedbackType.error,
          failure: failure,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onRevokePeer(
    LanSyncRevokePeerRequested event,
    Emitter<LanSyncState> emit,
  ) async {
    final Result<void> res = await _repository.revokePeer(event.deviceId);
    res.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          feedbackType: LanSyncFeedbackType.peerRevoked,
          clearFailure: true,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          feedbackType: LanSyncFeedbackType.error,
          failure: failure,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onStandalone(
    LanSyncStandaloneRequested event,
    Emitter<LanSyncState> emit,
  ) async {
    if (state.isBusy) return;
    emit(state.copyWith(isBusy: true, clearFailure: true));
    await _repository.switchToStandalone();
    emit(
      state.copyWith(
        isBusy: false,
        feedbackType: LanSyncFeedbackType.switchedStandalone,
        clearFailure: true,
        feedbackNonce: state.feedbackNonce + 1,
      ),
    );
  }

  Future<void> _onOpenBatterySettings(
    LanSyncOpenBatterySettingsRequested event,
    Emitter<LanSyncState> emit,
  ) async {
    await _repository.openBatteryOptimizationSettings();
  }

  void _onHostPrinterUpdated(
    LanSyncHostPrinterStatusUpdated event,
    Emitter<LanSyncState> emit,
  ) {
    _repository.updateHostPrinterStatus(event.status);
  }

  @override
  Future<void> close() async {
    await _sub?.cancel();
    return super.close();
  }
}
