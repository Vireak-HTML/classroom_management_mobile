import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/format.dart';
import '../../core/json.dart';
import '../../core/theme.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/card.dart';
import '../../widgets/chips.dart';
import '../../widgets/layout.dart';
import '../../widgets/page.dart';
import '../../widgets/pill.dart';
import '../../widgets/rows.dart';
import '../../widgets/states.dart';
import 'search_api.dart';
import 'search_field.dart';

class SearchScreen extends StatefulWidget {
  final String query;

  const SearchScreen({super.key, required this.query});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> with ApiScreen {
  static const _kinds = ['Students', 'Teachers', 'Classes'];

  /// What was found, by kind.
  Map<String, List<Map<String, dynamic>>> _found = {};
  String? _only;

  @override
  void didUpdateWidget(SearchScreen old) {
    super.didUpdateWidget(old);
    if (old.query != widget.query) load();
  }

  @override
  Future<VoidCallback> fetch() async {
    if (widget.query.isEmpty) return () => _found = {};
    final results = await ApiService.instance.search(widget.query);
    return () => _found = {for (final kind in _kinds) kind: asMaps(results[kind.toLowerCase()])};
  }

  @override
  Widget build(BuildContext context) {
    final total = _found.values.fold(0, (sum, list) => sum + list.length);
    return AppPage(
      title: 'Search results',
      subtitle: ready && widget.query.isNotEmpty ? '${plural(total, 'match', 'matches')} for "${widget.query}"' : null,
      child: AppStack(
        children: [
          if (MediaQuery.sizeOf(context).width < AppLayout.compact)
            SearchField(query: widget.query, autofocus: widget.query.isEmpty),
          content(() {
            if (widget.query.isEmpty) {
              return const AppEmpty(
                icon: Icons.search_rounded,
                title: 'Search your school',
                message: 'Type a name, email, or subject in the search field.',
              );
            }
            if (total == 0) {
              return AppEmpty(
                icon: Icons.search_off_rounded,
                title: 'No results for "${widget.query}"',
                message: 'Check the spelling, or try a shorter word.',
              );
            }
            return AppStack(
              children: [
                AppChips<String?>(
                  options: [
                    (value: null, label: 'All ($total)'),
                    for (final kind in _kinds) (value: kind, label: '$kind (${_found[kind]!.length})'),
                  ],
                  selected: _only,
                  onSelected: (kind) => setState(() => _only = kind),
                ),
                for (final kind in _kinds)
                  if ((_only == null && _found[kind]!.isNotEmpty) || _only == kind)
                    AppSection(
                      title: kind,
                      child: AppList(
                        empty: 'No ${kind.toLowerCase()} found.',
                        children: [for (final item in _found[kind]!) _row(kind, item)],
                      ),
                    ),
              ],
            );
          }),
        ],
      ),
    );
  }

  Widget _row(String kind, Map<String, dynamic> item) {
    final (badge, details, path) = switch (kind) {
      'Students' => ('Student', [item['email'], item['grade_level']], '/director/students/${item['id']}'),
      'Teachers' => ('Teacher', [item['email'], item['subject']], '/director/staff/${item['id']}'),
      _ => ('Class', [item['subject'], relationName(item['teacher'], 'Unassigned')], null),
    };
    return AppListRow(
      leading: Initials(textOr(item['name']), size: 36),
      title: textOr(item['name']),
      subtitle: details.nonNulls.join(' · '),
      trailing: AppPill(badge),
      onTap: path == null ? null : () => context.go(path),
    );
  }
}
