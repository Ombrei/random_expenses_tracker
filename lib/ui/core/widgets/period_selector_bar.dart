import 'package:material_ui/material_ui.dart';

import '../../../domain/models/pay_period.dart';

/// Compact `< Period >` navigation bar with tap-to-reset to today's cycle.
class PeriodSelectorBar extends StatelessWidget {
  const PeriodSelectorBar({
    super.key,
    required this.period,
    required this.onPrevious,
    required this.onNext,
    required this.onTapToday,
  });

  final PayPeriod period;
  final VoidCallback onPrevious;
  final VoidCallback onNext;
  final VoidCallback onTapToday;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final daysLeft = period.daysUntilNextCycle(DateTime.now());

    return Row(
      children: <Widget>[
        IconButton(
          onPressed: onPrevious,
          icon: const Icon(Icons.chevron_left_rounded),
          tooltip: 'Previous period',
        ),
        Expanded(
          child: InkWell(
            onTap: onTapToday,
            borderRadius: BorderRadius.circular(12),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Text(
                    period.formatLabel(includeYear: true),
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    daysLeft == 0
                        ? 'Past period (tap for current)'
                        : '$daysLeft ${daysLeft == 1 ? 'day' : 'days'} until next payday',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
        IconButton(
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right_rounded),
          tooltip: 'Next period',
        ),
      ],
    );
  }
}
