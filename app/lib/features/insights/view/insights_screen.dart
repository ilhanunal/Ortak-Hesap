import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../app/settings.dart';
import '../../../core/insights.dart';
import '../../../core/money.dart';
import '../../../data/rates/rates_repository.dart';
import '../../../data/repositories/app_repository.dart';
import '../../../ui/widgets.dart';
import '../viewmodel/insights_view_model.dart';

/// Spending chart, budget forecast and exchange rates of one group.
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key, required this.groupId});
  final String groupId;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) => InsightsViewModel(
          c.read<AppRepository>(),
          c.read<RatesRepository>(),
          groupId,
        ),
        child: const _InsightsView(),
      );
}

class _InsightsView extends StatelessWidget {
  const _InsightsView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<InsightsViewModel>();
    return Scaffold(
      appBar: AppBar(title: Text('${vm.group.name} insights')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _BudgetCard(vm: vm),
          const SizedBox(height: 16),
          const SectionTitle('Last 7 days'),
          const SizedBox(height: 8),
          _WeekChart(days: vm.lastWeek),
          const SizedBox(height: 16),
          const SectionTitle('Who paid this month'),
          const SizedBox(height: 8),
          _PaidByList(vm: vm),
          const SizedBox(height: 16),
          const SectionTitle('In other currencies'),
          const SizedBox(height: 8),
          _RatesCard(vm: vm),
        ],
      ),
    );
  }
}

class _BudgetCard extends StatelessWidget {
  const _BudgetCard({required this.vm});
  final InsightsViewModel vm;

  Future<void> _editBudget(BuildContext context, int? current) async {
    final settings = context.read<SettingsController>();
    final controller = TextEditingController(
        text: current == null ? '' : formatAmount(current));
    final result = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Monthly budget'),
        content: TextField(
          controller: controller,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(
            labelText: 'Budget for the group',
            prefixText: '₺ ',
            helperText: 'Leave empty to remove the budget',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(controller.text),
            child: const Text('Save'),
          ),
        ],
      ),
    );
    if (result == null) return;
    await settings.setBudget(vm.groupId, parseAmount(result));
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    final budget = context.watch<SettingsController>().budgetFor(vm.groupId);
    final over = budget != null && vm.forecast > budget;
    return SummaryCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Spent this month',
              style: t.labelLarge?.copyWith(color: s.onPrimaryContainer)),
          const SizedBox(height: 4),
          Text(formatTry(vm.monthTotal),
              style: t.displaySmall?.copyWith(color: s.onPrimaryContainer)),
          Text('Your share: ${formatTry(vm.myShare)}',
              style: t.bodyMedium?.copyWith(color: s.onPrimaryContainer)),
          const SizedBox(height: 12),
          Text('At this pace: about ${formatTry(vm.forecast)} by month end',
              style: t.titleMedium?.copyWith(color: s.onPrimaryContainer)),
          if (budget != null) ...[
            const SizedBox(height: 12),
            LinearProgressIndicator(
              value: (vm.monthTotal / budget).clamp(0, 1).toDouble(),
              minHeight: 8,
              borderRadius: BorderRadius.circular(4),
              color: over ? s.tertiary : s.primary,
              backgroundColor: s.surface,
              semanticsLabel: 'Budget used',
            ),
            const SizedBox(height: 6),
            // Icon and words, so the warning does not rely on colour.
            Row(
              children: [
                Icon(over ? Icons.warning_amber : Icons.check_circle,
                    size: 18, color: over ? s.tertiary : s.primary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    over
                        ? 'Forecast is ${formatTry(vm.forecast - budget)} over the ${formatTry(budget)} budget'
                        : 'On track for the ${formatTry(budget)} budget',
                    style: t.bodyMedium
                        ?.copyWith(color: s.onPrimaryContainer),
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          TextButton.icon(
            onPressed: () => _editBudget(context, budget),
            icon: const Icon(Icons.edit, size: 18),
            label: Text(budget == null ? 'Set a budget' : 'Change budget'),
          ),
        ],
      ),
    );
  }
}

