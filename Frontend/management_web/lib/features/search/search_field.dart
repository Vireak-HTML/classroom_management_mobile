import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';

/// Searches the whole school. It sits in the top bar, and on the search page of a phone.
class SearchField extends StatefulWidget {
  final String query;
  final bool autofocus;

  const SearchField({super.key, required this.query, this.autofocus = false});

  @override
  State<SearchField> createState() => _SearchFieldState();
}

class _SearchFieldState extends State<SearchField> {
  late final _text = TextEditingController(text: widget.query);

  @override
  void didUpdateWidget(SearchField old) {
    super.didUpdateWidget(old);
    if (old.query != widget.query) _text.text = widget.query;
  }

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _search(String text) {
    if (text.trim().isEmpty) return;
    context.go(Uri(path: '/director/search', queryParameters: {'q': text.trim()}).toString());
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Search students, teachers and classes',
        child: TextField(
          controller: _text,
          autofocus: widget.autofocus,
          textInputAction: TextInputAction.search,
          onSubmitted: _search,
          style: AppText.body,
          decoration: const InputDecoration(
            hintText: 'Search students, teachers, classes',
            prefixIcon: Icon(Icons.search_rounded, size: 20),
            prefixIconConstraints: BoxConstraints(minWidth: 42, minHeight: 40),
            contentPadding: EdgeInsets.symmetric(vertical: 11),
          ),
        ),
      );
}
