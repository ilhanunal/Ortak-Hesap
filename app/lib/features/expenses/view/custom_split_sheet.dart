import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../../ui/widgets.dart';
import '../viewmodel/add_expense_view_model.dart';

/// S6b: bottom sheet to type a custom amount per member.
/// "Apply" stays disabled until the amounts add up to the total (decision D4).
Future<void> showCustomSplitSheet(
  BuildContext context,
  AddExpenseViewModel vm,
) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (_) => _CustomSplitSheet(vm: vm),
  );
}

class _CustomSplitSheet extends StatefulWidget {
  const _CustomSplitSheet({required this.vm});
  final AddExpenseViewModel vm;

  @override
  State<_CustomSplitSheet> createState() => _CustomSplitSheetState();
}

class _CustomSplitSheetState extends State<_CustomSplitSheet> {
  late final Map<String, TextEditingController> _controllers;
  late final int _total;

  @override
  void initState() {
    super.initState();
    _total = widget.vm.amountMinor ?? 0;
    final start = widget.vm.customStart;
    _controllers = {
      for (final m in widget.vm.members)
        m.id: TextEditingController(
            text: widget.vm.loc.plainShown(start[m.id] ?? 0)),
    };
  }

  @override
  void dispose() {
    for (final c in _controllers.values) {
      c.dispose();
    }
    super.dispose();
  }

  Map<String, int> get _values => {
        for (final e in _controllers.entries)
          e.key: widget.vm.loc.parse(e.value.text) ?? 0,
      };

  int get _assigned => _values.values.fold(0, (a, b) => a + b);
  int get _remaining => _total - _assigned;

  @override
  Widget build(BuildContext context) {
    final loc = widget.vm.loc;
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    final remaining = _remaining;
    final ok = remaining == 0 && _total > 0;
    return Padding(
      padding: EdgeInsets.fromLTRB(
          16, 0, 16, MediaQuery.of(context).viewInsets.bottom + 16),
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(child: Text(loc.t('Custom split'), style: t.titleLarge)),
                Text(loc.moneyShown(_total), style: t.titleMedium),
              ],
            ),
            const SizedBox(height: 12),
            for (final m in widget.vm.members)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Avatar(m.name, size: 32),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                          m.id == widget.vm.repo.currentUser.id
                              ? loc.t('You')
                              : m.name,
                          style: t.bodyLarge),
                    ),
                    SizedBox(
                      width: 120,
                      child: TextField(
                        controller: _controllers[m.id],
                        textAlign: TextAlign.right,
                        keyboardType: const TextInputType.numberWithOptions(
                            decimal: true),
                        inputFormatters: [
                          FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]')),
                        ],
                        decoration: InputDecoration(
                          prefixText: '${loc.symbol} ',
                          isDense: true,
                        ),
                        onChanged: (_) => setState(() {}),
                      ),
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 12),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: ok ? s.primaryContainer : s.tertiaryContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(ok ? Icons.check_circle : Icons.south_west,
                      size: 18,
                      color: ok ? s.primary : s.tertiary),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      ok
                          ? loc.t('All {total} assigned',
                              {'total': loc.moneyShown(_total)})
                          : remaining > 0
                              ? loc.t(
                                  '{amount} left to assign ({assigned} of {total})',
                                  {
                                    'amount': loc.moneyShown(remaining),
                                    'assigned': loc.moneyShown(_assigned),
                                    'total': loc.moneyShown(_total),
                                  })
                              : loc.t('{amount} over the total',
                                  {'amount': loc.moneyShown(-remaining)}),
                      style: t.labelLarge?.copyWith(
                          color: ok ? s.onPrimaryContainer : s.tertiary),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: () => Navigator.of(context).pop(),
                    child: Text(loc.t('Cancel')),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FilledButton(
                    onPressed: ok
                        ? () {
                            widget.vm.applyCustom(_values);
                            Navigator.of(context).pop();
                          }
                        : null,
                    child: Text(loc.t('Apply')),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
