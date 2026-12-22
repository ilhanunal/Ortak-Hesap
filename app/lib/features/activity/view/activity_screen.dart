import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/app_repository.dart';
import '../../../l10n/loc.dart';
import '../../../ui/widgets.dart';
import '../viewmodel/activity_view_model.dart';

/// S8: activity feed with filter chips.
class ActivityScreen extends StatelessWidget {
  const ActivityScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) => ActivityViewModel(c.read<AppRepository>()),
        child: const _ActivityView(),
      );
}

String _dayLabel(Loc loc, DateTime d) {
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return loc.t('Today');
  if (diff == 1) return loc.t('Yesterday');
  return loc.date(day, 'd MMMM');
}

class _ActivityView extends StatelessWidget {
  const _ActivityView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<ActivityViewModel>();
    final loc = context.loc;
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    final labels = {
      ActivityFilter.all: loc.t('All'),
      ActivityFilter.expenses: loc.t('Expenses'),
      ActivityFilter.settlements: loc.t('Settlements'),
    };
    final items = vm.items;

    final children = <Widget>[];
    String? lastDay;
    for (final item in items) {
      final label = _dayLabel(loc, item.date);
      if (label != lastDay) {
        children.add(Padding(
          padding: const EdgeInsets.only(top: 12, bottom: 4),
          child: Text(label,
              style: t.labelMedium?.copyWith(color: s.onSurfaceVariant)),
        ));
        lastDay = label;
      }
      children.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            Avatar(vm.nameOf(item.actorId), size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(item.text(loc), style: t.titleSmall),
                  Text(
                    '${item.groupName} · ${loc.date(item.date, 'HH:mm')}',
                    style: t.bodyMedium?.copyWith(color: s.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            if (item.amountMinor != null)
              Text(
                item.incoming
                    ? '+ ${loc.money(item.amountMinor!)}'
                    : loc.money(item.amountMinor!),
                style: t.titleMedium
                    ?.copyWith(color: item.incoming ? s.primary : s.onSurface),
              ),
          ],
        ),
      ));
    }

    return Scaffold(
      appBar: AppBar(
        title: Text(loc.t('Activity')),
        titleTextStyle: t.headlineSmall?.copyWith(color: s.onSurface),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Wrap(
            spacing: 8,
            children: [
              for (final e in labels.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: vm.filter == e.key,
                  onSelected: (_) => vm.setFilter(e.key),
                ),
            ],
          ),
          if (items.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 48),
              child: Text(loc.t('Nothing here yet.'),
                  textAlign: TextAlign.center,
                  style: t.bodyLarge?.copyWith(color: s.onSurfaceVariant)),
            ),
          ...children,
        ],
      ),
    );
  }
}
