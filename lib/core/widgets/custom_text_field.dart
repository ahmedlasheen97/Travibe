import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:travibe/core/constants/app_sizes.dart';
import 'package:travibe/core/theme/app_styles.dart';
import 'package:travibe/core/theme/dark_colors.dart';
import 'package:travibe/l10n/l10n.dart';

/// Show/hide-password icons shared by every password field.
abstract final class PasswordEye {
  /// Shown while the password is visible.
  static const visible = 'assets/images/icons/eye.svg';

  /// Shown while the password is hidden.
  static const hidden = 'assets/images/icons/eye_slash.svg';

  static Widget icon({
    required bool obscured,
    double size = AppSizes.fieldIconSize,
  }) =>
      SvgPicture.asset(obscured ? hidden : visible, width: size, height: size);
}

/// Title above a form field (Login style); [required] adds a red asterisk.
/// Also used above picker fields so a form's labels all match.
class FieldLabel extends StatelessWidget {
  const FieldLabel(this.text, {super.key, this.required = false});

  final String text;
  final bool required;

  @override
  Widget build(BuildContext context) => required
      ? Text.rich(
          TextSpan(
            text: text,
            children: const [
              TextSpan(
                text: ' *',
                style: TextStyle(color: DarkColors.dangerColor),
              ),
            ],
          ),
          style: AppStyles.smallSubtitlesStyles,
          semanticsLabel: context.l10n.fieldRequired(text),
        )
      : Text(text, style: AppStyles.smallSubtitlesStyles);
}

class CustomTextField extends StatefulWidget {
  const CustomTextField({
    super.key,
    required this.title,
    this.hintText,
    this.controller,
    this.validator,
    this.onChanged,
    this.onSaved,
    this.keyboardType,
    this.textInputAction,
    this.prefixIcon,
    this.reservePrefixSpace = true,
    this.suffixIcon,
    this.obscureText = false,
    this.enabled = true,
    this.readOnly = false,
    this.maxLines = 1,
    this.minLines,
    this.textCapitalization = TextCapitalization.none,
    this.autofocus = false,
    this.passwordVisibilityToggle = false,
    this.focusNode,
    this.errorText,
    this.isRequired = false,
    this.fieldKey,
    this.maxLength,
  });

  /// Adds a red asterisk after [title].
  final bool isRequired;

  /// Key for the inner [TextFormField] (tests read its controller/state).
  final Key? fieldKey;

  /// Enforced limit; shows a right-aligned `n/max` counter under the field.
  final int? maxLength;

  /// Server-side error shown under the field (e.g. a 422 on the password).
  final String? errorText;

  final bool passwordVisibilityToggle;
  final FocusNode? focusNode;
  final String title;
  final String? hintText;

  final TextEditingController? controller;

  final String? Function(String?)? validator;
  final void Function(String)? onChanged;
  final void Function(String?)? onSaved;

  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;

  final Widget? prefixIcon;

  /// Preserve the historical empty prefix slot for existing consumers.
  /// Icon-free fields can opt out to use the normal content inset instead.
  final bool reservePrefixSpace;
  final Widget? suffixIcon;

  final bool obscureText;
  final bool enabled;
  final bool readOnly;
  final bool autofocus;

  final int maxLines;
  final int? minLines;

  final TextCapitalization textCapitalization;

  @override
  State<CustomTextField> createState() => _CustomTextFieldState();
}

class _CustomTextFieldState extends State<CustomTextField> {
  bool _visible = false;
  late final FocusNode _ownFocus = FocusNode();
  FocusNode get _focus => widget.focusNode ?? _ownFocus;
  bool get _obscured =>
      widget.passwordVisibilityToggle ? !_visible : widget.obscureText;

  /// Single-line fields get the Figma [AppSizes.fieldHeight] box.
  bool get _singleLine => _obscured || widget.maxLines <= 1;

  void _toggle() {
    final selection = widget.controller?.selection;
    setState(() => _visible = !_visible);
    _focus.requestFocus();
    if (selection != null && selection.isValid) {
      widget.controller!.selection = selection;
    }
  }

  @override
  void dispose() {
    _ownFocus.dispose();
    super.dispose();
  }

  Widget _counter(
    BuildContext context, {
    required int currentLength,
    required bool isFocused,
    int? maxLength,
  }) => Text(
    '$currentLength/$maxLength',
    style: TextStyle(
      color: Colors.white.withValues(alpha: 0.55),
      fontSize: AppSizes.fieldCounterFont,
    ),
  );

