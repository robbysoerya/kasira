import 'dart:typed_data';

import '../../../../core/error/result.dart';
import '../entities/cloud_backup_item.dart';

abstract interface class BackupRepository {
  Future<Result<String>> exportLocalBackupFile(String storeName);
  Future<Result<void>> restoreFromLocalBytes({
    required Uint8List bytes,
    required String fileName,
  });
  Future<Result<CloudBackupItem>> uploadCloudBackup(String storeName);
  Future<Result<List<CloudBackupItem>>> listCloudBackups();
  Future<Result<void>> restoreFromCloudBackup(String fileId);
}
