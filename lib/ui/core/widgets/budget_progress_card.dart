import 'package:material_ui/material_ui.dart';

import '../../../domain/models/budget.dart';
import '../app_theme.dart';
import '../currency_formatter.dart';
import '../icon_catalog.dart';

/// Displays spending progress, remaining amount, and daily safe-to-spend
/// for an overall or category budget.
class BudgetProgressCard extends StatelessWidget {
  const BudgetProgressCard({
    super.key,
    required this.progress,
    required this.currencySymbol,
    this.onTap,
  });

  final BudgetProgress progress;
  final String currencySymbol;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<FinanceColors>() ?? FinanceColors.light;

    final Color statusColor;
    switch (progress.status) {
      case BudgetStatus.ok:
        statusColor = theme.colorScheme.primary;
      case BudgetStatus.warning:
        statusColor = colors.warning;
      case BudgetStatus.exceeded:
        statusColor = colors.exceeded;
    }

    final title = progress.budget.isOverall
        ? 'Overall Period Budget'
        : (progress.category?.name ?? 'Category Budget');
    final icon = progress.budget.isOverall
        ? Icons.account_balance_wallet_outlined
        : IconCatalog.byCode(
            progress.category?.iconCode ?? Icons.category_outlined.codePoint,
          );
    final iconColor = progress.budget.isOverall
        ? theme.colorScheme.primary
        : Color(progress.category?.colorValue ?? 0xFF0F766E);

    final clampedRatio = (progress.percentUsed / 100.0).clamp(0.0, 1.0);
    final isExceeded = progress.remainingMinor < 0;

    return Card(
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: iconColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, color: iconColor, size: 20),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      title,
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 3,
                    ),
                    decoration: BoxDecoration(
                      color: statusColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(99),
                    ),
                    child: Text(
                      '${progress.percentUsed.toStringAsFixed(0)}%',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: statusColor,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(99),
                child: LinearProgressIndicator(
                  value: clampedRatio,
                  minHeight: 8,
                  backgroundColor: theme.colorScheme.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(statusColor),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    'Spent ${CurrencyFormatter.format(progress.spentMinor, symbol: currencySymbol)} '
                    'of ${CurrencyFormatter.format(progress.budget.limitMinor, symbol: currencySymbol)}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    isExceeded
                        ? 'Over ${CurrencyFormatter.format(progress.remainingMinor.abs(), symbol: currencySymbol)}'
                        : '${CurrencyFormatter.format(progress.remainingMinor, symbol: currencySymbol)} left',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: isExceeded
                          ? colors.exceeded
                          : theme.colorScheme.onSurface,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
              if (!isExceeded &&
                  progress.dailySafeToSpendMinor > 0) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  'Safe to spend: ${CurrencyFormatter.format(progress.dailySafeToSpendMinor, symbol: currencySymbol)}/day',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: theme.colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
