part of 'backup_bloc.dart';

sealed class BackupEvent extends Equatable {
  const BackupEvent();

  @override
  List<Object?> get props => <Object?>[];
}

final class BackupCloudUploadRequested extends BackupEvent {
  const BackupCloudUploadRequested(this.storeName);

  final String storeName;

  @override
  List<Object?> get props => <Object?>[storeName];
}

final class BackupCloudListRequested extends BackupEvent {
  const BackupCloudListRequested();
}

final class BackupCloudRestoreRequested extends BackupEvent {
  const BackupCloudRestoreRequested(this.fileId);

  final String fileId;

  @override
  List<Object?> get props => <Object?>[fileId];
}

final class BackupLocalExportRequested extends BackupEvent {
  const BackupLocalExportRequested(this.storeName);

  final String storeName;

  @override
  List<Object?> get props => <Object?>[storeName];
}

final class BackupLocalImportRequested extends BackupEvent {
  const BackupLocalImportRequested({
    required this.fileName,
    this.bytes,
    this.filePath,
  });

  final Uint8List? bytes;
  final String? filePath;
  final String fileName;

  @override
  List<Object?> get props => <Object?>[fileName, filePath, bytes?.length];
}
