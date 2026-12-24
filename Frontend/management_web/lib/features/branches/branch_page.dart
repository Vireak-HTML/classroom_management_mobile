import 'package:material_ui/material_ui.dart';

import '../../core/access.dart';
import '../../core/api/api_service.dart';
import '../../core/json.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/page.dart';
import '../../widgets/pill.dart';
import '../../widgets/tabs.dart';
import 'branches_api.dart';

/// The pages about one branch: they share the title and the tabs, and each loads its own part.
mixin BranchScreen<T extends StatefulWidget> on ApiScreen<T> {
  /// Names seen before, so the title does not change to "Branch" while a tab loads.
  static final _names = <int, String>{};

  int get branchId;

  Map<String, dynamic> branch = {};

  String get branchName => textOr(branch['name'], _names[branchId] ?? 'Branch');

  /// Requests what only this tab needs, like [fetch].
  Future<VoidCallback> fetchTab() async => () {};

  @override
  Future<VoidCallback> fetch() async {
    final results = await Future.wait<Object>([ApiService.instance.getBranch(branchId), fetchTab()]);
    return () {
      branch = asMap(results[0]);
      _names[branchId] = textOr(branch['name'], 'Branch');
      (results[1] as VoidCallback)();
    };
  }

  /// [tab] is the last part of the address, or empty for the overview.
  Widget branchPage({required String tab, required Widget Function() child}) {
    final base = '/director/branches/$branchId';
    return AppPage(
      title: branchName,
      parents: const [(label: 'Branches', path: '/director/branches')],
      actions: [if (branch.isNotEmpty) StatusPill(branch['status'] as String?)],
      tabs: AppTabs(
        current: '$base$tab',
        tabs: [
          for (final (label, end) in const [
            ('Overview', ''),
            ('Teachers', '/teachers'),
            ('Students', '/students'),
            ('Finance', '/finance'),
            ('Permissions', '/permissions'),
          ])
            if (ApiService.instance.canOpen('$base$end')) (label: label, path: '$base$end'),
        ],
      ),
      child: content(child),
    );
  }
}
