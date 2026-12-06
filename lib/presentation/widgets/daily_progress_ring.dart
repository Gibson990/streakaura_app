import 'package:flutter/material.dart';

/// Ring showing how many of today's habits are done.
class DailyProgressRing extends StatelessWidget {
  const DailyProgressRing({
    super.key,
    required this.done,
    required this.total,
    this.size = 88,
  });

  final int done;
  final int total;
  final double size;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final value = total == 0 ? 0.0 : (done / total).clamp(0.0, 1.0);
    return Semantics(
      label: '$done of $total habits done today',
      child: SizedBox(
        width: size,
        height: size,
        child: Stack(
          alignment: Alignment.center,
          children: [
            SizedBox.expand(
              child: CircularProgressIndicator(
                value: value,
                strokeWidth: 8,
                strokeCap: StrokeCap.round,
              ),
            ),
            Text('$done/$total', style: theme.textTheme.titleMedium),
          ],
        ),
      ),
    );
  }
}
