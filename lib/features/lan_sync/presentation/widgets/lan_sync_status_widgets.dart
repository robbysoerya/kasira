import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../domain/entities/lan_sync_models.dart';
import '../bloc/lan_sync_bloc.dart';
import 'lan_sync_settings_sheet.dart';

/// Safe optional reader for [LanSyncBloc] so screens and isolated widget tests
/// without a [LanSyncBloc] ancestor gracefully default to standalone mode.
abstract final class LanSyncReader {
  static LanSyncBloc? maybeOf(BuildContext context) {
    try {
      return BlocProvider.of<LanSyncBloc>(context, listen: false);
    } on Object {
      return null;
    }
  }

  static bool watchIsClientReadOnly(BuildContext context) {
    final LanSyncBloc? bloc = maybeOf(context);
    if (bloc == null) return false;
    return context.select((LanSyncBloc b) => b.state.isClientReadOnly);
  }

  static bool readIsClientReadOnly(BuildContext context) {
    return maybeOf(context)?.state.isClientReadOnly ?? false;
  }

  static bool watchCanPrintViaHost(BuildContext context) {
    final LanSyncBloc? bloc = maybeOf(context);
    if (bloc == null) return false;
    return context.select((LanSyncBloc b) => b.state.snapshot.canPrintViaHost);
  }

  static bool readCanPrintViaHost(BuildContext context) {
    return maybeOf(context)?.state.snapshot.canPrintViaHost ?? false;
  }
}

/// Compact header status pill rendered in `CashierPage` **only** when LAN Sync
/// is active (`Host` or `Client`). Hidden in `Standalone` mode.
class LanSyncStatusBanner extends StatelessWidget {
  const LanSyncStatusBanner({super.key});

  @override
  Widget build(BuildContext context) {
    if (LanSyncReader.maybeOf(context) == null) {
      return const SizedBox.shrink();
    }

    return BlocBuilder<LanSyncBloc, LanSyncState>(
      builder: (BuildContext context, LanSyncState state) {
        if (state.role == LanSyncRole.standalone) {
          return const SizedBox.shrink();
        }

        final int pending = state.snapshot.pendingOutboxCount;
        final (String label, Color bg, Color fg, IconData icon) =
            switch (state.role) {
          LanSyncRole.host => (
              context.l10n.lanSyncStatusHosting(
                state.snapshot.connectedPeerCount,
              ),
              AppColors.successSoft,
              AppColors.success,
              Icons.wifi_tethering_rounded,
            ),
          LanSyncRole.client when state.status == LanSyncConnectionStatus.connected =>
            (
              '${context.l10n.lanSyncRoleClient} · ${context.l10n.lanSyncStatusConnected}',
              AppColors.successSoft,
              AppColors.success,
              Icons.wifi_rounded,
            ),
          LanSyncRole.client when state.status == LanSyncConnectionStatus.syncing =>
            (
              context.l10n.lanSyncStatusSyncing,
              AppColors.primarySoft,
              AppColors.primary,
              Icons.sync_rounded,
            ),
          _ => (
              pending > 0
                  ? context.l10n.lanSyncStatusOfflinePending(pending)
                  : context.l10n.lanSyncStatusOffline,
              AppColors.warningSoft,
              AppColors.warning,
              Icons.wifi_off_rounded,
            ),
        };

        return Material(
          color: bg,
          child: InkWell(
            onTap: () => LanSyncSettingsSheet.show(context),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md,
                vertical: 6,
              ),
              child: Row(
                children: <Widget>[
                  Icon(icon, size: 15, color: fg),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Text(
                      label,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppTypography.label.copyWith(
                        color: fg,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded, size: 16, color: fg),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Subtle Swiss info banner shown on Catalog / Categories screens when the
/// device is paired as a `Kasir Pembantu` (`Mode Kasir Saja`).
class LanSyncReadOnlyBanner extends StatelessWidget {
  const LanSyncReadOnlyBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.primarySoft,
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: AppSpacing.xs,
      ),
      child: Row(
        children: <Widget>[
          const Icon(
            Icons.lock_outline_rounded,
            size: 15,
            color: AppColors.primary,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              context.l10n.lanSyncReadOnlyBanner,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: AppTypography.label.copyWith(
                color: AppColors.primaryHover,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
