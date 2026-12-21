import 'package:equatable/equatable.dart';

class CloudBackupItem extends Equatable {
  const CloudBackupItem({
    required this.id,
    required this.fileName,
    required this.createdAt,
    this.sizeBytes,
  });

  final String id;
  final String fileName;
  final DateTime createdAt;
  final int? sizeBytes;

  @override
  List<Object?> get props => <Object?>[id, fileName, createdAt, sizeBytes];
}
