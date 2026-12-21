import 'dart:async';
import 'dart:io';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../domain/entities/app_settings.dart';
import '../../domain/repositories/settings_repository.dart';

part 'settings_event.dart';
part 'settings_state.dart';

class SettingsBloc extends Bloc<SettingsEvent, SettingsState> {
  SettingsBloc({required this._repository})
      : super(const SettingsState()) {
    on<SettingsStarted>(_onStarted);
    on<SettingsStoreInfoSaved>(_onStoreInfoSaved);
    on<SettingsReceiptFooterSaved>(_onFooterSaved);
    on<SettingsBarcodeActionSaved>(_onBarcodeSaved);
    on<SettingsAutoPrintToggled>(_onAutoPrintToggled);
    on<SettingsQrisImageUpdated>(_onQrisUpdated);
    on<SettingsQrisImageCleared>(_onQrisCleared);
    on<SettingsClearAllDataRequested>(_onClearAllData);
    on<_SettingsUpdated>(_onSettingsUpdated);
    on<_NeedsBackupUpdated>(_onNeedsBackupUpdated);
  }

  final SettingsRepository _repository;
  StreamSubscription<AppSettingsData>? _settingsSub;
  StreamSubscription<bool>? _backupReminderSub;

  void _onStarted(SettingsStarted event, Emitter<SettingsState> emit) {
    unawaited(_settingsSub?.cancel());
    unawaited(_backupReminderSub?.cancel());
    _settingsSub = _repository.watchSettings().listen(
          (AppSettingsData data) => add(_SettingsUpdated(data)),
        );
    _backupReminderSub = _repository.watchNeedsBackupReminder().listen(
          (bool needs) => add(_NeedsBackupUpdated(needs)),
        );
  }

  Future<void> _onSettingsUpdated(
    _SettingsUpdated event,
    Emitter<SettingsState> emit,
  ) async {
    final String? qrisPath = event.data.qrisImagePath;
    bool qrisExists = false;
    if (qrisPath != null && qrisPath.isNotEmpty) {
      try {
        qrisExists = await File(qrisPath).exists();
      } on Object {
        qrisExists = false;
      }
    }
    emit(
      state.copyWith(
        data: event.data,
        hasQrisImage: qrisExists,
        isLoaded: true,
      ),
    );
  }

  void _onNeedsBackupUpdated(
    _NeedsBackupUpdated event,
    Emitter<SettingsState> emit,
  ) {
    emit(state.copyWith(needsBackup: event.needsBackup));
  }

  Future<void> _onStoreInfoSaved(
    SettingsStoreInfoSaved event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await _repository.saveStoreInfo(
        name: event.name,
        address: event.address,
        phone: event.phone,
      );
      emit(
        state.copyWith(
          feedbackType: SettingsFeedbackType.storeSaved,
          clearFailure: true,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(
          feedbackType: SettingsFeedbackType.error,
          failure: DatabaseFailure(error.toString()),
          feedbackNonce: state.feedbackNonce + 1,
        ),
      );
    }
  }

  Future<void> _onFooterSaved(
    SettingsReceiptFooterSaved event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await _repository.saveReceiptFooter(event.footer);
      emit(
        state.copyWith(
          feedbackType: SettingsFeedbackType.footerSaved,
          clearFailure: true,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(
          feedbackType: SettingsFeedbackType.error,
          failure: DatabaseFailure(error.toString()),
          feedbackNonce: state.feedbackNonce + 1,
        ),
      );
    }
  }

  Future<void> _onBarcodeSaved(
    SettingsBarcodeActionSaved event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await _repository.saveUnknownBarcodeAction(event.action);
      emit(
        state.copyWith(
          feedbackType: SettingsFeedbackType.barcodeSaved,
          clearFailure: true,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(
          feedbackType: SettingsFeedbackType.error,
          failure: DatabaseFailure(error.toString()),
          feedbackNonce: state.feedbackNonce + 1,
        ),
      );
    }
  }

  Future<void> _onAutoPrintToggled(
    SettingsAutoPrintToggled event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await _repository.saveAutoPrintReceipt(event.enabled);
      emit(
        state.copyWith(
          data: state.data.copyWith(autoPrintReceipt: event.enabled),
          clearFailure: true,
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(
          feedbackType: SettingsFeedbackType.error,
          failure: DatabaseFailure(error.toString()),
          feedbackNonce: state.feedbackNonce + 1,
        ),
      );
    }
  }

  Future<void> _onQrisUpdated(
    SettingsQrisImageUpdated event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await _repository.saveQrisImageFromPath(event.sourcePath);
      emit(
        state.copyWith(
          hasQrisImage: true,
          feedbackType: SettingsFeedbackType.qrisSaved,
          clearFailure: true,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(
          feedbackType: SettingsFeedbackType.error,
          failure: DatabaseFailure(error.toString()),
          feedbackNonce: state.feedbackNonce + 1,
        ),
      );
    }
  }

  Future<void> _onQrisCleared(
    SettingsQrisImageCleared event,
    Emitter<SettingsState> emit,
  ) async {
    try {
      await _repository.clearQrisImage();
      emit(
        state.copyWith(
          hasQrisImage: false,
          feedbackType: SettingsFeedbackType.qrisCleared,
          clearFailure: true,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(
          feedbackType: SettingsFeedbackType.error,
          failure: DatabaseFailure(error.toString()),
          feedbackNonce: state.feedbackNonce + 1,
        ),
      );
    }
  }

  Future<void> _onClearAllData(
    SettingsClearAllDataRequested event,
    Emitter<SettingsState> emit,
  ) async {
    if (state.isBusy) return;
    emit(state.copyWith(isBusy: true, clearFailure: true));
    try {
      await _repository.clearAllData();
      emit(
        state.copyWith(
          isBusy: false,
          hasQrisImage: false,
          feedbackType: SettingsFeedbackType.allDataCleared,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      );
    } on Object catch (error) {
      emit(
        state.copyWith(
          isBusy: false,
          feedbackType: SettingsFeedbackType.error,
          failure: DatabaseFailure(error.toString()),
          feedbackNonce: state.feedbackNonce + 1,
        ),
      );
    }
  }

  @override
  Future<void> close() async {
    await _settingsSub?.cancel();
    await _backupReminderSub?.cancel();
    return super.close();
  }
}
