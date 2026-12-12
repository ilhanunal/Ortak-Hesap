import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../core/money.dart';
import '../../../data/models/models.dart';
import '../../../data/repositories/app_repository.dart';
import '../../../ui/widgets.dart';
import '../viewmodel/add_expense_view_model.dart';
import 'custom_split_sheet.dart';

/// S6: add an expense to a group.
class AddExpenseScreen extends StatelessWidget {
  const AddExpenseScreen({super.key, required this.groupId});
  final String groupId;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) => AddExpenseViewModel(c.read<AppRepository>(), groupId),
        child: const _AddExpenseView(),
      );
}

class _AddExpenseView extends StatelessWidget {
  const _AddExpenseView();

  Future<void> _save(BuildContext context, AddExpenseViewModel vm) async {
    final messenger = ScaffoldMessenger.of(context);
    final router = GoRouter.of(context);
    final ok = await vm.save();
    if (ok) {
      router.pop();
      messenger.showSnackBar(const SnackBar(content: Text('Expense added')));
    }
  }

  Future<bool> _confirmDiscard(BuildContext context, AddExpenseViewModel vm) async {
    final dirty = vm.amountText.isNotEmpty || vm.title.isNotEmpty;
    if (!dirty) return true;
    final discard = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Discard this expense?'),
        content: const Text('What you typed will be lost.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Keep editing'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Discard'),
          ),
        ],
      ),
    );
    return discard ?? false;
  }

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<AddExpenseViewModel>();
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    final shares = vm.shares;
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        final router = GoRouter.of(context);
        if (await _confirmDiscard(context, vm)) router.pop();
      },
      child: Scaffold(
        appBar: AppBar(
          leading: IconButton(
            tooltip: 'Close',
            icon: const Icon(Icons.close),
            onPressed: () async {
              final router = GoRouter.of(context);
              if (await _confirmDiscard(context, vm)) router.pop();
            },
          ),
          title: const Text('Add expense'),
          actions: [
            TextButton(
              onPressed: vm.saving ? null : () => _save(context, vm),
              child: const Text('Save'),
            ),
          ],
        ),
        body: ListView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: s.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text('Amount',
                      style: t.labelMedium
                          ?.copyWith(color: s.onPrimaryContainer)),
                  TextField(
                    autofocus: true,
                    textAlign: TextAlign.center,
                    keyboardType:
                        const TextInputType.numberWithOptions(decimal: true),
                    inputFormatters: [
                      FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                    ],
                    style: t.displaySmall
                        ?.copyWith(color: s.onPrimaryContainer),
                    decoration: InputDecoration(
                      hintText: '0,00',
                      prefixText: '₺ ',
                      border: InputBorder.none,
                      errorText: vm.amountError,
                    ),
                    onChanged: vm.setAmount,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                labelText: 'Description',
                errorText: vm.titleError,
              ),
              onChanged: vm.setTitle,
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              initialValue: vm.payerId,
              decoration: const InputDecoration(labelText: 'Paid by'),
              items: [
                for (final m in vm.members)
                  DropdownMenuItem(
                    value: m.id,
                    child: Text(
                        m.id == vm.repo.currentUser.id ? 'You' : m.name),
                  ),
              ],
              onChanged: (v) {
                if (v != null) vm.setPayer(v);
              },
            ),
            const SizedBox(height: 16),
            const SectionTitle('Split'),
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: SegmentedButton<SplitType>(
                showSelectedIcon: true,
                segments: const [
                  ButtonSegment(value: SplitType.equal, label: Text('Equally')),
                  ButtonSegment(value: SplitType.custom, label: Text('Custom')),
                ],
                selected: {vm.splitType},
                onSelectionChanged: (sel) async {
                  if (sel.first == SplitType.equal) {
                    vm.useEqualSplit();
                  } else {
                    await showCustomSplitSheet(context, vm);
                  }
                },
              ),
            ),
            const SizedBox(height: 8),
            for (final m in vm.members)
              _ShareRow(
                member: m,
                isYou: m.id == vm.repo.currentUser.id,
                included: vm.splitType == SplitType.custom
                    ? (shares[m.id] ?? 0) > 0
                    : vm.isParticipant(m.id),
                amount: shares[m.id],
                editable: vm.splitType == SplitType.equal,
                onToggle: () => vm.toggleParticipant(m.id),
              ),
            if (vm.splitType == SplitType.custom)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: () => showCustomSplitSheet(context, vm),
                  icon: const Icon(Icons.edit, size: 18),
                  label: const Text('Edit custom amounts'),
                ),
              ),
            if (vm.splitError != null)
              Padding(
                padding: const EdgeInsets.only(top: 8),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, size: 18, color: s.error),
                    const SizedBox(width: 8),
                    Text(vm.splitError!,
                        style: t.bodyMedium?.copyWith(color: s.error)),
                  ],
                ),
              ),
            const SizedBox(height: 24),
            SizedBox(
              height: 48,
              child: FilledButton(
                onPressed: vm.saving ? null : () => _save(context, vm),
                child: const Text('Save expense'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ShareRow extends StatelessWidget {
  const _ShareRow({
    required this.member,
    required this.isYou,
    required this.included,
    required this.amount,
    required this.editable,
    required this.onToggle,
  });

  final Member member;
  final bool isYou;
  final bool included;
  final int? amount;
  final bool editable;
  final VoidCallback onToggle;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    return InkWell(
      onTap: editable ? onToggle : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Opacity(opacity: included ? 1 : 0.4, child: Avatar(member.name, size: 32)),
            const SizedBox(width: 12),
            Expanded(
              child: Text(isYou ? 'You' : member.name,
                  style: t.bodyLarge?.copyWith(
                      color: included ? s.onSurface : s.onSurfaceVariant)),
            ),
            Text(included ? formatTry(amount ?? 0) : '—',
                style: t.titleMedium),
            const SizedBox(width: 8),
            Icon(
              included ? Icons.check_circle : Icons.circle_outlined,
              size: 20,
              color: included ? s.primary : s.outline,
              semanticLabel: included ? 'Included' : 'Not included',
            ),
          ],
        ),
      ),
    );
  }
}
