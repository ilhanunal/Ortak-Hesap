import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../../data/models/models.dart';
import '../../../data/repositories/app_repository.dart';
import '../../../l10n/loc.dart';
import '../../../ui/widgets.dart';
import '../viewmodel/create_group_view_model.dart';

/// S3: create a group, then invite people by link or QR code.
class CreateGroupScreen extends StatelessWidget {
  const CreateGroupScreen({super.key});

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) => CreateGroupViewModel(c.read<AppRepository>()),
        child: const _CreateGroupView(),
      );
}

class _CreateGroupView extends StatelessWidget {
  const _CreateGroupView();

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<CreateGroupViewModel>();
    final loc = context.loc;
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    final labels = {
      GroupType.home: loc.t('Home'),
      GroupType.trip: loc.t('Trip'),
      GroupType.other: loc.t('Other'),
    };
    return Scaffold(
      appBar: AppBar(title: Text(loc.t('Create group'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          TextField(
            onChanged: vm.setName,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: loc.t('Group name'),
              errorText: vm.nameError?.of(loc),
            ),
          ),
          const SizedBox(height: 16),
          Text(loc.t('Type'),
              style: t.labelLarge?.copyWith(color: s.onSurfaceVariant)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            children: [
              for (final e in labels.entries)
                ChoiceChip(
                  label: Text(e.value),
                  selected: vm.type == e.key,
                  onSelected: (_) => vm.setType(e.key),
                ),
            ],
          ),
          const SizedBox(height: 16),
          Text(loc.t('Members'),
              style: t.labelLarge?.copyWith(color: s.onSurfaceVariant)),
          const SizedBox(height: 8),
          Row(
            children: [
              Avatar(vm.me.name, filled: true),
              const SizedBox(width: 12),
              Expanded(
                  child: Text('${vm.me.name} ${loc.t('(you)')}',
                      style: t.bodyLarge)),
              Chip(
                  label: Text(loc.t('Admin')),
                  visualDensity: VisualDensity.compact),
            ],
          ),
          const SizedBox(height: 16),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(loc.t('Invite friends'), style: t.titleMedium),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Container(
                        color: Colors.white,
                        padding: const EdgeInsets.all(6),
                        child: QrImageView(
                          data: vm.inviteLink,
                          size: 104,
                          semanticsLabel:
                              loc.t('QR code for invite {code}', {'code': vm.inviteCode}),
                        ),
                      ),
                      const SizedBox(width: 16),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                                loc.t('Share this link or code to add flatmates.'),
                                style: t.bodyMedium
                                    ?.copyWith(color: s.onSurfaceVariant)),
                            const SizedBox(height: 8),
                            Text(loc.t('Code: {code}', {'code': vm.inviteCode}),
                                style: t.titleMedium),
                            Text(vm.inviteLink, style: t.bodySmall),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton.tonalIcon(
                      onPressed: () async {
                        final messenger = ScaffoldMessenger.of(context);
                        await Clipboard.setData(
                            ClipboardData(text: vm.inviteLink));
                        messenger.showSnackBar(SnackBar(
                            content: Text(loc.t('Invite link copied'))));
                      },
                      icon: const Icon(Icons.link),
                      label: Text(loc.t('Copy invite link')),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: vm.saving
                  ? null
                  : () async {
                      final g = await vm.create();
                      if (g != null && context.mounted) {
                        context.pushReplacement('/group/${g.id}');
                      }
                    },
              child: Text(loc.t('Create group')),
            ),
          ),
        ],
      ),
    );
  }
}
