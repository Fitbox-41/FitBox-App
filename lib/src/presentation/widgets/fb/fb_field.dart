import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import 'fb_icon.dart';

/// A text field with its label above it. [obscure] fields get a show/hide
/// button.
class FbField extends StatefulWidget {
  const FbField({
    super.key,
    required this.label,
    this.controller,
    this.hint,
    this.helper,
    this.obscure = false,
    this.enabled = true,
    this.keyboardType,
    this.textInputAction,
    this.textCapitalization = TextCapitalization.none,
    this.autofillHints,
    this.maxLength,
    this.validator,
    this.onChanged,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController? controller;
  final String? hint;
  final String? helper;
  final bool obscure;
  final bool enabled;
  final TextInputType? keyboardType;
  final TextInputAction? textInputAction;
  final TextCapitalization textCapitalization;
  final Iterable<String>? autofillHints;
  final int? maxLength;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final ValueChanged<String>? onSubmitted;

  @override
  State<FbField> createState() => _FbFieldState();
}

class _FbFieldState extends State<FbField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        ExcludeSemantics(
          child: Text(widget.label,
              style: FbText.body(
                  size: 13, weight: FontWeight.w500, color: p.muted)),
        ),
        const SizedBox(height: 6),
        Semantics(
          label: widget.label,
          child: TextFormField(
            controller: widget.controller,
            enabled: widget.enabled,
            obscureText: widget.obscure && _hidden,
            keyboardType: widget.keyboardType,
            textInputAction: widget.textInputAction,
            textCapitalization: widget.textCapitalization,
            autofillHints: widget.autofillHints,
            maxLength: widget.maxLength,
            validator: widget.validator,
            onChanged: widget.onChanged,
            onFieldSubmitted: widget.onSubmitted,
            style: FbText.body(size: 16, color: p.text),
            decoration: InputDecoration(
              hintText: widget.hint,
              helperText: widget.helper,
              helperMaxLines: 3,
              helperStyle: FbText.body(size: 13, color: p.muted),
              errorMaxLines: 3,
              suffixIcon: widget.obscure
                  ? IconButton(
                      tooltip: _hidden ? 'Show password' : 'Hide password',
                      onPressed: () => setState(() => _hidden = !_hidden),
                      icon: FbIcon(_hidden ? FbIcons.eye : FbIcons.eyeOff,
                          color: p.muted),
                    )
                  : null,
            ),
          ),
        ),
      ],
    );
  }
}
