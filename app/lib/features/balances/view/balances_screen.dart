import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../data/models/models.dart';
import '../../../data/repositories/app_repository.dart';
import '../../../l10n/loc.dart';
import '../../../ui/widgets.dart';
import '../viewmodel/balances_view_model.dart';

/// S7 balances and settle up, S7b confirm dialog, S7c "all settled" state.
class BalancesScreen extends StatelessWidget {
  const BalancesScreen({super.key, required this.groupId});
  final String groupId;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) => BalancesViewModel(c.read<AppRepository>(), groupId),
        child: const _BalancesView(),
      );
}

class _BalancesView extends StatelessWidget {
  const _BalancesView();

  Future<void> _confirm(
      BuildContext context, BalancesViewModel vm, Payment p) async {
    final loc = context.locNow;
    final messenger = ScaffoldMessenger.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        icon: Icon(Icons.check_circle, color: Theme.of(ctx).colorScheme.primary),
        title: Text(loc.t('Mark as paid?')),
        content: Text(vm.confirmText(p, loc)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(loc.t('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(loc.t('Confirm')),
          ),
        ],
      ),
    );
    if (ok == true) {
      await vm.markPaid(p);
      messenger
          .showSnackBar(SnackBar(content: Text(loc.t('Payment recorded'))));
    }
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<BalancesViewModel>();
    final loc = context.loc;
    return Scaffold(
      appBar: AppBar(title: Text(loc.t('Balances'))),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: vm.isSettled
            ? StateView(
                key: const ValueKey('settled'),
                icon: Icons.check,
                title: loc.t('All settled up'),
                message: loc.t(
                    'Nobody owes anything in {name}. New expenses will show up here.',
                    {'name': vm.group.name}),
                actions: [
                  SizedBox(
                    width: double.infinity,
                    height: 48,
                    child: FilledButton.tonal(
                      onPressed: () => context.pop(),
                      child: Text(loc.t('Back to group')),
                    ),
                  ),
                  TextButton(
                    onPressed: () => context.go('/activity'),
                    child: Text(loc.t('View activity')),
                  ),
                ],
              )
            : _OpenDebts(key: const ValueKey('open'), vm: vm, onMark: _confirm),
      ),
    );
  }
}

class _OpenDebts extends StatelessWidget {
  const _OpenDebts({super.key, required this.vm, required this.onMark});

  final BalancesViewModel vm;
  final Future<void> Function(BuildContext, BalancesViewModel, Payment) onMark;

  @override
  Widget build(BuildContext context) {
    final loc = context.loc;
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        SummaryCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(vm.summaryLabel(loc),
                  style: t.labelLarge?.copyWith(color: s.onPrimaryContainer)),
              const SizedBox(height: 4),
              BalanceText(vm.myBalance, style: t.displaySmall),
              const SizedBox(height: 4),
              Text(vm.paymentsLabel(loc),
                  style: t.bodyMedium?.copyWith(color: s.onSurfaceVariant)),
            ],
          ),
        ),
        const SizedBox(height: 16),
        SectionTitle(loc.t('Suggested payments')),
        const SizedBox(height: 8),
        for (final p in vm.payments) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Avatar(vm.repo.memberById(p.from).name),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(vm.describe(p, loc), style: t.titleMedium),
                        Text(loc.money(p.amountMinor),
                            style: t.titleSmall?.copyWith(color: s.tertiary)),
                      ],
                    ),
                  ),
                  FilledButton.tonal(
                    onPressed: () => onMark(context, vm, p),
                    child: Text(loc.t('Mark as paid')),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        const SizedBox(height: 8),
        SectionTitle(loc.t('Member balances')),
        for (final m in vm.members)
          ListTile(
            contentPadding: EdgeInsets.zero,
            leading: Avatar(m.name, size: 36),
            title: Text(m.id == vm.meId ? loc.t('You') : m.name),
            trailing: BalanceText(vm.balances[m.id] ?? 0,
                signed: true, style: t.titleMedium),
          ),
      ],
    );
  }
}
