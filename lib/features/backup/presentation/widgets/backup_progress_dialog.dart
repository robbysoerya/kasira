import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../bloc/backup_bloc.dart';

/// Non-dismissible modal progress dialog displayed while a backup or restore
/// operation is actively running so users have unambiguous feedback on large
/// files and cannot accidentally interrupt mid-process.
class BackupProgressDialog extends StatelessWidget {
  const BackupProgressDialog({super.key});

  String _operationTitle(BuildContext context, BackupOperation operation) {
    return switch (operation) {
      BackupOperation.cloudUpload =>
        context.l10n.settingsBackupProgressCloudUpload,
      BackupOperation.cloudRestore =>
        context.l10n.settingsBackupProgressCloudRestore,
      BackupOperation.localExport =>
        context.l10n.settingsBackupProgressLocalExport,
      BackupOperation.localImport =>
        context.l10n.settingsBackupProgressLocalImport,
      BackupOperation.none => context.l10n.commonLoading,
    };
  }

  @override
  Widget build(BuildContext context) {
    final BackupOperation operation =
        context.select((BackupBloc b) => b.state.activeOperation);

    return PopScope(
      canPop: false,
      child: Dialog(
        backgroundColor: AppColors.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 8,
        insetPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.lg,
          vertical: AppSpacing.lg,
        ),
        shape: RoundedRectangleBorder(borderRadius: AppRadius.xlAll),
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: context.screen.dialogMaxWidth.clamp(280.0, 380.0),
          ),
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.lg,
              AppSpacing.xl,
              AppSpacing.lg,
              AppSpacing.lg,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Container(
                  width: 56,
                  height: 56,
                  decoration: const BoxDecoration(
                    color: AppColors.primarySoft,
                    shape: BoxShape.circle,
                  ),
                  alignment: Alignment.center,
                  child: const SizedBox(
                    width: 26,
                    height: 26,
                    child: CircularProgressIndicator(
                      strokeWidth: 3,
                      color: AppColors.primary,
                    ),
                  ),
                ),
                const SizedBox(height: AppSpacing.md),
                Text(
                  _operationTitle(context, operation),
                  textAlign: TextAlign.center,
                  style: AppTypography.title,
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  context.l10n.settingsBackupProgressHint,
                  textAlign: TextAlign.center,
                  style: AppTypography.bodyMuted,
                ),
                const SizedBox(height: AppSpacing.md),
                ClipRRect(
                  borderRadius: AppRadius.pillAll,
                  child: const LinearProgressIndicator(
                    minHeight: 4,
                    color: AppColors.primary,
                    backgroundColor: AppColors.surfaceSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