  Widget _eye() {
    final label = _visible
        ? context.l10n.hidePassword
        : context.l10n.showPassword;
    return SizedBox.square(
      dimension: AppSizes.fieldEyeTapSize,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        // No node of its own: the button merges into the decorator's suffix
        // node, so it is never flagged invisible when scrolled out of a list.
        child: Semantics(
          label: label,
          button: true,
          enabled: widget.enabled,
          onTap: widget.enabled ? _toggle : null,
          child: ExcludeSemantics(
            child: IconButton(
              onPressed: widget.enabled ? _toggle : null,
              icon: SizedBox.square(
                dimension: AppSizes.fieldIconSize,
                child: SvgPicture.asset(
                  _visible ? PasswordEye.visible : PasswordEye.hidden,
                  width: AppSizes.fieldIconSize,
                  height: AppSizes.fieldIconSize,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final singleLine = _singleLine;
    // Single-line: no vertical padding around the icon, so the box height
    // comes from [AppSizes.fieldHeight] rather than icon + 2 × padding.
    final iconVertical = singleLine ? 0.0 : AppSizes.fieldPadding;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (widget.title.isNotEmpty) ...[
          FieldLabel(widget.title, required: widget.isRequired),
          const SizedBox(height: AppSizes.fieldLabelGap),
        ],

        TextFormField(
          key: widget.fieldKey,
          controller: widget.controller,
          focusNode: _focus,
          validator: widget.validator,
          onChanged: widget.onChanged,
          onSaved: widget.onSaved,
          keyboardType:
              widget.keyboardType ??
              (widget.maxLines > 1 ? TextInputType.multiline : null),
          maxLength: widget.maxLength,
          buildCounter: widget.maxLength == null ? null : _counter,
          textAlignVertical: widget.maxLines > 1 ? TextAlignVertical.top : null,
          textInputAction: widget.textInputAction,
          obscureText: _obscured,
          enabled: widget.enabled,
          readOnly: widget.readOnly,
          maxLines: _obscured ? 1 : widget.maxLines,
          minLines: widget.minLines,
          autofocus: widget.autofocus,
          textCapitalization: widget.textCapitalization,

          style: const TextStyle(
            color: Colors.white,
            fontSize: AppSizes.fieldFont,
          ),

          cursorColor: Colors.white,

          decoration: InputDecoration(
            hintText: widget.hintText,
            errorText: widget.errorText,
            errorMaxLines: 3,
            errorStyle: const TextStyle(color: DarkColors.dangerColor),

            hintStyle: TextStyle(
              color: Colors.white.withValues(alpha: 0.55),
              fontSize: AppSizes.fieldFont,
            ),

            // Material 3 adds 4px after prefixIcon. Count it toward the gap,
            // and don't let the default 48px width stretch smaller icons.
            prefixIconConstraints: widget.prefixIcon == null
                ? null
                : BoxConstraints(
                    minWidth: 0,
                    // Single-line: the box sets the height and the icon sits
                    // centered at its own size.
                    minHeight: singleLine ? 0 : kMinInteractiveDimension,
                  ),
            prefixIcon: widget.prefixIcon == null && !widget.reservePrefixSpace
                ? null
                : Padding(
                    padding: widget.prefixIcon == null
                        ? const EdgeInsets.all(AppSizes.fieldPadding)
                        : EdgeInsetsDirectional.fromSTEB(
                            AppSizes.fieldPadding,
                            iconVertical,
                            (AppSizes.fieldIconGap -
                                    (Theme.of(context).useMaterial3
                                        ? AppSizes.fieldM3PrefixInset
                                        : 0))
                                .clamp(0, double.infinity),
                            iconVertical,
                          ),
                    child: widget.prefixIcon,
                  ),

            suffixIcon: widget.passwordVisibilityToggle
                ? _eye()
                : widget.suffixIcon,

            filled: true,
            fillColor: const Color(0xFF171717),

            // Min height only: larger text scales still grow, never clip.
            // Error and counter text sit below this box.
            constraints: singleLine
                ? BoxConstraints(minHeight: AppSizes.fieldHeight)
                : null,
            contentPadding: singleLine
                ? const EdgeInsets.symmetric(
                    horizontal: AppSizes.fieldPadding,
                    vertical: AppSizes.fieldSingleLineVerticalPadding,
                  )
                : const EdgeInsets.all(AppSizes.fieldPadding),
          ),
        ),
      ],
    );
  }
}
