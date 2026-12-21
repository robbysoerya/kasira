part of 'backup_bloc.dart';

enum BackupOperation {
  none,
  cloudUpload,
  cloudRestore,
  localExport,
  localImport,
}

enum BackupFeedbackType {
  none,
  cloudUploaded,
  localExported,
  restored,
  error,
}

class BackupState extends Equatable {
  const BackupState({
    this.isBusy = false,
    this.activeOperation = BackupOperation.none,
    this.isLoadingList = false,
    this.cloudBackups = const <CloudBackupItem>[],
    this.feedbackType = BackupFeedbackType.none,
    this.failure,
    this.feedbackNonce = 0,
  });

  final bool isBusy;
  final BackupOperation activeOperation;
  final bool isLoadingList;
  final List<CloudBackupItem> cloudBackups;
  final BackupFeedbackType feedbackType;
  final Failure? failure;
  final int feedbackNonce;

  BackupState copyWith({
    bool? isBusy,
    BackupOperation? activeOperation,
    bool? isLoadingList,
    List<CloudBackupItem>? cloudBackups,
    BackupFeedbackType? feedbackType,
    Failure? failure,
    bool clearFailure = false,
    int? feedbackNonce,
  }) {
    return BackupState(
      isBusy: isBusy ?? this.isBusy,
      activeOperation: activeOperation ?? this.activeOperation,
      isLoadingList: isLoadingList ?? this.isLoadingList,
      cloudBackups: cloudBackups ?? this.cloudBackups,
      feedbackType: feedbackType ?? this.feedbackType,
      failure: clearFailure ? null : (failure ?? this.failure),
      feedbackNonce: feedbackNonce ?? this.feedbackNonce,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        isBusy,
        activeOperation,
        isLoadingList,
        cloudBackups,
        feedbackType,
        failure,
        feedbackNonce,
      ];
}
