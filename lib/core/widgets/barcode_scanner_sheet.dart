import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mobile_scanner/mobile_scanner.dart';

import '../extensions/context_extensions.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

typedef BarcodeScannerInvoker = Future<String?> Function(BuildContext context);

/// Lifecycle, single-shot capture lock, and camera controls for
/// [BarcodeScannerSheet] (zero `setState` calls).
mixin BarcodeScannerSheetMixin on State<BarcodeScannerSheet> {
  @protected
  MobileScannerController? controller;

  bool _hasCompleted = false;

  @override
  void initState() {
    super.initState();
    if (widget.cameraBuilder == null) {
      controller = MobileScannerController(
        detectionSpeed: DetectionSpeed.noDuplicates,
        detectionTimeoutMs: 400,
      );
    }
  }

  @override
  void dispose() {
    final MobileScannerController? active = controller;
    controller = null;
    if (active != null) {
      unawaited(active.dispose());
    }
    super.dispose();
  }

  @protected
  void handleBarcodeCapture(BarcodeCapture capture) {
    if (_hasCompleted || !mounted) return;
    for (final Barcode barcode in capture.barcodes) {
      final String raw = (barcode.rawValue ?? '').trim();
      if (raw.isNotEmpty) {
        completeWithCode(raw);
        return;
      }
    }
  }

  @protected
  void completeWithCode(String code) {
    if (_hasCompleted || !mounted) return;
    final String clean = code.trim();
    if (clean.isEmpty) return;
    _hasCompleted = true;
    unawaited(HapticFeedback.mediumImpact());
    Navigator.of(context).pop(clean);
  }

  @protected
  Future<void> toggleTorch() async {
    final MobileScannerController? active = controller;
    if (active == null) return;
    unawaited(HapticFeedback.selectionClick());
    try {
      await active.toggleTorch();
    } on Object {
      // Ignore if device camera does not support torch or is not yet running.
    }
  }

  @protected
  Future<void> switchCamera() async {
    final MobileScannerController? active = controller;
    if (active == null) return;
    unawaited(HapticFeedback.selectionClick());
    try {
      await active.switchCamera();
    } on Object {
      // Ignore if device has only one camera or camera is not yet running.
    }
  }
}

/// Reusable phone camera barcode scanner modal sheet.
///
/// Uses `mobile_scanner` with bundled on-device ML Kit (works offline on both
/// Google GMS and Huawei HMS devices) and pops with the first non-empty
/// scanned barcode string.
class BarcodeScannerSheet extends StatefulWidget {
  const BarcodeScannerSheet({
    super.key,
    this.showManualFallback = false,
    this.cameraBuilder,
  });

  /// When `true`, displays a "Ketik Manual" escape button that pops with `''`
  /// so the caller can switch to manual barcode entry if desired.
  final bool showManualFallback;

  /// Optional test seam to replace the native [MobileScanner] preview widget.
  final WidgetBuilder? cameraBuilder;

  /// Sentinel returned when the user chooses manual entry from the scanner.
  static const String manualEntrySentinel = '__manual_entry__';

  static Future<String?> show(
    BuildContext context, {
    bool showManualFallback = false,
  }) {
    return showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: AppColors.ink,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(AppRadius.xl),
        ),
      ),
      builder: (_) => BarcodeScannerSheet(
        showManualFallback: showManualFallback,
      ),
    );
  }

  @override
  State<BarcodeScannerSheet> createState() => _BarcodeScannerSheetState();
}

