import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';

/// 52 by 30 switch.
class FbToggle extends StatelessWidget {
  const FbToggle({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
  });

  final bool value;
  final ValueChanged<bool>? onChanged;
  final String? label;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    final Duration d = context.reduceMotion
        ? Duration.zero
        : const Duration(milliseconds: 150);
    return Semantics(
      toggled: value,
      label: label,
      enabled: onChanged != null,
      child: InkWell(
        onTap: onChanged == null ? null : () => onChanged!(!value),
        borderRadius: BorderRadius.circular(FbSize.tap / 2),
        child: SizedBox(
          width: 56,
          height: FbSize.tap,
          child: Center(
            child: AnimatedContainer(
              duration: d,
              width: 52,
              height: 30,
              padding: const EdgeInsets.all(3),
              alignment:
                  value ? Alignment.centerRight : Alignment.centerLeft,
              decoration: BoxDecoration(
                color: value ? FbColors.accent : p.line,
                borderRadius: BorderRadius.circular(15),
              ),
              child: Container(
                width: 24,
                height: 24,
                decoration: BoxDecoration(
                  color: value ? FbColors.onAccent : p.muted,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Pill-shaped choice between a few options.
class FbSegmented<T> extends StatelessWidget {
  const FbSegmented({
    super.key,
    required this.options,
    required this.selected,
    required this.onChanged,
    this.activeColor = FbColors.accent,
  });

  /// Value to label, in display order.
  final Map<T, String> options;
  final T selected;
  final ValueChanged<T> onChanged;
  final Color activeColor;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    return Material(
      color: p.raised,
      shape: StadiumBorder(side: BorderSide(color: p.line)),
      child: Padding(
        padding: const EdgeInsets.all(3),
        child: Row(
          children: <Widget>[
            for (final MapEntry<T, String> o in options.entries)
              Expanded(
                child: Semantics(
                  button: true,
                  selected: o.key == selected,
                  child: InkWell(
                    onTap: () => onChanged(o.key),
                    customBorder: const StadiumBorder(),
                    child: Ink(
                      decoration: ShapeDecoration(
                        color: o.key == selected ? activeColor : null,
                        shape: const StadiumBorder(),
                      ),
                      child: ConstrainedBox(
                        constraints: const BoxConstraints(minHeight: FbSize.tap),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                              o.value,
                              textAlign: TextAlign.center,
                              style: FbText.body(
                                size: 14,
                                weight: FontWeight.w600,
                                color: o.key == selected
                                    ? (activeColor == FbColors.accent
                                        ? FbColors.onAccent
                                        : FbColors.ink)
                                    : p.muted,
                              ),
                            ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
