import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import 'fb_icon.dart';

@immutable
class FbDockItem {
  const FbDockItem(this.icon, this.label);

  final FbIcons icon;
  final String label;
}

/// Floating tab bar. The active tab is a red pill with its label.
class FbDock extends StatelessWidget {
  const FbDock({
    super.key,
    required this.items,
    required this.index,
    required this.onSelected,
  });

  final List<FbDockItem> items;
  final int index;
  final ValueChanged<int> onSelected;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: p.raised,
        borderRadius: BorderRadius.circular(FbRadius.dock),
        border: Border.all(color: p.line),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: Colors.black.withValues(alpha: p.isDark ? 0.45 : 0.12),
            blurRadius: 30,
            offset: const Offset(0, 12),
          ),
        ],
      ),
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Material(
          type: MaterialType.transparency,
          child: Row(
            children: <Widget>[
              for (int i = 0; i < items.length; i++)
                Expanded(
                  flex: i == index ? 19 : 10,
                  child: _tab(context, i),
                ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _tab(BuildContext context, int i) {
    final bool active = i == index;
    final FbDockItem item = items[i];
    return Semantics(
      button: true,
      selected: active,
      label: item.label,
      excludeSemantics: true,
      child: InkWell(
        onTap: () => onSelected(i),
        customBorder: const StadiumBorder(),
        child: Ink(
          height: FbSize.dockItem,
          decoration: ShapeDecoration(
            color: active ? FbColors.accent : null,
            shape: const StadiumBorder(),
          ),
          child: active
              ? Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        FbIcon(item.icon, color: FbColors.onAccent),
                        const SizedBox(width: FbSpace.s),
                        Text(item.label,
                            style: FbText.body(
                                size: 14,
                                weight: FontWeight.w600,
                                color: FbColors.onAccent)),
                      ],
                    ),
                  ),
                )
              : Center(
                  child:
                      FbIcon(item.icon, size: 22, color: context.fb.muted),
                ),
        ),
      ),
    );
  }
}
