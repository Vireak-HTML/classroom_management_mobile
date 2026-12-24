import 'package:material_ui/material_ui.dart';

/// Options to choose from: one at a time, or with [AppChips.many] any number of them.
class AppChips<V> extends StatelessWidget {
  final List<({V value, String label})> options;
  final bool Function(V) _isSelected;
  final ValueChanged<V> _onTap;
  final bool _many;

  AppChips({super.key, required this.options, required V selected, required ValueChanged<V> onSelected})
      : _isSelected = ((v) => v == selected),
        _onTap = onSelected,
        _many = false;

  AppChips.many({super.key, required this.options, required Set<V> selected, required ValueChanged<Set<V>> onChanged})
      : _isSelected = selected.contains,
        _onTap = ((v) => onChanged(selected.contains(v) ? selected.difference({v}) : {...selected, v})),
        _many = true;

  @override
  Widget build(BuildContext context) => Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (final o in options)
            if (_many)
              FilterChip(
                label: Text(o.label),
                selected: _isSelected(o.value),
                onSelected: (_) => _onTap(o.value),
              )
            else
              ChoiceChip(
                label: Text(o.label),
                showCheckmark: false,
                selected: _isSelected(o.value),
                onSelected: (_) => _onTap(o.value),
              ),
        ],
      );
}
