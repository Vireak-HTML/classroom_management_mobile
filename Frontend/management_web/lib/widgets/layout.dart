import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

/// Cards of the same size, with as many next to each other as fit.
class AppGrid extends StatelessWidget {
  final double minWidth;
  final List<Widget> children;

  const AppGrid({super.key, this.minWidth = 210, required this.children});

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final count = children.length;
          if (count == 0) return const SizedBox();
          var perRow = ((box.maxWidth + AppLayout.gap) / (minWidth + AppLayout.gap)).floor().clamp(1, count);
          if (count == 4 && perRow == 3) perRow = 2; // no single card on the second line
          return Column(
            spacing: AppLayout.gap,
            children: [
              for (var start = 0; start < count; start += perRow)
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: AppLayout.gap,
                    children: [
                      for (var i = start; i < start + perRow; i++)
                        Expanded(child: i < count ? children[i] : const SizedBox()),
                    ],
                  ),
                ),
            ],
          );
        },
      );
}

/// Parts of a page or form next to each other, or below each other when one would get
/// narrower than [minWidth].
class AppSplit extends StatelessWidget {
  /// How the width is shared, one number for each child. Equal parts without it.
  final List<int>? flex;
  final double minWidth;
  final double gap;
  final List<Widget> children;

  const AppSplit({super.key, this.flex, this.minWidth = 300, this.gap = AppLayout.gap, required this.children});

  /// Two or more fields on one line.
  const AppSplit.fields({super.key, required this.children})
      : flex = null,
        minWidth = 200,
        gap = 16;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) {
          final shares = flex ?? List.filled(children.length, 1);
          final total = shares.fold(0, (a, b) => a + b);
          final smallest = shares.reduce((a, b) => a < b ? a : b);
          final room = box.maxWidth - gap * (children.length - 1);
          if (room * smallest / total < minWidth) {
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch, spacing: gap, children: children);
          }
          return Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: gap,
            children: [for (final (i, child) in children.indexed) Expanded(flex: shares[i], child: child)],
          );
        },
      );
}

/// The parts of a page below each other.
class AppStack extends StatelessWidget {
  final List<Widget> children;

  const AppStack({super.key, required this.children});

  @override
  Widget build(BuildContext context) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        spacing: AppLayout.gap,
        children: children,
      );
}
