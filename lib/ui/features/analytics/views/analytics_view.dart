import 'dart:math' as math;

import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/app_state.dart';
import '../../../core/app_theme.dart';
import '../../../core/currency_formatter.dart';
import '../../../core/icon_catalog.dart';
import '../view_models/analytics_view_model.dart';

/// Displays expense category donut chart, ranked breakdown, and 6-period
/// income vs. expense bar chart.
class AnalyticsView extends StatefulWidget {
  const AnalyticsView({super.key});

  @override
  State<AnalyticsView> createState() => _AnalyticsViewState();
}

class _AnalyticsViewState extends State<AnalyticsView> {
  late final AnalyticsViewModel _viewModel;
  int _lastSyncedRevision = -1;
  int _touchedPieIndex = -1;

  @override
  void initState() {
    super.initState();
    final appState = context.read<AppState>();
    _viewModel = AnalyticsViewModel(transactionRepo: appState.transactionRepo);
    _lastSyncedRevision = appState.dataRevision;
    _viewModel.load(
      settings: appState.settings,
      selectedPeriod: appState.selectedPeriod,
      allCategories: appState.allCategories,
    );
  }

  @override
  void dispose() {
    _viewModel.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final appState = context.watch<AppState>();
    if (appState.dataRevision != _lastSyncedRevision) {
      _lastSyncedRevision = appState.dataRevision;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _viewModel.load(
            settings: appState.settings,
            selectedPeriod: appState.selectedPeriod,
            allCategories: appState.allCategories,
          );
        }
      });
    }

    final theme = Theme.of(context);
    final colors = theme.extension<FinanceColors>() ?? FinanceColors.light;
    final symbol = appState.settings.currencySymbol;

    return ListenableBuilder(
      listenable: _viewModel,
      builder: (context, _) {
        final cf = _viewModel.cashFlow;
        final savingsRate = cf.incomeMinor <= 0
            ? 0.0
            : ((cf.netMinor / cf.incomeMinor) * 100.0).clamp(-999.0, 100.0);

        return Scaffold(
          appBar: AppBar(title: const Text('Analytics')),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
            children: <Widget>[
              SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: AnalyticsRange.values.map((range) {
                    return Padding(
                      padding: const EdgeInsets.only(right: 8),
                      child: ChoiceChip(
                        selected: _viewModel.range == range,
                        label: Text(range.label),
                        onSelected: (_) => _viewModel.setRange(
                          range,
                          settings: appState.settings,
                          selectedPeriod: appState.selectedPeriod,
                          allCategories: appState.allCategories,
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _KpiCard(
                      label: 'Income',
                      value: CurrencyFormatter.format(
                        cf.incomeMinor,
                        symbol: symbol,
                        compactWhole: true,
                      ),
                      color: colors.income,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _KpiCard(
                      label: 'Expenses',
                      value: CurrencyFormatter.format(
                        cf.expenseMinor,
                        symbol: symbol,
                        compactWhole: true,
                      ),
                      color: colors.expense,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 10),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _KpiCard(
                      label: 'Net Savings',
                      value: CurrencyFormatter.format(
                        cf.netMinor,
                        symbol: symbol,
                        showSign: true,
                        compactWhole: true,
                      ),
                      color: cf.netMinor >= 0 ? colors.income : colors.expense,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: _KpiCard(
                      label: 'Savings Rate',
                      value: cf.incomeMinor <= 0
                          ? '—'
                          : '${savingsRate.toStringAsFixed(0)}%',
                      color: theme.colorScheme.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 20),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Spending by Category',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_viewModel.isLoading)
                        const SizedBox(
                          height: 180,
                          child: Center(child: CircularProgressIndicator()),
                        )
                      else if (_viewModel.categorySlices.isEmpty)
                        SizedBox(
                          height: 140,
                          child: Center(
                            child: Text(
                              'No expenses recorded for this range.',
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        )
                      else ...<Widget>[
                        SizedBox(
                          height: 210,
                          child: PieChart(
                            PieChartData(
                              centerSpaceRadius: 48,
                              sectionsSpace: 2,
                              pieTouchData: PieTouchData(
                                touchCallback: (event, response) {
                                  if (!event.isInterestedForInteractions ||
                                      response?.touchedSection == null) {
                                    setState(() => _touchedPieIndex = -1);
                                    return;
                                  }
                                  setState(() {
                                    _touchedPieIndex = response!
                                        .touchedSection!
                                        .touchedSectionIndex;
                                  });
                                },
                              ),
                              sections: List<PieChartSectionData>.generate(
                                _viewModel.categorySlices.length,
                                (i) {
                                  final slice = _viewModel.categorySlices[i];
                                  final isTouched = i == _touchedPieIndex;
                                  return PieChartSectionData(
                                    color: Color(slice.category.colorValue),
                                    value: slice.amountMinor.toDouble(),
                                    radius: isTouched ? 60 : 52,
                                    title: slice.percent >= 8
                                        ? '${slice.percent.toStringAsFixed(0)}%'
                                        : '',
                                    titleStyle: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  );
                                },
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        for (final slice in _viewModel.categorySlices)
                          Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: Row(
                              children: <Widget>[
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: Color(slice.category.colorValue)
                                        .withValues(alpha: 0.14),
                                    borderRadius: BorderRadius.circular(8),
                                  ),
                                  child: Icon(
                                    IconCatalog.byCode(slice.category.iconCode),
                                    size: 16,
                                    color: Color(slice.category.colorValue),
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    slice.category.name,
                                    style: theme.textTheme.bodyMedium?.copyWith(
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ),
                                Text(
                                  '${slice.percent.toStringAsFixed(1)}%',
                                  style: theme.textTheme.labelMedium?.copyWith(
                                    color: theme.colorScheme.onSurfaceVariant,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Text(
                                  CurrencyFormatter.format(
                                    slice.amountMinor,
                                    symbol: symbol,
                                  ),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ],
                            ),
                          ),
                      ],
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        'Income vs. Expenses (Last 6 Periods)',
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 16),
                      if (_viewModel.trendPoints.isEmpty)
                        const SizedBox(height: 160)
                      else
                        SizedBox(
                          height: 220,
                          child: _CashFlowBarChart(
                            points: _viewModel.trendPoints,
                            incomeColor: colors.income,
                            expenseColor: colors.expense,
                            symbol: symbol,
                          ),
                        ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({
    required this.label,
    required this.value,
    required this.color,
  });

  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 4),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium?.copyWith(
                color: color,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CashFlowBarChart extends StatelessWidget {
  const _CashFlowBarChart({
    required this.points,
    required this.incomeColor,
    required this.expenseColor,
    required this.symbol,
  });

  final List<PeriodCashFlowPoint> points;
  final Color incomeColor;
  final Color expenseColor;
  final String symbol;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    var maxMinor = 10000;
    for (final pt in points) {
      maxMinor = math.max(maxMinor, math.max(pt.incomeMinor, pt.expenseMinor));
    }
    final maxY = (maxMinor / 100.0) * 1.15;

    return BarChart(
      BarChartData(
        maxY: maxY,
        gridData: FlGridData(
          show: true,
          drawVerticalLine: false,
          getDrawingHorizontalLine: (val) => FlLine(
            color: theme.colorScheme.outlineVariant.withValues(alpha: 0.4),
            strokeWidth: 1,
          ),
        ),
        borderData: FlBorderData(show: false),
        titlesData: FlTitlesData(
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          leftTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 48,
              getTitlesWidget: (value, meta) {
                if (value == 0) {
                  return Text('0', style: theme.textTheme.labelSmall);
                }
                final label = value >= 1000
                    ? '$symbol${(value / 1000).toStringAsFixed(0)}k'
                    : '$symbol${value.toStringAsFixed(0)}';
                return Text(label, style: theme.textTheme.labelSmall);
              },
            ),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 28,
              getTitlesWidget: (value, meta) {
                final idx = value.toInt();
                if (idx < 0 || idx >= points.length) {
                  return const SizedBox.shrink();
                }
                return Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    points[idx].period.formatShortLabel(),
                    style: theme.textTheme.labelSmall?.copyWith(fontSize: 10),
                  ),
                );
              },
            ),
          ),
        ),
        barGroups: List<BarChartGroupData>.generate(points.length, (i) {
          final pt = points[i];
          return BarChartGroupData(
            x: i,
            barsSpace: 4,
            barRods: <BarChartRodData>[
              BarChartRodData(
                toY: pt.incomeMinor / 100.0,
                color: incomeColor,
                width: 9,
                borderRadius: BorderRadius.circular(4),
              ),
              BarChartRodData(
                toY: pt.expenseMinor / 100.0,
                color: expenseColor,
                width: 9,
                borderRadius: BorderRadius.circular(4),
              ),
            ],
          );
        }),
      ),
    );
  }
}
