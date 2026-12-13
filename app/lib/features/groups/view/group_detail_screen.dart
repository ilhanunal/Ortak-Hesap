import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/money.dart';
import '../../../data/repositories/app_repository.dart';
import '../../../ui/widgets.dart';
import '../viewmodel/group_detail_view_model.dart';

/// S5: group detail with headline balance and the expense list.
class GroupDetailScreen extends StatelessWidget {
  const GroupDetailScreen({super.key, required this.groupId});
  final String groupId;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
    create: (c) => GroupDetailViewModel(c.read<AppRepository>(), groupId),
    child: const _GroupDetailView(),
  );
}

String _dayLabel(DateTime day) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return DateFormat('d MMMM').format(day);
}

class _GroupDetailView extends StatelessWidget {
  const _GroupDetailView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GroupDetailViewModel>();
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    final sections = vm.sections;
    return Scaffold(
      appBar: AppBar(
        title: Text(vm.group.name),
        actions: [
          IconButton(
            tooltip: 'Insights',
            icon: const Icon(Icons.bar_chart),
            onPressed: () => context.push('/group/${vm.groupId}/insights'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        children: [
          SummaryCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your balance',
                  style: t.labelLarge?.copyWith(color: s.onPrimaryContainer),
                ),
                const SizedBox(height: 4),
                BalanceText(
                  vm.myBalance,
                  style: t.displaySmall,
                  semanticLabel: vm.balanceLabel,
                ),
                const SizedBox(height: 4),
                Text(
                  vm.balanceLabel,
                  style: t.bodyMedium?.copyWith(color: s.onSurfaceVariant),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () =>
                            context.push('/group/${vm.groupId}/balances'),
                        child: const Text('Balances'),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _showMembers(context, vm),
                        child: const Text('Members'),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          const SectionTitle('Expenses'),
          if (sections.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Text(
                'No expenses yet. Tap "Add expense" to log the first one.',
                style: t.bodyLarge?.copyWith(color: s.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ),
          for (final section in sections) ...[
            const SizedBox(height: 12),
            Text(
              _dayLabel(section.day),
              style: t.labelMedium?.copyWith(color: s.onSurfaceVariant),
            ),
            for (final row in section.rows) _ExpenseTile(row: row),
          ],
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/group/${vm.groupId}/add'),
        icon: const Icon(Icons.add),
        label: const Text('Add expense'),
      ),
    );
  }

  void _showMembers(BuildContext context, GroupDetailViewModel vm) {
    final t = Theme.of(context).textTheme;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (_) => SafeArea(
        child: ListenableBuilder(
          listenable: vm,
          builder: (context, _) => Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Members', style: t.titleLarge),
                const SizedBox(height: 8),
                for (final m in vm.members)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Avatar(m.name),
                    title: Text(
                      m.id == vm.repo.currentUser.id
                          ? '${m.name} (you)'
                          : m.name,
                    ),
                    trailing: BalanceText(vm.balances[m.id] ?? 0, signed: true),
                  ),
                if (vm.group.inviteCode != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      'Invite code: ${vm.group.inviteCode}',
                      style: t.bodyMedium,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({required this.row});
  final ExpenseRow row;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    final e = row.expense;
    final (shareText, shareColor) = switch (row.shareKind) {
      ShareKind.lent => ('you lent ${formatTry(row.shareMinor)}', s.primary),
      ShareKind.owe => ('you owe ${formatTry(row.shareMinor)}', s.tertiary),
      ShareKind.none => ('not involved', s.onSurfaceVariant),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Semantics(
        label:
            '${e.title}, ${formatTry(e.amountMinor)}, ${row.payerLabel}, $shareText',
        excludeSemantics: true,
        child: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: s.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.receipt_long, size: 20, color: s.primary),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(e.title, style: t.titleMedium),
                  Text(
                    row.payerLabel,
                    style: t.bodyMedium?.copyWith(color: s.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(formatTry(e.amountMinor), style: t.titleMedium),
                Text(
                  shareText,
                  style: t.labelSmall?.copyWith(color: shareColor),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
