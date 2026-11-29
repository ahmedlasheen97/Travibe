import 'package:flutter/material.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/theme/action_button_style.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/core/widgets/back_button_widget.dart';
import 'package:travibe/features/profile/widgets/discard_changes_dialog_widget.dart';

/// Settings sub-screen frame: 44×44 back button + centered title, scrolling
/// [children], and [button] pinned under them. The body resizes for the
/// keyboard, so the button always stays above it.
class SettingsFormScaffold extends StatelessWidget {
  const SettingsFormScaffold({
    super.key,
    required this.title,
    required this.children,
    required this.button,
    this.busy = false,
    this.dirty = false,
  });

  final String title;
  final List<Widget> children;
  final Widget button;

  /// Blocks back navigation while a request is in flight.
  final bool busy;

  /// Unsaved input: leaving asks "Discard Changes?" first (iOS swipe is off).
  final bool dirty;

  @override
  Widget build(BuildContext context) => PopScope(
    canPop: !busy && !dirty,
    onPopInvokedWithResult: (didPop, _) async {
      if (didPop || busy) return;
      if (await showDiscardChangesDialogWidget(context) && context.mounted) {
        Navigator.of(context).pop();
      }
    },
    child: Scaffold(
      backgroundColor: DarkColors.backgroundColor,
      resizeToAvoidBottomInset: true,
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSizes.pw20,
                AppSizes.h8,
                AppSizes.pw20,
                0,
              ),
              child: SizedBox(
                height: 44,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 52),
                      child: Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: AppSizes.adaptiveFont(20),
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: BackButtonWidget(enabled: !busy),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: ListView(
                keyboardDismissBehavior:
                    ScrollViewKeyboardDismissBehavior.onDrag,
                padding: EdgeInsets.fromLTRB(
                  AppSizes.formSidePadding,
                  AppSizes.adaptiveHeight(24),
                  AppSizes.formSidePadding,
                  AppSizes.adaptiveHeight(24),
                ),
                children: children,
              ),
            ),
            Padding(
              padding: EdgeInsets.fromLTRB(
                AppSizes.pw20,
                AppSizes.ph12,
                AppSizes.pw20,
                AppSizes.ph20,
              ),
              child: button,
            ),
          ],
        ),
      ),
    ),
  );
}

/// Full-width pill action (orange by default) with a white loader.
class SettingsActionButton extends StatelessWidget {
  const SettingsActionButton({
    super.key,
    required this.label,
    required this.onPressed,
    this.loading = false,
    this.loadingLabel,
    this.color = DarkColors.primaryColor,
  });

  final String label;

  /// Null disables the button.
  final VoidCallback? onPressed;
  final bool loading;
  final String? loadingLabel;
  final Color color;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    height: AppSizes.adaptiveHeight(56).clamp(48.0, 64.0),
    child: ElevatedButton(
      onPressed: loading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: color,
        foregroundColor: Colors.white,
        // Disabled keeps the brand color, dimmed (as the Figma states).
        disabledBackgroundColor: color.withValues(alpha: loading ? 1 : .45),
        disabledForegroundColor: Colors.white.withValues(alpha: .7),
        elevation: 0,
        shape: ActionButtonStyle.shape,
      ),
      child: loading
          ? Semantics(
              label: loadingLabel ?? label,
              child: const SizedBox.square(
                dimension: 22,
                child: CircularProgressIndicator(
                  strokeWidth: 2.5,
                  color: Colors.white,
                ),
              ),
            )
          : Text(label, style: ActionButtonStyle.label),
    ),
  );
}

/// Alert-circle icon + text row (info grey, or danger red for warnings).
class SettingsNotice extends StatelessWidget {
  const SettingsNotice(this.text, {super.key, this.danger = false});

  final String text;
  final bool danger;

  @override
  Widget build(BuildContext context) {
    final color = danger
        ? DarkColors.dangerColor
        : Colors.white.withValues(alpha: .7);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          Icons.error_outline_rounded,
          color: color,
          size: AppSizes.adaptiveRadius(22),
        ),
        SizedBox(width: AppSizes.adaptiveWidth(8)),
        Expanded(
          child: Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: AppSizes.adaptiveFont(danger ? 16 : 15),
              height: 1.4,
            ),
          ),
        ),
      ],
    );
  }
}
