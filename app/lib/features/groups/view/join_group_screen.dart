import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../../../data/repositories/app_repository.dart';
import '../../../l10n/loc.dart';
import '../viewmodel/join_group_view_model.dart';

/// S4: enter an invite code and join the group.
class JoinGroupScreen extends StatelessWidget {
  const JoinGroupScreen({super.key, this.initialCode});

  /// Pre-filled code when the screen is opened from an invite link.
  final String? initialCode;

  @override
  Widget build(BuildContext context) => ChangeNotifierProvider(
        create: (c) {
          final vm = JoinGroupViewModel(c.read<AppRepository>());
          if (initialCode != null) vm.setCode(initialCode!);
          return vm;
        },
        child: _JoinGroupView(initialCode: initialCode),
      );
}

class _JoinGroupView extends StatelessWidget {
  const _JoinGroupView({this.initialCode});
  final String? initialCode;

  @override
  Widget build(BuildContext context) {
    final vm = context.watch<JoinGroupViewModel>();
    final loc = context.loc;
    final t = Theme.of(context).textTheme;
    final s = Theme.of(context).colorScheme;
    final preview = vm.preview;
    return Scaffold(
      appBar: AppBar(title: Text(loc.t('Join group'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(loc.t('Enter invite code'), style: t.titleLarge),
          const SizedBox(height: 8),
          Text(loc.t('Ask a flatmate for the 4-character code on their invite screen.'),
              style: t.bodyMedium?.copyWith(color: s.onSurfaceVariant)),
          const SizedBox(height: 16),
          TextFormField(
            initialValue: initialCode?.toUpperCase(),
            autofocus: true,
            textAlign: TextAlign.center,
            textCapitalization: TextCapitalization.characters,
            maxLength: JoinGroupViewModel.codeLength,
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp('[A-Za-z0-9]')),
            ],
            style: t.headlineMedium?.copyWith(letterSpacing: 12),
            decoration: InputDecoration(
              hintText: 'K7P2',
              counterText: '',
              errorText: vm.error?.of(loc),
            ),
            onChanged: vm.setCode,
          ),
          const SizedBox(height: 8),
          if (vm.looking) const LinearProgressIndicator(),
          if (preview != null)
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: s.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Row(
                children: [
                  Icon(Icons.check_circle, color: s.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(loc.t('Group found'),
                            style: t.titleMedium
                                ?.copyWith(color: s.onPrimaryContainer)),
                        Text(
                          preview.memberCount == null
                              ? preview.name
                              : '${preview.name} · ${loc.t('{n} members', {'n': preview.memberCount!})}',
                          style: t.bodyMedium
                              ?.copyWith(color: s.onPrimaryContainer),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 24),
          SizedBox(
            height: 48,
            child: FilledButton(
              onPressed: preview == null || vm.joining
                  ? null
                  : () async {
                      final g = await vm.join();
                      if (g != null && context.mounted) {
                        context.pushReplacement('/group/${g.id}');
                      }
                    },
              child: Text(vm.alreadyMember ? loc.t('Open group') : loc.t('Join group')),
            ),
          ),
        ],
      ),
    );
  }
}
