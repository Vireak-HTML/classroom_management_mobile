import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import 'button.dart';
import 'rows.dart';
import 'tap.dart';

class AppColumn {
  final String label;
  final int flex;

  /// Numbers line up on the right, so they are easy to compare.
  final bool number;

  const AppColumn(this.label, {this.flex = 2, this.number = false});
}

class AppRow {
  /// Texts, or widgets for anything else.
  final List<Object> cells;
  final VoidCallback? onTap;

  const AppRow(this.cells, {this.onTap});

  /// What a screen reader says for a row that can be opened.
  String? get _label => switch (cells.first) {
        _ when onTap == null => null,
        final PersonName person => person.name,
        final String text => text,
        _ => null,
      };
}

/// Shows the first rows and adds more on request, so a long list opens quickly. Where the
/// columns do not fit, each row becomes a small block with the column names next to the values.
class AppTable extends StatefulWidget {
  static const pageSize = 50;

  /// What the table lists, for screen readers.
  final String caption;
  final List<AppColumn> columns;
  final List<AppRow> rows;
  final String empty;

  const AppTable({super.key, required this.caption, required this.columns, required this.rows, required this.empty});

  @override
  State<AppTable> createState() => _AppTableState();
}

class _AppTableState extends State<AppTable> {
  int _limit = AppTable.pageSize;

  static Widget _cell(Object cell, {required bool first}) =>
      cell is Widget ? cell : Text('$cell', style: first ? AppText.strong : AppText.body);

  Widget _line(List<Widget> cells, SemanticsRole role) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 9),
        child: Row(
          spacing: 20,
          children: [
            for (final (i, column) in widget.columns.indexed)
              Expanded(
                flex: column.flex,
                child: Semantics(
                  role: role,
                  container: true,
                  child: Align(
                    alignment: column.number ? Alignment.centerRight : Alignment.centerLeft,
                    child: cells[i],
                  ),
                ),
              ),
          ],
        ),
      );

  Widget _table(List<AppRow> rows) => Semantics(
        role: SemanticsRole.table,
        label: widget.caption,
        container: true,
        explicitChildNodes: true,
        child: Column(
          children: [
            Semantics(
              role: SemanticsRole.row,
              container: true,
              child: _line(
                [
                  for (final c in widget.columns)
                    Text(c.label, overflow: TextOverflow.ellipsis, style: AppText.label.copyWith(color: AppColors.muted)),
                ],
                SemanticsRole.columnHeader,
              ),
            ),
            for (final row in rows) ...[
              const Divider(),
              Semantics(
                role: SemanticsRole.row,
                container: true,
                label: row._label,
                child: AppTap(
                  onTap: row.onTap,
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(minHeight: 50),
                    child: _line(
                      [for (final (i, cell) in row.cells.indexed) _cell(cell, first: i == 0)],
                      SemanticsRole.cell,
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      );

  Widget _stacked(List<AppRow> rows) => Column(
        children: [
          for (final (i, row) in rows.indexed) ...[
            if (i > 0) const Divider(),
            AppTap(
              onTap: row.onTap,
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  spacing: 6,
                  children: [
                    _cell(row.cells.first, first: true),
                    for (var c = 1; c < widget.columns.length; c++)
                      Row(
                        spacing: 12,
                        children: [
                          Expanded(flex: 2, child: Text(widget.columns[c].label, style: AppText.muted)),
                          Expanded(
                            flex: 3,
                            child: Align(alignment: Alignment.centerLeft, child: _cell(row.cells[c], first: false)),
                          ),
                        ],
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      );

  @override
  Widget build(BuildContext context) {
    final rows = widget.rows;
    if (rows.isEmpty) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 24),
        child: Center(child: Text(widget.empty, textAlign: TextAlign.center, style: AppText.muted)),
      );
    }
    final shown = rows.take(_limit).toList();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder: (context, box) =>
              box.maxWidth < 110 * widget.columns.length ? _stacked(shown) : _table(shown),
        ),
        if (rows.length > _limit)
          Padding(
            padding: const EdgeInsets.only(top: 14),
            child: Row(
              spacing: 12,
              children: [
                AppButton.soft(
                  'Show more',
                  dense: true,
                  onPressed: () => setState(() => _limit += AppTable.pageSize),
                ),
                Text('Showing $_limit of ${rows.length}', style: AppText.muted),
              ],
            ),
          ),
      ],
    );
  }
}
