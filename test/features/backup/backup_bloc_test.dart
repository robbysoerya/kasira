import 'dart:io';
import 'dart:typed_data';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:pos_app_mobile/core/error/failures.dart';
import 'package:pos_app_mobile/core/error/result.dart';
import 'package:pos_app_mobile/features/backup/domain/entities/cloud_backup_item.dart';
import 'package:pos_app_mobile/features/backup/domain/repositories/backup_repository.dart';
import 'package:pos_app_mobile/features/backup/presentation/bloc/backup_bloc.dart';

class _MockBackupRepository extends Mock implements BackupRepository {}

void main() {
  late _MockBackupRepository repository;

  setUpAll(() {
    registerFallbackValue(Uint8List(0));
  });

  setUp(() {
    repository = _MockBackupRepository();
  });

  group('BackupBloc loading & operation states', () {
    blocTest<BackupBloc, BackupState>(
      'emits cloudUpload busy state then cloudUploaded on success',
      build: () {
        when(() => repository.uploadCloudBackup('Toko A')).thenAnswer(
          (_) async => Success<CloudBackupItem>(
            CloudBackupItem(
              id: 'file-1',
              fileName: 'pos-backup.json.gz',
              createdAt: DateTime(2026, 12, 16),
            ),
          ),
        );
        return BackupBloc(repository: repository);
      },
      act: (BackupBloc bloc) =>
          bloc.add(const BackupCloudUploadRequested('Toko A')),
      expect: () => <BackupState>[
        const BackupState(
          isBusy: true,
          activeOperation: BackupOperation.cloudUpload,
        ),
        const BackupState(
          isBusy: false,
          activeOperation: BackupOperation.none,
          feedbackType: BackupFeedbackType.cloudUploaded,
          feedbackNonce: 1,
        ),
      ],
    );

    blocTest<BackupBloc, BackupState>(
      'emits cloudRestore busy state then restored on success',
      build: () {
        when(() => repository.restoreFromCloudBackup('file-1'))
            .thenAnswer((_) async => const Success<void>(null));
        return BackupBloc(repository: repository);
      },
      act: (BackupBloc bloc) =>
          bloc.add(const BackupCloudRestoreRequested('file-1')),
      expect: () => <BackupState>[
        const BackupState(
          isBusy: true,
          activeOperation: BackupOperation.cloudRestore,
        ),
        const BackupState(
          isBusy: false,
          activeOperation: BackupOperation.none,
          feedbackType: BackupFeedbackType.restored,
          feedbackNonce: 1,
        ),
      ],
    );

    blocTest<BackupBloc, BackupState>(
      'emits localExport busy state then localExported on success',
      build: () {
        when(() => repository.exportLocalBackupFile('Toko A'))
            .thenAnswer((_) async => const Success<String>('/tmp/b.json.gz'));
        return BackupBloc(repository: repository);
      },
      act: (BackupBloc bloc) =>
          bloc.add(const BackupLocalExportRequested('Toko A')),
      expect: () => <BackupState>[
        const BackupState(
          isBusy: true,
          activeOperation: BackupOperation.localExport,
        ),
        const BackupState(
          isBusy: false,
          activeOperation: BackupOperation.none,
          feedbackType: BackupFeedbackType.localExported,
          feedbackNonce: 1,
        ),
      ],
    );

    blocTest<BackupBloc, BackupState>(
      'reads local file from filePath after emitting localImport busy state',
      build: () {
        when(
          () => repository.restoreFromLocalBytes(
            bytes: any(named: 'bytes'),
            fileName: 'large.json.gz',
          ),
        ).thenAnswer((_) async => const Success<void>(null));
        return BackupBloc(repository: repository);
      },
      act: (BackupBloc bloc) async {
        final Directory tempDir = await Directory.systemTemp.createTemp('pos');
        final File file = File('${tempDir.path}/large.json.gz');
        await file.writeAsBytes(Uint8List.fromList(<int>[1, 2, 3, 4]));
        addTearDown(() => tempDir.delete(recursive: true));
        bloc.add(
          BackupLocalImportRequested(
            filePath: file.path,
            fileName: 'large.json.gz',
          ),
        );
      },
      wait: const Duration(milliseconds: 100),
      expect: () => <BackupState>[
        const BackupState(
          isBusy: true,
          activeOperation: BackupOperation.localImport,
        ),
        const BackupState(
          isBusy: false,
          activeOperation: BackupOperation.none,
          feedbackType: BackupFeedbackType.restored,
          feedbackNonce: 1,
        ),
      ],
    );

    blocTest<BackupBloc, BackupState>(
      'clears busy state and activeOperation on failure',
      build: () {
        when(() => repository.restoreFromCloudBackup('bad')).thenAnswer(
          (_) async => const ErrorResult<void>(BackupFailure('corrupt')),
        );
        return BackupBloc(repository: repository);
      },
      act: (BackupBloc bloc) =>
          bloc.add(const BackupCloudRestoreRequested('bad')),
      expect: () => <BackupState>[
        const BackupState(
          isBusy: true,
          activeOperation: BackupOperation.cloudRestore,
        ),
        const BackupState(
          isBusy: false,
          activeOperation: BackupOperation.none,
          failure: BackupFailure('corrupt'),
          feedbackType: BackupFeedbackType.error,
          feedbackNonce: 1,
        ),
      ],
    );
  });
}
