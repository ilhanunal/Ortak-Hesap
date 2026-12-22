import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/app_repository.dart';
import '../../../l10n/loc.dart';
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

String _dayLabel(Loc loc, DateTime day) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return loc.t('Today');
  if (diff == 1) return loc.t('Yesterday');
  return loc.date(day, 'd MMMM');
}

class _GroupDetailView extends StatelessWidget {
  const _GroupDetailView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GroupDetailViewModel>();
    final loc = context.loc;
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    final sections = vm.sections;
    return Scaffold(
      appBar: AppBar(
        title: Text(vm.group.name),
        actions: [
          IconButton(
            tooltip: loc.t('Insights'),
            icon: const Icon(Icons.bar_chart),
            onPressed: () => context.push('/group/${vm.groupId}/insights'),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
        children: [
          if (vm.isLeaving) const LinearProgressIndicator(),
          SummaryCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  loc.t('Your balance'),
                  style: t.labelLarge?.copyWith(color: s.onPrimaryContainer),
                ),
                const SizedBox(height: 4),
                BalanceText(
                  vm.myBalance,
                  style: t.displaySmall,
                  semanticLabel: vm.balanceLabel(loc),
                ),
                const SizedBox(height: 4),
                Text(
                  vm.balanceLabel(loc),
                  style: t.bodyMedium?.copyWith(color: s.onSurfaceVariant),
                ),
                const SizedBox(height: 16),
                Row(
                  children: [
                    Expanded(
                      child: FilledButton(
                        onPressed: () =>
                            context.push('/group/${vm.groupId}/balances'),
                        child: Text(loc.t('Balances')),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => _showMembers(context, vm),
                        child: Text(loc.t('Members')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          SectionTitle(loc.t('Expenses')),
          if (sections.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Text(
                loc.t('No expenses yet. Tap "Add expense" to log the first one.'),
                style: t.bodyLarge?.copyWith(color: s.onSurfaceVariant),
                textAlign: TextAlign.center,
              ),
            ),
          for (final section in sections) ...[
            const SizedBox(height: 12),
            Text(
              _dayLabel(loc, section.day),
              style: t.labelMedium?.copyWith(color: s.onSurfaceVariant),
            ),
            for (final row in section.rows) _ExpenseTile(row: row),
          ],
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => context.push('/group/${vm.groupId}/add'),
        icon: const Icon(Icons.add),
        label: Text(loc.t('Add expense')),
      ),
    );
  }

  void _showMembers(BuildContext context, GroupDetailViewModel vm) {
    final loc = context.locNow;
    final t = Theme.of(context).textTheme;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (sheetContext) => SafeArea(
        child: ListenableBuilder(
          listenable: vm,
          builder: (_, _) => SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(loc.t('Members'), style: t.titleLarge),
                const SizedBox(height: 8),
                for (final m in vm.members)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: Avatar(m.name),
                    title: Text(
                      m.id == vm.repo.currentUser.id
                          ? '${m.name} ${loc.t('(you)')}'
                          : m.name,
                    ),
                    trailing: BalanceText(vm.balances[m.id] ?? 0, signed: true),
                  ),
                if (vm.group.inviteCode != null)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(
                      loc.t('Invite code: {code}',
                          {'code': vm.group.inviteCode!}),
                      style: t.bodyMedium,
                    ),
                  ),
                const SizedBox(height: 8),
                TextButton.icon(
                  style: TextButton.styleFrom(
                    foregroundColor: Theme.of(context).colorScheme.error,
                  ),
                  onPressed: () {
                    Navigator.of(sheetContext).pop();
                    _leave(context, vm);
                  },
                  icon: const Icon(Icons.logout, size: 18),
                  label: Text(loc.t('Leave group')),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _leave(BuildContext context, GroupDetailViewModel vm) async {
    final loc = context.locNow;
    final balance = vm.myBalance;
    final name = vm.group.name;
    final code = vm.group.inviteCode;
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(balance == 0
            ? loc.t('Leave {name}?', {'name': name})
            : loc.t('You cannot leave yet')),
        content: Text(
          balance < 0
              ? loc.t(
                  'You still owe {amount}. Settle up on the Balances screen first.',
                  {'amount': loc.money(-balance)})
              : balance > 0
                  ? loc.t(
                      'You are still owed {amount}. Settle up on the Balances screen first.',
                      {'amount': loc.money(balance)})
                  : code == null
                      ? loc.t('The group disappears from your list.')
                      : loc.t(
                          'The group disappears from your list. You can join again with the invite code {code}.',
                          {'code': code}),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(balance == 0 ? loc.t('Cancel') : loc.t('OK')),
          ),
          if (balance == 0)
            FilledButton(
              onPressed: () => Navigator.of(ctx).pop(true),
              child: Text(loc.t('Leave')),
            ),
        ],
      ),
    );
    if (confirmed != true) return;
    try {
      await vm.leaveGroup();
    } on GroupException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.msg.of(loc))));
      return;
    }
    router.go('/groups');
    messenger.showSnackBar(
        SnackBar(content: Text(loc.t('You left {name}', {'name': name}))));
  }
}

class _ExpenseTile extends StatelessWidget {
  const _ExpenseTile({required this.row});
  final ExpenseRow row;

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    final e = row.expense;
    final payerLabel = row.payerLabel.of(loc);
    final (shareText, shareColor) = switch (row.shareKind) {
      ShareKind.lent => (
          loc.t('you lent {amount}', {'amount': loc.money(row.shareMinor)}),
          s.primary
        ),
      ShareKind.owe => (
          loc.t('you owe {amount}', {'amount': loc.money(row.shareMinor)}),
          s.tertiary
        ),
      ShareKind.none => (loc.t('not involved'), s.onSurfaceVariant),
    };
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Semantics(
        label:
            '${e.title}, ${loc.money(e.amountMinor)}, $payerLabel, $shareText',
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
                    payerLabel,
                    style: t.bodyMedium?.copyWith(color: s.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Text(loc.money(e.amountMinor), style: t.titleMedium),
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
