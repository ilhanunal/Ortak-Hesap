import '../../../core/view_model.dart';
import '../../../data/models/models.dart';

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
  String? get syncError => repo.syncError;
  Future<void> loadDemoData() => repo.resetDemoData();

  List<GroupTile> get tiles => [
        for (final g in repo.groups) GroupTile(g, repo.myBalanceOf(g.id)),
      ];

  int get overallMinor => tiles.fold(0, (sum, t) => sum + t.balanceMinor);

  String get overallLabel {
    final n = tiles.length;
    final groups = n == 1 ? '1 group' : '$n groups';
    if (overallMinor > 0) return 'You are owed across $groups';
    if (overallMinor < 0) return 'You owe across $groups';
    return 'You are all settled up';
  }
}
