import 'package:flutter/foundation.dart';

import '../data/repositories/app_repository.dart';

/// Base class for ViewModels: it listens to the repository and tells the View
/// to rebuild whenever the data changes (MVVM, architecture PDF section 1).
abstract class RepoViewModel extends ChangeNotifier {
  RepoViewModel(this.repo) {
    repo.addListener(_onRepositoryChanged);
  }

  final AppRepository repo;

  void _onRepositoryChanged() => notifyListeners();

  @override
  void dispose() {
    repo.removeListener(_onRepositoryChanged);
    super.dispose();
  }
}
