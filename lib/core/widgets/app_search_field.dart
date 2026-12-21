import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../constants/app_constants.dart';
import '../theme/app_colors.dart';
import '../theme/app_tokens.dart';

/// Frameless pill search input (Stripe / Apple Pay aesthetic) with built-in
/// typing debounce, instant clear button, and optional trailing action.
///
/// Uses [StatefulWidget] strictly to manage the debounce [Timer] lifecycle
/// (zero `setState` calls).
class AppSearchField extends StatefulWidget {
  const AppSearchField({
    required this.hintText,
    required this.onChanged,
    super.key,
    this.controller,
    this.focusNode,
    this.prefixIcon = Icons.search_rounded,
    this.onSubmitted,
    this.textInputAction = TextInputAction.search,
    this.autofocus = false,
    this.trailingAction,
    this.debounceDuration = AppConstants.searchDebounceDuration,
  });

  final TextEditingController? controller;
  final FocusNode? focusNode;
  final String hintText;
  final IconData prefixIcon;
  final ValueChanged<String> onChanged;
  final ValueChanged<String>? onSubmitted;
  final TextInputAction textInputAction;
  final bool autofocus;
  final Widget? trailingAction;
  final Duration debounceDuration;

  @override
  State<AppSearchField> createState() => _AppSearchFieldState();
}

class _AppSearchFieldState extends State<AppSearchField> {
  Timer? _debounceTimer;
  String? _lastDispatchedQuery;

  @override
  void dispose() {
    _debounceTimer?.cancel();
    super.dispose();
  }

  void _dispatchNow(String value) {
    _debounceTimer?.cancel();
    _debounceTimer = null;
    _lastDispatchedQuery = value;
    widget.onChanged(value);
  }

  void _handleChanged(String value) {
    _debounceTimer?.cancel();
    if (widget.debounceDuration <= Duration.zero || value.isEmpty) {
      _dispatchNow(value);
      return;
    }
    _debounceTimer = Timer(widget.debounceDuration, () {
      _debounceTimer = null;
      if (!mounted) return;
      _lastDispatchedQuery = value;
      widget.onChanged(value);
    });
  }

  void _handleSubmitted(String value) {
    if (_debounceTimer != null || _lastDispatchedQuery != value) {
      _dispatchNow(value);
    }
    widget.onSubmitted?.call(value);
  }

  @override
  Widget build(BuildContext context) {
    Widget buildField(bool hasText) {
      return TextField(
        controller: widget.controller,
        focusNode: widget.focusNode,
        autofocus: widget.autofocus,
        textInputAction: widget.textInputAction,
        onChanged: _handleChanged,
        onSubmitted: _handleSubmitted,
        style: AppTypography.bodyMedium,
        decoration: InputDecoration(
          isDense: true,
          filled: true,
          fillColor: AppColors.surfaceSecondary,
          hintText: widget.hintText,
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 14,
            vertical: 11,
          ),
          prefixIcon: Icon(
            widget.prefixIcon,
            size: 19,
            color: AppColors.textSecondary,
          ),
          prefixIconConstraints: const BoxConstraints(
            minWidth: 42,
            minHeight: 42,
          ),
          suffixIcon: (hasText || widget.trailingAction != null)
              ? Row(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    if (hasText && widget.controller != null)
                      IconButton(
                        visualDensity: VisualDensity.compact,
                        constraints: const BoxConstraints(
                          minWidth: 34,
                          minHeight: 34,
                        ),
                        padding: EdgeInsets.zero,
                        onPressed: () {
                          widget.controller!.clear();
                          _dispatchNow('');
                        },
                        icon: const Icon(
                          Icons.close_rounded,
                          size: 17,
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ?widget.trailingAction,
                  ],
                )
              : null,
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            borderSide: BorderSide.none,
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            borderSide: BorderSide.none,
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            borderSide: const BorderSide(color: AppColors.primary, width: 1.5),
          ),
        ),
      );
    }

    if (widget.controller == null) {
      return buildField(false);
    }

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: widget.controller!,
      builder: (_, TextEditingValue value, _) =>
          buildField(value.text.isNotEmpty),
    );
  }
}
