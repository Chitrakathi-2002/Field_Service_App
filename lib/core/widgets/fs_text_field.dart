import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../theme/app_icon_size.dart';
import '../theme/app_spacing.dart';
import '../theme/app_text_styles.dart';

/// Text input with the label above the field. Borders, fill and hint styling come from the
/// theme's `inputDecorationTheme`, so this and a plain `TextFormField` look the same.
class FsTextField extends StatefulWidget {
  final String label;
  final String hint;
  final TextEditingController controller;
  final IconData? prefixIcon;
  final bool isPassword;
  final TextInputType keyboardType;
  final String? Function(String?)? validator;
  final int maxLines;
  final Iterable<String>? autofillHints;
  final TextInputAction? textInputAction;
  final ValueChanged<String>? onSubmitted;
  final ValueChanged<String>? onChanged;
  final List<TextInputFormatter>? inputFormatters;
  final bool enabled;
  final String? helperText;

  const FsTextField({
    super.key,
    required this.label,
    this.hint = '',
    required this.controller,
    this.prefixIcon,
    this.isPassword = false,
    this.keyboardType = TextInputType.text,
    this.validator,
    this.maxLines = 1,
    this.autofillHints,
    this.textInputAction,
    this.onSubmitted,
    this.onChanged,
    this.inputFormatters,
    this.enabled = true,
    this.helperText,
  });

  @override
  State<FsTextField> createState() => _FsTextFieldState();
}

class _FsTextFieldState extends State<FsTextField> {
  late bool _obscureText = widget.isPassword;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(widget.label, style: AppTextStyles.inputLabel),
        const SizedBox(height: AppSpacing.sm),
        TextFormField(
          controller: widget.controller,
          obscureText: widget.isPassword && _obscureText,
          keyboardType: widget.keyboardType,
          maxLines: widget.isPassword ? 1 : widget.maxLines,
          validator: widget.validator,
          autofillHints: widget.autofillHints,
          textInputAction: widget.textInputAction,
          onFieldSubmitted: widget.onSubmitted,
          onChanged: widget.onChanged,
          inputFormatters: widget.inputFormatters,
          enabled: widget.enabled,
          style: AppTextStyles.inputText,
          decoration: InputDecoration(
            hintText: widget.hint.isEmpty ? null : widget.hint,
            helperText: widget.helperText,
            helperMaxLines: 3,
            errorMaxLines: 3,
            prefixIcon: widget.prefixIcon != null
                ? Icon(widget.prefixIcon, size: AppIconSize.md)
                : null,
            suffixIcon: widget.isPassword
                ? IconButton(
                    tooltip: _obscureText ? 'Show password' : 'Hide password',
                    icon: Icon(
                      _obscureText ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      size: AppIconSize.md,
                    ),
                    onPressed: () => setState(() => _obscureText = !_obscureText),
                  )
                : null,
          ),
        ),
      ],
    );
  }
}
