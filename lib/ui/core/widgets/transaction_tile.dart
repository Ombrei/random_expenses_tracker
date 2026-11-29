import 'package:material_ui/material_ui.dart';
import 'package:intl/intl.dart';

import '../../../domain/models/finance_transaction.dart';
import '../app_state.dart';
import '../app_theme.dart';
import '../currency_formatter.dart';
import '../icon_catalog.dart';

/// Shared transaction list row used on Dashboard and Transactions tabs.
class TransactionTile extends StatelessWidget {
  const TransactionTile({
    super.key,
    required this.transaction,
    required this.appState,
    this.onTap,
    this.showDate = false,
  });

  final FinanceTransaction transaction;
  final AppState appState;
  final VoidCallback? onTap;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = theme.extension<FinanceColors>() ?? FinanceColors.light;
    final symbol = appState.settings.currencySymbol;

    final account = appState.accountById(transaction.accountId);
    final toAccount = transaction.toAccountId == null
        ? null
        : appState.accountById(transaction.toAccountId!);
    final category = appState.categoryById(transaction.categoryId);

    final Color amountColor;
    final String amountText;
    final IconData icon;
    final Color badgeColor;
    final String titleText;

    switch (transaction.type) {
      case TransactionType.income:
        amountColor = colors.income;
        amountText = CurrencyFormatter.format(
          transaction.amountMinor,
          symbol: symbol,
          showSign: true,
        );
        icon = IconCatalog.byCode(
          category?.iconCode ?? Icons.attach_money_outlined.codePoint,
          fallback: Icons.attach_money_outlined,
        );
        badgeColor = Color(category?.colorValue ?? 0xFF1B7F4B);
        titleText = category?.name ?? 'Income';
      case TransactionType.expense:
        amountColor = colors.expense;
        amountText = CurrencyFormatter.format(
          -transaction.amountMinor,
          symbol: symbol,
        );
        icon = IconCatalog.byCode(
          category?.iconCode ?? Icons.category_outlined.codePoint,
        );
        badgeColor = Color(category?.colorValue ?? 0xFF546E7A);
        titleText = category?.name ?? 'Expense';
      case TransactionType.transfer:
        amountColor = colors.transfer;
        amountText = CurrencyFormatter.format(
          transaction.amountMinor,
          symbol: symbol,
        );
        icon = Icons.swap_horiz_rounded;
        badgeColor = colors.transfer;
        titleText =
            '${account?.name ?? 'Account'} → ${toAccount?.name ?? 'Account'}';
    }

    final subtitleParts = <String>[];
    if (transaction.type != TransactionType.transfer && account != null) {
      subtitleParts.add(account.name);
    }
    if (showDate) {
      subtitleParts.add(DateFormat('MMM d').format(transaction.date));
    }
    if (transaction.note.trim().isNotEmpty) {
      subtitleParts.add(transaction.note.trim());
    }

    final txTags = transaction.tagIds
        .map(appState.tagById)
        .where((t) => t != null)
        .toList();

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: badgeColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(icon, color: badgeColor, size: 22),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Flexible(
                        child: Text(
                          titleText,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.bodyLarge?.copyWith(
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      if (transaction.recurringRuleId != null) ...<Widget>[
                        const SizedBox(width: 6),
                        Icon(
                          Icons.autorenew_rounded,
                          size: 14,
                          color: theme.colorScheme.primary,
                        ),
                      ],
                    ],
                  ),
                  if (subtitleParts.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 2),
                    Text(
                      subtitleParts.join(' • '),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (txTags.isNotEmpty) ...<Widget>[
                    const SizedBox(height: 4),
                    Wrap(
                      spacing: 4,
                      runSpacing: 4,
                      children: txTags.map((tag) {
                        final tagColor = Color(tag!.colorValue);
                        return Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 7,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: tagColor.withValues(alpha: 0.12),
                            borderRadius: BorderRadius.circular(99),
                          ),
                          child: Text(
                            '#${tag.name}',
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: tagColor,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(
              amountText,
              style: theme.textTheme.titleSmall?.copyWith(
                color: amountColor,
                fontWeight: FontWeight.w700,
                fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
