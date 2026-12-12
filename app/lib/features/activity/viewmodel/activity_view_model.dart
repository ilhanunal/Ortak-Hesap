import '../../../core/view_model.dart';
import '../../../data/repositories/app_repository.dart';

enum ActivityFilter { all, expenses, settlements }

/// S8: chronological feed of expenses and settlements across all groups.
class ActivityViewModel extends RepoViewModel {
  ActivityViewModel(super.repo);

  ActivityFilter filter = ActivityFilter.all;

  void setFilter(ActivityFilter f) {
    filter = f;
    notifyListeners();
  }

  List<ActivityItem> get items => [
        for (final i in repo.activity)
          if (filter == ActivityFilter.all ||
              (filter == ActivityFilter.expenses &&
                  i.kind == ActivityKind.expense) ||
              (filter == ActivityFilter.settlements &&
                  i.kind == ActivityKind.settlement))
            i,
      ];

  String nameOf(String id) => repo.memberById(id).name;
}
