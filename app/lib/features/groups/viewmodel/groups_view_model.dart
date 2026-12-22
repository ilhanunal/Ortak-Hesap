import '../../../core/view_model.dart';
import '../../../data/models/models.dart';
import '../../../l10n/loc.dart';

class GroupTile {
  const GroupTile(this.group, this.balanceMinor);
  final Group group;
  final int balanceMinor;
  int get memberCount => group.memberIds.length;
}

/// S2 / S2b: the user's groups with their balance in each (decision D2).
class GroupsViewModel extends RepoViewModel {
  GroupsViewModel(super.repo);

  Member get me => repo.currentUser;
  bool get hasGroups => repo.groups.isNotEmpty;
  bool get isLoading => repo.isLoading;
  bool get isCloud => repo.isCloud;
  Msg? get syncError => repo.syncError;
  Future<void> loadDemoData() => repo.resetDemoData();

  List<GroupTile> get tiles => [
        for (final g in repo.groups) GroupTile(g, repo.myBalanceOf(g.id)),
      ];

  int get overallMinor => tiles.fold(0, (sum, t) => sum + t.balanceMinor);

  String overallLabel(Loc l) {
    final n = tiles.length;
    if (overallMinor == 0) return l.t('You are all settled up');
    final groups = n == 1 ? l.t('1 group') : l.t('{n} groups', {'n': n});
    return overallMinor > 0
        ? l.t('You are owed across {groups}', {'groups': groups})
        : l.t('You owe across {groups}', {'groups': groups});
  }
}
