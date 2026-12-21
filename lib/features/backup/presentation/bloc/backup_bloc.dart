import 'dart:io';
import 'dart:typed_data';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/error/failures.dart';
import '../../../../core/error/result.dart';
import '../../domain/entities/cloud_backup_item.dart';
import '../../domain/repositories/backup_repository.dart';

part 'backup_event.dart';
part 'backup_state.dart';

class BackupBloc extends Bloc<BackupEvent, BackupState> {
  BackupBloc({required this._repository}) : super(const BackupState()) {
    on<BackupCloudUploadRequested>(_onCloudUpload);
    on<BackupCloudListRequested>(_onCloudList);
    on<BackupCloudRestoreRequested>(_onCloudRestore);
    on<BackupLocalExportRequested>(_onLocalExport);
    on<BackupLocalImportRequested>(_onLocalImport);
  }

  final BackupRepository _repository;

  Future<void> _onCloudUpload(
    BackupCloudUploadRequested event,
    Emitter<BackupState> emit,
  ) async {
    if (state.isBusy) return;
    emit(
      state.copyWith(
        isBusy: true,
        activeOperation: BackupOperation.cloudUpload,
        clearFailure: true,
      ),
    );
    final Result<CloudBackupItem> result =
        await _repository.uploadCloudBackup(event.storeName);
    result.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          isBusy: false,
          activeOperation: BackupOperation.none,
          feedbackType: BackupFeedbackType.cloudUploaded,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          isBusy: false,
          activeOperation: BackupOperation.none,
          failure: failure,
          feedbackType: BackupFeedbackType.error,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onCloudList(
    BackupCloudListRequested event,
    Emitter<BackupState> emit,
  ) async {
    emit(state.copyWith(isLoadingList: true, clearFailure: true));
    final Result<List<CloudBackupItem>> result =
        await _repository.listCloudBackups();
    result.fold(
      onSuccess: (List<CloudBackupItem> items) => emit(
        state.copyWith(
          isLoadingList: false,
          cloudBackups: items,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          isLoadingList: false,
          failure: failure,
          feedbackType: BackupFeedbackType.error,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onCloudRestore(
    BackupCloudRestoreRequested event,
    Emitter<BackupState> emit,
  ) async {
    if (state.isBusy) return;
    emit(
      state.copyWith(
        isBusy: true,
        activeOperation: BackupOperation.cloudRestore,
        clearFailure: true,
      ),
    );
    final Result<void> result =
        await _repository.restoreFromCloudBackup(event.fileId);
    result.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          isBusy: false,
          activeOperation: BackupOperation.none,
          feedbackType: BackupFeedbackType.restored,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          isBusy: false,
          activeOperation: BackupOperation.none,
          failure: failure,
          feedbackType: BackupFeedbackType.error,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onLocalExport(
    BackupLocalExportRequested event,
    Emitter<BackupState> emit,
  ) async {
    if (state.isBusy) return;
    emit(
      state.copyWith(
        isBusy: true,
        activeOperation: BackupOperation.localExport,
        clearFailure: true,
      ),
    );
    final Result<String> result =
        await _repository.exportLocalBackupFile(event.storeName);
    result.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          isBusy: false,
          activeOperation: BackupOperation.none,
          feedbackType: BackupFeedbackType.localExported,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          isBusy: false,
          activeOperation: BackupOperation.none,
          failure: failure,
          feedbackType: BackupFeedbackType.error,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }

  Future<void> _onLocalImport(
    BackupLocalImportRequested event,
    Emitter<BackupState> emit,
  ) async {
    if (state.isBusy) return;
    emit(
      state.copyWith(
        isBusy: true,
        activeOperation: BackupOperation.localImport,
        clearFailure: true,
      ),
    );

    Uint8List? resolvedBytes = event.bytes;
    if (resolvedBytes == null && event.filePath != null) {
      try {
        resolvedBytes = await File(event.filePath!).readAsBytes();
      } on Object catch (error) {
        emit(
          state.copyWith(
            isBusy: false,
            activeOperation: BackupOperation.none,
            failure: BackupFailure(error.toString()),
            feedbackType: BackupFeedbackType.error,
            feedbackNonce: state.feedbackNonce + 1,
          ),
        );
        return;
      }
    }

    if (resolvedBytes == null) {
      emit(
        state.copyWith(
          isBusy: false,
          activeOperation: BackupOperation.none,
          failure: const BackupFailure('Backup file could not be read.'),
          feedbackType: BackupFeedbackType.error,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      );
      return;
    }

    final Result<void> result = await _repository.restoreFromLocalBytes(
      bytes: resolvedBytes,
      fileName: event.fileName,
    );
    result.fold(
      onSuccess: (_) => emit(
        state.copyWith(
          isBusy: false,
          activeOperation: BackupOperation.none,
          feedbackType: BackupFeedbackType.restored,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
      onFailure: (Failure failure) => emit(
        state.copyWith(
          isBusy: false,
          activeOperation: BackupOperation.none,
          failure: failure,
          feedbackType: BackupFeedbackType.error,
          feedbackNonce: state.feedbackNonce + 1,
        ),
      ),
    );
  }
}
