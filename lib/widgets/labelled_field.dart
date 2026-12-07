import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme/app_theme.dart';

/// A text field with its label above it, as in the prototype's log-in and
/// sign-up screens. The outline and focus colour come from the theme's
/// `inputDecorationTheme`.
///
/// The label and field are merged into one semantics node, so TalkBack
/// says "First name, edit box" instead of reading the label on its own.
class LabelledField extends StatelessWidget {
  const LabelledField({
    super.key,
    required this.label,
    required this.controller,
    this.hint,
    this.validator,
    this.keyboardType,
    this.textInputAction = TextInputAction.next,
    this.autofillHints,
    this.obscureText = false,
    this.suffix,
    this.onSubmitted,
    this.textCapitalization = TextCapitalization.none,
    this.inputFormatters,
    this.style,
    this.enabled = true,
  });

  final String label;
  final TextEditingController controller;
  final String? hint;
  final FormFieldValidator<String>? validator;
  final TextInputType? keyboardType;
  final TextInputAction textInputAction;
  final Iterable<String>? autofillHints;
  final bool obscureText;

  /// Shown at the end of the field, such as a show-password button.
  final Widget? suffix;
  final ValueChanged<String>? onSubmitted;
  final TextCapitalization textCapitalization;
  final List<TextInputFormatter>? inputFormatters;
  final TextStyle? style;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            label,
            style: textTheme.labelMedium?.copyWith(color: AppColors.ink),
          ),
          const SizedBox(height: AppSpacing.gapHairline),
          TextFormField(
            controller: controller,
            validator: validator,
            keyboardType: keyboardType,
            textInputAction: textInputAction,
            autofillHints: autofillHints,
            obscureText: obscureText,
            autocorrect:
                !obscureText && keyboardType != TextInputType.emailAddress,
            enableSuggestions: !obscureText,
            textCapitalization: textCapitalization,
            inputFormatters: inputFormatters,
            onFieldSubmitted: onSubmitted,
            enabled: enabled,
            style: style ?? textTheme.bodyLarge,
            decoration: InputDecoration(
              hintText: hint,
              suffixIcon: suffix,
              // Errors wrap instead of being cut off at large text sizes.
              errorMaxLines: 3,
            ),
          ),
        ],
      ),
    );
  }
}

/// The eye button at the end of a password field.
class ShowPasswordButton extends StatelessWidget {
  const ShowPasswordButton({
    super.key,
    required this.showing,
    required this.onPressed,
  });

  final bool showing;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: showing ? 'Hide password' : 'Show password',
      icon: Icon(showing ? Icons.visibility_off : Icons.visibility),
      onPressed: onPressed,
    );
  }
}

/// The message under a form when the server says no, read out by
/// TalkBack as soon as it appears.
class FormErrorText extends StatelessWidget {
  const FormErrorText(this.message, {super.key});

  final String message;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Semantics(
      liveRegion: true,
      child: Text(
        message,
        style: theme.textTheme.bodyMedium?.copyWith(
          color: theme.colorScheme.error,
        ),
      ),
    );
  }
}