class _BarcodeScannerSheetState extends State<BarcodeScannerSheet>
    with BarcodeScannerSheetMixin {
  @override
  Widget build(BuildContext context) {
    final double height = (MediaQuery.sizeOf(context).height * 0.84).clamp(
      340.0,
      740.0,
    );

    return ClipRRect(
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(AppRadius.xl),
      ),
      child: ColoredBox(
        color: AppColors.ink,
        child: SizedBox(
          height: height,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              if (widget.cameraBuilder != null)
                widget.cameraBuilder!(context)
              else
                MobileScanner(
                  controller: controller,
                  tapToFocus: true,
                  onDetect: handleBarcodeCapture,
                  placeholderBuilder: (_) => const Center(
                    child: CircularProgressIndicator(color: Colors.white),
                  ),
                  errorBuilder: (
                    BuildContext ctx,
                    MobileScannerException error,
                  ) {
                    return _ScannerErrorView(
                      error: error,
                      onClose: () => Navigator.of(ctx).pop(),
                    );
                  },
                ),

              // Crisp corner reticle viewfinder mask
              const IgnorePointer(
                child: CustomPaint(
                  painter: _ScannerReticlePainter(),
                ),
              ),

              // Top overlay controls (title, torch, camera switch, close)
              Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: SafeArea(
                  bottom: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.md,
                      AppSpacing.sm,
                      AppSpacing.md,
                      AppSpacing.xs,
                    ),
                    child: Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            context.l10n.scannerTitle,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.headline.copyWith(
                              color: Colors.white,
                              fontSize: 17,
                            ),
                          ),
                        ),
                        if (controller != null)
                          ValueListenableBuilder<MobileScannerState>(
                            valueListenable: controller!,
                            builder: (
                              BuildContext context,
                              MobileScannerState state,
                              _,
                            ) {
                              final bool showTorch =
                                  state.torchState != TorchState.unavailable;
                              final bool torchOn =
                                  state.torchState == TorchState.on;
                              final bool canSwitchCamera =
                                  state.availableCameras == null ||
                                      state.availableCameras! > 1;
                              return Row(
                                mainAxisSize: MainAxisSize.min,
                                children: <Widget>[
                                  if (showTorch) ...<Widget>[
                                    _OverlayIconButton(
                                      tooltip: context.l10n.scannerToggleTorch,
                                      icon: torchOn
                                          ? Icons.flash_on_rounded
                                          : Icons.flash_off_rounded,
                                      active: torchOn,
                                      onTap: toggleTorch,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                  ],
                                  if (canSwitchCamera) ...<Widget>[
                                    _OverlayIconButton(
                                      tooltip: context.l10n.scannerSwitchCamera,
                                      icon: Icons.cameraswitch_rounded,
                                      onTap: switchCamera,
                                    ),
                                    const SizedBox(width: AppSpacing.xs),
                                  ],
                                ],
                              );
                            },
                          ),
                        _OverlayIconButton(
                          tooltip: context.l10n.commonClose,
                          icon: Icons.close_rounded,
                          onTap: () => Navigator.of(context).pop(),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              // Bottom hint + optional manual-entry button
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: SafeArea(
                  top: false,
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg,
                      AppSpacing.sm,
                      AppSpacing.lg,
                      AppSpacing.lg,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: AppSpacing.md,
                            vertical: AppSpacing.xs,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.black.withValues(alpha: 0.62),
                            borderRadius: BorderRadius.circular(AppRadius.pill),
                          ),
                          child: Text(
                            context.l10n.scannerHint,
                            textAlign: TextAlign.center,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: AppTypography.bodyMedium.copyWith(
                              color: Colors.white,
                              fontSize: 13,
                            ),
                          ),
                        ),
                        if (widget.showManualFallback) ...<Widget>[
                          const SizedBox(height: AppSpacing.sm),
                          OutlinedButton.icon(
                            style: OutlinedButton.styleFrom(
                              foregroundColor: Colors.white,
                              backgroundColor:
                                  Colors.black.withValues(alpha: 0.45),
                              side: BorderSide(
                                color: Colors.white.withValues(alpha: 0.35),
                              ),
                              shape: const StadiumBorder(),
                            ),
                            onPressed: () => Navigator.of(context).pop(
                              BarcodeScannerSheet.manualEntrySentinel,
                            ),
                            icon: const Icon(
                              Icons.keyboard_alt_outlined,
                              size: 18,
                            ),
                            label: Text(
                              context.l10n.scannerTypeManually,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _OverlayIconButton extends StatelessWidget {
  const _OverlayIconButton({
    required this.tooltip,
    required this.icon,
    required this.onTap,
    this.active = false,
  });

  final String tooltip;
  final IconData icon;
  final VoidCallback onTap;
  final bool active;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Material(
        color: active
            ? AppColors.warning
            : Colors.black.withValues(alpha: 0.52),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              icon,
              size: 20,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}

class _ScannerErrorView extends StatelessWidget {
  const _ScannerErrorView({
    required this.error,
    required this.onClose,
  });

  final MobileScannerException error;
  final VoidCallback onClose;

  @override
  Widget build(BuildContext context) {
    final String message = switch (error.errorCode) {
      MobileScannerErrorCode.permissionDenied =>
        context.l10n.scannerPermissionDenied,
      MobileScannerErrorCode.unsupported => context.l10n.scannerUnavailable,
      _ => context.l10n.scannerErrorGeneric,
    };

    return ColoredBox(
      color: AppColors.ink,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppSpacing.xl),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.1),
                  shape: BoxShape.circle,
                ),
                child: const Icon(
                  Icons.no_photography_outlined,
                  color: Colors.white,
                  size: 28,
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              Text(
                message,
                textAlign: TextAlign.center,
                style: AppTypography.bodyMedium.copyWith(
                  color: Colors.white.withValues(alpha: 0.9),
                ),
              ),
              const SizedBox(height: AppSpacing.md),
              FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: AppColors.ink,
                ),
                onPressed: onClose,
                child: Text(context.l10n.commonClose),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ScannerReticlePainter extends CustomPainter {
  const _ScannerReticlePainter();

  @override
  void paint(Canvas canvas, Size size) {
    final double boxWidth = (size.width * 0.74).clamp(180.0, 320.0);
    final double boxHeight = (boxWidth * 0.62).clamp(120.0, 210.0);
    final Rect scanRect = Rect.fromCenter(
      center: Offset(size.width / 2, size.height * 0.46),
      width: boxWidth,
      height: boxHeight,
    );
    final RRect cutout = RRect.fromRectAndRadius(
      scanRect,
      const Radius.circular(AppRadius.lg),
    );

    final Path maskPath = Path()
      ..addRect(Offset.zero & size)
      ..addRRect(cutout)
      ..fillType = PathFillType.evenOdd;
    canvas.drawPath(
      maskPath,
      Paint()..color = Colors.black.withValues(alpha: 0.54),
    );

    // Subtle border + crisp Cobalt corner brackets
    canvas.drawRRect(
      cutout,
      Paint()
        ..color = Colors.white.withValues(alpha: 0.25)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.2,
    );

    const double cornerLen = 24;
    const double r = AppRadius.lg;
    final Paint bracketPaint = Paint()
      ..color = AppColors.primary
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.5
      ..strokeCap = StrokeCap.round;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(scanRect.left, scanRect.top + cornerLen)
        ..lineTo(scanRect.left, scanRect.top + r)
        ..quadraticBezierTo(
          scanRect.left,
          scanRect.top,
          scanRect.left + r,
          scanRect.top,
        )
        ..lineTo(scanRect.left + cornerLen, scanRect.top),
      bracketPaint,
    );
    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(scanRect.right - cornerLen, scanRect.top)
        ..lineTo(scanRect.right - r, scanRect.top)
        ..quadraticBezierTo(
          scanRect.right,
          scanRect.top,
          scanRect.right,
          scanRect.top + r,
        )
        ..lineTo(scanRect.right, scanRect.top + cornerLen),
      bracketPaint,
    );
    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(scanRect.left, scanRect.bottom - cornerLen)
        ..lineTo(scanRect.left, scanRect.bottom - r)
        ..quadraticBezierTo(
          scanRect.left,
          scanRect.bottom,
          scanRect.left + r,
          scanRect.bottom,
        )
        ..lineTo(scanRect.left + cornerLen, scanRect.bottom),
      bracketPaint,
    );
    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(scanRect.right - cornerLen, scanRect.bottom)
        ..lineTo(scanRect.right - r, scanRect.bottom)
        ..quadraticBezierTo(
          scanRect.right,
          scanRect.bottom,
          scanRect.right,
          scanRect.bottom - r,
        )
        ..lineTo(scanRect.right, scanRect.bottom - cornerLen),
      bracketPaint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
