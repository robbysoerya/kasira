import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../core/config/app_flavor.dart';
import '../../../../core/error/failure_l10n.dart';
import '../../../../core/extensions/context_extensions.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_tokens.dart';
import '../../../../core/widgets/app_toast.dart';
import '../../../../core/widgets/kasira_brand_mark.dart';
import '../bloc/auth_bloc.dart';

class AuthPage extends StatelessWidget {
  const AuthPage({required this.flavorConfig, super.key});

  final AppFlavorConfig flavorConfig;

  @override
  Widget build(BuildContext context) {
    final bool isHuawei = flavorConfig.provider == CloudProvider.huawei;

    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (AuthState prev, AuthState curr) =>
          curr.failure != null && prev.failure != curr.failure,
      listener: (BuildContext context, AuthState state) {
        final failure = state.failure;
        if (failure != null) {
          AppToast.show(
            context,
            failure.toLocalizedMessage(context.l10n),
            type: ToastType.error,
          );
        }
      },
      child: Scaffold(
        backgroundColor: AppColors.surface,
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: EdgeInsets.symmetric(
                horizontal: context.screen.horizontalPadding + 8,
                vertical: context.h(AppSpacing.xxl).clamp(20.0, 36.0),
              ),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: context.screen.dialogMaxWidth.clamp(320.0, 440.0),
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Align(
                      alignment: Alignment.centerLeft,
                      child: KasiraBrandMark(
                        size: context.r(60).clamp(52.0, 68.0),
                        borderRadius: AppRadius.lg,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xl),
                    Text(
                      context.l10n.authTitle,
                      style: AppTypography.displayAmount.copyWith(
                        fontSize: 28,
                        height: 1.18,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    Text(
                      context.l10n.authSubtitle,
                      style: AppTypography.bodyMuted.copyWith(
                        fontSize: 14.5,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: AppSpacing.xxl),
                    BlocSelector<AuthBloc, AuthState, bool>(
                      selector: (AuthState s) => s.status == AuthStatus.loading,
                      builder: (BuildContext context, bool isLoading) {
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: <Widget>[
                            FilledButton.icon(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(double.infinity, 54),
                                backgroundColor: AppColors.ink,
                                foregroundColor: Colors.white,
                              ),
                              onPressed: isLoading
                                  ? null
                                  : () => context.read<AuthBloc>().add(
                                        const AuthCloudSignInRequested(),
                                      ),
                              icon: isLoading
                                  ? const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2,
                                        color: Colors.white,
                                      ),
                                    )
                                  : Icon(
                                      isHuawei
                                          ? Icons.verified_user_outlined
                                          : Icons.cloud_done_outlined,
                                      size: 20,
                                    ),
                              label: Text(
                                isHuawei
                                    ? context.l10n.authSignInHuawei
                                    : context.l10n.authSignInGoogle,
                              ),
                            ),
                            const SizedBox(height: AppSpacing.sm),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                minimumSize: const Size(double.infinity, 52),
                                backgroundColor: AppColors.background,
                                side: const BorderSide(
                                  color: AppColors.border,
                                ),
                              ),
                              onPressed: isLoading
                                  ? null
                                  : () => context.read<AuthBloc>().add(
                                        const AuthOfflineContinueRequested(),
                                      ),
                              icon: const Icon(
                                Icons.offline_bolt_outlined,
                                size: 20,
                                color: AppColors.textSecondary,
                              ),
                              label: Text(
                                context.l10n.authContinueOfflineDemo,
                              ),
                            ),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
