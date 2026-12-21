part of 'settings_bloc.dart';

enum SettingsFeedbackType {
  none,
  storeSaved,
  footerSaved,
  barcodeSaved,
  qrisSaved,
  qrisCleared,
  allDataCleared,
  error,
}

class SettingsState extends Equatable {
  const SettingsState({
    this.data = const AppSettingsData(),
    this.hasQrisImage = false,
    this.needsBackup = false,
    this.isLoaded = false,
    this.isBusy = false,
    this.feedbackType = SettingsFeedbackType.none,
    this.failure,
    this.feedbackNonce = 0,
  });

  final AppSettingsData data;
  final bool hasQrisImage;
  final bool needsBackup;
  final bool isLoaded;
  final bool isBusy;
  final SettingsFeedbackType feedbackType;
  final Failure? failure;
  final int feedbackNonce;

  SettingsState copyWith({
    AppSettingsData? data,
    bool? hasQrisImage,
    bool? needsBackup,
    bool? isLoaded,
    bool? isBusy,
    SettingsFeedbackType? feedbackType,
    Failure? failure,
    bool clearFailure = false,
    int? feedbackNonce,
  }) {
    return SettingsState(
      data: data ?? this.data,
      hasQrisImage: hasQrisImage ?? this.hasQrisImage,
      needsBackup: needsBackup ?? this.needsBackup,
      isLoaded: isLoaded ?? this.isLoaded,
      isBusy: isBusy ?? this.isBusy,
      feedbackType: feedbackType ?? this.feedbackType,
      failure: clearFailure ? null : (failure ?? this.failure),
      feedbackNonce: feedbackNonce ?? this.feedbackNonce,
    );
  }

  @override
  List<Object?> get props => <Object?>[
        data,
        hasQrisImage,
        needsBackup,
        isLoaded,
        isBusy,
        feedbackType,
        failure,
        feedbackNonce,
      ];
}
