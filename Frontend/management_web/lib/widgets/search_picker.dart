import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import 'fields.dart';
import 'form.dart';

typedef PickerItem<V> = ({V value, String label, String note});

/// Finds one of many, such as a student, by typing a part of the name.
class AppSearchPicker<V extends Object> extends StatefulWidget {
  final String label;
  final String hint;
  final List<PickerItem<V>> items;
  final bool enabled;
  final bool required;

  /// Gets null as soon as the text no longer belongs to the chosen item.
  final ValueChanged<V?> onChanged;

  const AppSearchPicker({
    super.key,
    required this.label,
    required this.hint,
    required this.items,
    this.enabled = true,
    this.required = false,
    required this.onChanged,
  });

  @override
  State<AppSearchPicker<V>> createState() => _AppSearchPickerState<V>();
}

class _AppSearchPickerState<V extends Object> extends State<AppSearchPicker<V>> {
  static const _most = 6;

  final _text = TextEditingController();
  final _focus = FocusNode();
  PickerItem<V>? _chosen;

  @override
  void dispose() {
    _text.dispose();
    _focus.dispose();
    super.dispose();
  }

  Iterable<PickerItem<V>> _find(TextEditingValue text) {
    final words = text.text.toLowerCase().split(' ').where((w) => w.isNotEmpty);
    if (words.isEmpty || text.text == _chosen?.label) return const [];
    return widget.items.where((i) => words.every('${i.label} ${i.note}'.toLowerCase().contains)).take(_most);
  }

  void _choose(PickerItem<V>? item) {
    _chosen = item;
    widget.onChanged(item?.value);
  }

  String? _validate(String? text) {
    if (_chosen != null) return null;
    if ((text ?? '').trim().isNotEmpty) return 'Choose one from the list.';
    return widget.required ? '${widget.label} is required.' : null;
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => LabelledField(
          label: widget.label,
          required: widget.required,
          child: RawAutocomplete<PickerItem<V>>(
            textEditingController: _text,
            focusNode: _focus,
            displayStringForOption: (item) => item.label,
            optionsBuilder: _find,
            onSelected: _choose,
            fieldViewBuilder: (context, controller, focus, chooseHighlighted) => TextFormField(
              controller: controller,
              focusNode: focus,
              enabled: widget.enabled,
              validator: _validate,
              onChanged: (text) {
                if (text != _chosen?.label) _choose(null);
              },
              textInputAction: enterAction,
              // Enter chooses from the open list first, and sends the form after that.
              onFieldSubmitted: (_) => _chosen == null ? chooseHighlighted() : AppForm.maybeOf(context)?.submit(),
              style: AppText.body,
              decoration: InputDecoration(hintText: widget.hint, suffixIcon: const Icon(Icons.search_rounded, size: 20)),
            ),
            optionsViewBuilder: (context, choose, items) => _options(choose, items, box.maxWidth),
          ),
        ),
      );

  Widget _options(ValueChanged<PickerItem<V>> choose, Iterable<PickerItem<V>> items, double width) => Align(
        alignment: Alignment.topLeft,
        child: Material(
          elevation: 6,
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(8),
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: width, maxHeight: 320),
            child: Builder(
              builder: (context) {
                final highlighted = AutocompleteHighlightedOption.of(context);
                return ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  children: [
                    for (final (i, item) in items.indexed)
                      ListTile(
                        dense: true,
                        selected: i == highlighted,
                        selectedTileColor: AppColors.primarySoft,
                        title: Text(item.label, style: AppText.strong),
                        subtitle: item.note.isEmpty ? null : Text(item.note, style: AppText.muted),
                        onTap: () => choose(item),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      );
}
