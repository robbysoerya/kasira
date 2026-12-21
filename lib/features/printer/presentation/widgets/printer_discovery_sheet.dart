import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_empty_state.dart';
import '../../../../core/widgets/app_grouped_list.dart';
import '../../../../core/widgets/app_sheet_header.dart';
import '../../../../core/widgets/app_status_badge.dart';
import '../../domain/entities/printer_device.dart';
import '../bloc/printer_bloc.dart';

class PrinterDiscoverySheet extends StatelessWidget {
  const PrinterDiscoverySheet({super.key});

  static Future<void> show(BuildContext context) {
    context.read<PrinterBloc>().add(const PrinterScanRequested());
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (_) => BlocProvider<PrinterBloc>.value(
        value: context.read<PrinterBloc>(),
        child: const PrinterDiscoverySheet(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.lg,
          0,
          AppSpacing.lg,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            AppSheetHeader(
              title: context.l10n.settingsPrinterSelectTitle,
              subtitle: context.l10n.settingsPrinterPairedHint,
              trailing: Material(
                color: AppColors.surfaceSecondary,
                shape: const CircleBorder(),
                clipBehavior: Clip.antiAlias,
                child: InkWell(
                  onTap: () => context
                      .read<PrinterBloc>()
                      .add(const PrinterScanRequested()),
                  child: const SizedBox(
                    width: 36,
                    height: 36,
                    child: Icon(
                      Icons.refresh_rounded,
                      size: 19,
                      color: AppColors.ink,
                    ),
                  ),
                ),
              ),
            ),
            const SizedBox(height: AppSpacing.md),
            ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.sizeOf(context).height * 0.5,
              ),
              child: BlocBuilder<PrinterBloc, PrinterState>(
                builder: (BuildContext context, PrinterState state) {
                  if (state.isScanning) {
                    return const Padding(
                      padding: EdgeInsets.all(AppSpacing.xl),
                      child: Center(child: CircularProgressIndicator()),
                    );
                  }
                  if (state.discoveredDevices.isEmpty) {
                    return AppEmptyState(
                      icon: Icons.bluetooth_disabled_rounded,
                      message: context.l10n.settingsPrinterNoDevices,
                    );
                  }

                  return SingleChildScrollView(
                    child: AppGroupedSection(
                      dividerIndent: 64,
                      children: <Widget>[
                        for (final PrinterDevice device
                            in state.discoveredDevices)
                          _PrinterDeviceRow(
                            device: device,
                            isCurrent: state.isConnected &&
                                state.savedDevice?.id == device.id,
                            isConnecting: state.isConnecting,
                            onConnect: () {
                              context
                                  .read<PrinterBloc>()
                                  .add(PrinterConnectRequested(device));
                              Navigator.of(context).pop();
                            },
                          ),
                      ],
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _PrinterDeviceRow extends StatelessWidget {
  const _PrinterDeviceRow({
    required this.device,
    required this.isCurrent,
    required this.isConnecting,
    required this.onConnect,
  });

  final PrinterDevice device;
  final bool isCurrent;
  final bool isConnecting;
  final VoidCallback onConnect;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: AppSpacing.md,
        vertical: 12,
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: isCurrent ? AppColors.successSoft : AppColors.primarySoft,
              shape: BoxShape.circle,
            ),
            child: Icon(
              Icons.print_outlined,
              size: 18,
              color: isCurrent ? AppColors.success : AppColors.primary,
            ),
          ),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  device.displayName,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.subtitle.copyWith(fontSize: 14),
                ),
                const SizedBox(height: 2),
                Text(
                  device.id,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: AppTypography.mono.copyWith(fontSize: 11.5),
                ),
              ],
            ),
          ),
          const SizedBox(width: AppSpacing.xs),
          if (isConnecting)
            const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2),
            )
          else if (isCurrent)
            AppStatusBadge(
              icon: Icons.check_rounded,
              label: context.l10n.commonDone,
              tone: AppBadgeTone.success,
              compact: true,
            )
          else
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: AppColors.ink,
                foregroundColor: Colors.white,
                minimumSize: const Size(0, 36),
                padding: const EdgeInsets.symmetric(horizontal: 12),
                shape: const StadiumBorder(),
              ),
              onPressed: onConnect,
              child: Text(
                context.l10n.settingsPrinterScan,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
        ],
      ),
    );
  }
}
