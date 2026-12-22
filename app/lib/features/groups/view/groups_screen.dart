import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/app_repository.dart';
import '../../../l10n/loc.dart';
import '../../../ui/widgets.dart';
import '../viewmodel/groups_view_model.dart';

/// S2 "My Groups" (home) and S2b (empty state).
class GroupsScreen extends StatelessWidget {
  const GroupsScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) => GroupsViewModel(c.read<AppRepository>()),
        child: const _GroupsView(),
      );
}

class _GroupsView extends StatelessWidget {
  const _GroupsView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<GroupsViewModel>();
    final loc = context.loc;
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(
        title: Text(loc.t('My Groups')),
        titleTextStyle: t.headlineSmall?.copyWith(color: s.onSurface),
        actions: [
          TextButton(
            onPressed: () => context.push('/group/join'),
            child: Text(loc.t('Join')),
          ),
          IconButton(
            tooltip: loc.t('Profile'),
            onPressed: () => context.go('/profile'),
            icon: Avatar(vm.me.name, size: 36),
          ),
        ],
      ),
      body: vm.isLoading
          ? const Center(child: CircularProgressIndicator())
          : vm.hasGroups
          ? ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 96),
              children: [
                if (vm.syncError != null) ...[
                  Row(
                    children: [
                      Icon(Icons.sync_problem, color: s.error),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(vm.syncError!.of(loc),
                            style: t.bodyMedium?.copyWith(color: s.error)),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                ],
                SummaryCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(loc.t('Overall balance'),
                          style: t.labelLarge
                              ?.copyWith(color: s.onPrimaryContainer)),
                      const SizedBox(height: 4),
                      BalanceText(vm.overallMinor,
                          style: t.displaySmall,
                          semanticLabel: vm.overallLabel(loc)),
                      const SizedBox(height: 4),
                      Text(vm.overallLabel(loc),
                          style: t.bodyMedium
                              ?.copyWith(color: s.onSurfaceVariant)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                SectionTitle(loc.t('Your groups')),
                const SizedBox(height: 8),
                for (final tile in vm.tiles) ...[
                  _GroupCard(tile: tile),
                  const SizedBox(height: 12),
                ],
              ],
            )
          : StateView(
              icon: Icons.group,
              title: loc.t('No groups yet'),
              message: loc.t(
                  'Create a group for your flat or trip, or join one with a code.'),
              actions: [
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: FilledButton(
                    onPressed: () => context.push('/group/new'),
                    child: Text(loc.t('Create a group')),
                  ),
                ),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: OutlinedButton(
                    onPressed: () => context.push('/group/join'),
                    child: Text(loc.t('Join with a code')),
                  ),
                ),
                if (vm.isCloud)
                  TextButton(
                    onPressed: vm.loadDemoData,
                    child: Text(loc.t('Load demo data')),
                  ),
              ],
            ),
      floatingActionButton: vm.hasGroups
          ? FloatingActionButton.extended(
              onPressed: () => context.push('/group/new'),
              icon: const Icon(Icons.add),
              label: Text(loc.t('New group')),
            )
          : null,
    );
  }
}

class _GroupCard extends StatelessWidget {
  const _GroupCard({required this.tile});
  final GroupTile tile;

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    final loc = context.loc;
    final b = tile.balanceMinor;
    final label = b > 0
        ? loc.t("you're owed")
        : (b < 0 ? loc.t('you owe') : loc.t('settled up'));
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: () => context.push('/group/${tile.group.id}'),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: s.primaryContainer,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(groupIcon(tile.group.type), color: s.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(tile.group.name, style: t.titleMedium),
                    Text(loc.t('{n} members', {'n': tile.memberCount}),
                        style: t.bodyMedium
                            ?.copyWith(color: s.onSurfaceVariant)),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  BalanceText(
                    b,
                    style: t.titleMedium,
                    semanticLabel: b == 0
                        ? '${tile.group.name}: $label'
                        : '${tile.group.name}: $label ${loc.money(b.abs())}',
                  ),
                  Text(label,
                      style: t.labelSmall?.copyWith(color: s.onSurfaceVariant)),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
