import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../core/json.dart';
import '../core/theme.dart';
import 'card.dart';

/// One number with its label. The [pill] puts it in context and the [note] explains it.
class StatCard extends StatelessWidget {
  final String label;
  final String value;
  final Widget? pill;
  final String? note;

  const StatCard({super.key, required this.label, required this.value, this.pill, this.note});

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: AppCard(
          padding: const EdgeInsets.all(18),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 6,
            children: [
              Text(label, style: AppText.muted),
              FittedBox(fit: BoxFit.scaleDown, child: Text(value, style: AppText.figure)),
              if (pill != null || note != null)
                Wrap(
                  spacing: 8,
                  runSpacing: 4,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [?pill, if (note != null) Text(note!, style: AppText.muted)],
                ),
            ],
          ),
        ),
      );
}

/// A bar that is filled up to [progress], from 0 to 1. The number has to be next to it as text.
class ProgressBar extends StatelessWidget {
  final double progress;
  final Color color;

  const ProgressBar(this.progress, {super.key, this.color = AppColors.primary});

  @override
  Widget build(BuildContext context) => ExcludeSemantics(
        child: LinearProgressIndicator(
          value: progress.clamp(0.0, 1.0),
          minHeight: 8,
          color: color,
          backgroundColor: AppColors.border,
          borderRadius: BorderRadius.circular(4),
        ),
      );
}

/// A label, a bar and a number on one line.
class BarRow extends StatelessWidget {
  final String label;
  final double progress;
  final String value;
  final Color color;

  const BarRow({
    super.key,
    required this.label,
    required this.progress,
    required this.value,
    this.color = AppColors.primary,
  });

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Row(
            spacing: 14,
            children: [
              Expanded(flex: 2, child: Text(label, overflow: TextOverflow.ellipsis, style: AppText.body)),
              Expanded(flex: 5, child: ProgressBar(progress, color: color)),
              SizedBox(width: 52, child: Text(value, textAlign: TextAlign.right, style: AppText.strong)),
            ],
          ),
        ),
      );
}

/// A percentage as a bar with its number, or a dash when there is no data.
class PercentBar extends StatelessWidget {
  final dynamic value;
  final bool low;

  const PercentBar(this.value, {super.key, this.low = false});

  @override
  Widget build(BuildContext context) {
    final n = asNum(value);
    if (n == null) return const Text('—', style: AppText.body);
    return Row(
      spacing: 10,
      children: [
        Expanded(child: ProgressBar(n / 100, color: low ? AppColors.danger : AppColors.primary)),
        SizedBox(width: 52, child: Text(percentText(n), textAlign: TextAlign.right, style: AppText.body)),
      ],
    );
  }
}