class _WeekChart extends StatelessWidget {
  const _WeekChart({required this.days});
  final List<DayTotal> days;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final max = days.fold<int>(0, (m, d) => d.minor > m ? d.minor : m);
    final summary = days
        .where((d) => d.minor > 0)
        .map((d) => '${DateFormat('EEEE').format(d.day)} ${formatTry(d.minor)}')
        .join(', ');
    if (max == 0) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Text('No spending in the last 7 days.',
            textAlign: TextAlign.center,
            style: t.bodyMedium?.copyWith(color: s.onSurfaceVariant)),
      );
    }
    return Semantics(
      label: 'Spending chart: $summary',
      child: SizedBox(
        height: 180,
        child: BarChart(
          BarChartData(
            maxY: max / 100 * 1.15,
            gridData: const FlGridData(show: false),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              leftTitles: const AxisTitles(),
              rightTitles: const AxisTitles(),
              topTitles: const AxisTitles(),
              bottomTitles: AxisTitles(
                sideTitles: SideTitles(
                  showTitles: true,
                  getTitlesWidget: (value, meta) => SideTitleWidget(
                    meta: meta,
                    child: Text(
                      DateFormat('E').format(days[value.toInt()].day),
                      style: t.labelSmall,
                    ),
                  ),
                ),
              ),
            ),
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => s.inverseSurface,
                getTooltipItem: (group, groupIndex, rod, rodIndex) =>
                    BarTooltipItem(
                  formatTry(days[group.x].minor),
                  TextStyle(color: s.onInverseSurface),
                ),
              ),
            ),
            barGroups: [
              for (var i = 0; i < days.length; i++)
                BarChartGroupData(
                  x: i,
                  barRods: [
                    BarChartRodData(
                      toY: days[i].minor / 100,
                      color: s.primary,
                      width: 22,
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(6)),
                    ),
                  ],
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PaidByList extends StatelessWidget {
  const _PaidByList({required this.vm});
  final InsightsViewModel vm;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    final paid = vm.paid;
    final max = paid.values.fold<int>(0, (m, v) => v > m ? v : m);
    return Column(
      children: [
        for (final m in vm.members)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Row(
              children: [
                Avatar(m.name, size: 32),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                              child: Text(vm.nameOf(m), style: t.bodyLarge)),
                          Text(formatTry(paid[m.id] ?? 0),
                              style: t.titleSmall),
                        ],
                      ),
                      const SizedBox(height: 4),
                      LinearProgressIndicator(
                        value: max == 0 ? 0 : (paid[m.id] ?? 0) / max,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(3),
                        backgroundColor: s.outlineVariant,
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }
}

class _RatesCard extends StatelessWidget {
  const _RatesCard({required this.vm});
  final InsightsViewModel vm;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    final result = vm.rates;
    final Widget child;
    if (vm.loadingRates) {
      child = const Center(
        child: Padding(
          padding: EdgeInsets.all(12),
          child: CircularProgressIndicator(),
        ),
      );
    } else if (result == null) {
      child = Column(
        children: [
          Row(
            children: [
              Icon(Icons.wifi_off, color: s.error),
              const SizedBox(width: 8),
              Expanded(child: Text(vm.ratesError ?? 'No exchange rates yet.')),
            ],
          ),
          TextButton(onPressed: vm.loadRates, child: const Text('Try again')),
        ],
      );
    } else {
      final format = NumberFormat('#,##0.00', 'tr_TR');
      child = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Spent this month', style: t.bodyMedium),
          for (final code in RatesRepository.currencies)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  Expanded(child: Text(code, style: t.titleMedium)),
                  Text(format.format(result.rates.convert(vm.monthTotal, code)),
                      style: t.titleMedium),
                ],
              ),
            ),
          const SizedBox(height: 4),
          Row(
            children: [
              if (result.fromCache) ...[
                Icon(Icons.wifi_off, size: 16, color: s.tertiary),
                const SizedBox(width: 4),
              ],
              Expanded(
                child: Text(
                  result.fromCache
                      ? 'Offline: saved rates of ${result.rates.date}'
                      : 'Rates of ${result.rates.date} (frankfurter.dev)',
                  style:
                      t.bodySmall?.copyWith(color: s.onSurfaceVariant),
                ),
              ),
              IconButton(
                tooltip: 'Refresh rates',
                onPressed: vm.loadRates,
                icon: const Icon(Icons.refresh, size: 18),
              ),
            ],
          ),
        ],
      );
    }
    return Card(
      child: Padding(padding: const EdgeInsets.all(16), child: child),
    );
  }
}
