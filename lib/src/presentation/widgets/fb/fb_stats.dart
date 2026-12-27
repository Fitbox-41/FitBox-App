import 'package:flutter/material.dart';

import '../../../core/theme/tokens.dart';
import 'fb_tag.dart';

@immutable
class FbStat {
  const FbStat(this.label, this.value);

  final String label;
  final String value;
}

/// Labelled numbers in equal columns, separated by hairlines. More items than
/// [columns] wrap onto further rows.
class FbStatGrid extends StatelessWidget {
  const FbStatGrid({
    super.key,
    required this.stats,
    this.columns = 3,
    this.valueSize = 24,
  });

  final List<FbStat> stats;
  final int columns;
  final double valueSize;

  @override
  Widget build(BuildContext context) {
    final FbPalette p = context.fb;
    final List<Widget> rows = <Widget>[];
    for (int start = 0; start < stats.length; start += columns) {
      if (start > 0) {
        rows.add(Divider(height: 29, color: p.line));
      }
      rows.add(IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            for (int i = 0; i < columns; i++) ...<Widget>[
              if (i > 0)
                VerticalDivider(width: 29, thickness: 1, color: p.line),
              Expanded(
                child: start + i < stats.length
                    ? _cell(context, stats[start + i])
                    : const SizedBox.shrink(),
              ),
            ],
          ],
        ),
      ));
    }
    return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch, children: rows);
  }

  Widget _cell(BuildContext context, FbStat stat) => MergeSemantics(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: FbLabel(stat.label),
            ),
            const SizedBox(height: 6),
            FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Text(stat.value,
                  style: FbText.stat(valueSize, color: context.fb.text)),
            ),
          ],
        ),
      );
}

/// Progress drawn as a row of segments.
class FbTicks extends StatelessWidget {
  const FbTicks({
    super.key,
    required this.value,
    this.count = 24,
    this.height = 10,
    this.color = FbColors.accent,
    this.trackColor,
  });

  /// 0 to 1.
  final double value;
  final int count;
  final double height;
  final Color color;
  final Color? trackColor;

  @override
  Widget build(BuildContext context) {
    final double v = value.clamp(0.0, 1.0);
    final int filled = (v * count).round();
    return Semantics(
      label: '${(v * 100).round()} percent',
      child: Row(
        children: <Widget>[
          for (int i = 0; i < count; i++) ...<Widget>[
            if (i > 0) const SizedBox(width: 3),
            Expanded(
              child: Container(
                height: height,
                decoration: BoxDecoration(
                  color: i < filled ? color : (trackColor ?? context.fb.line),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
