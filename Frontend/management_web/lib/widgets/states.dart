import 'dart:async';

import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import 'button.dart';
import 'card.dart';
import 'layout.dart';

/// Grey shapes where the content will appear. They wait a moment, so a quick answer does not
/// make the page flicker, and stand still for people who prefer less motion.
class AppLoading extends StatefulWidget {
  /// How many number cards the page starts with.
  final int stats;

  const AppLoading({super.key, this.stats = 0});

  @override
  State<AppLoading> createState() => _AppLoadingState();
}

class _AppLoadingState extends State<AppLoading> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900), value: 1);
  late final List<Timer> _timers;
  bool _visible = false;
  bool _slow = false;

  @override
  void initState() {
    super.initState();
    _timers = [
      Timer(const Duration(milliseconds: 200), () {
        setState(() => _visible = true);
        if (!MediaQuery.disableAnimationsOf(context)) _pulse.repeat(min: 0.45, max: 1, reverse: true);
      }),
      Timer(const Duration(seconds: 8), () => setState(() => _slow = true)),
    ];
  }

  @override
  void dispose() {
    for (final t in _timers) {
      t.cancel();
    }
    _pulse.dispose();
    super.dispose();
  }

  static Widget _bar(double width, [double height = 12]) => FractionallySizedBox(
        widthFactor: width,
        alignment: Alignment.centerLeft,
        child: Container(
          height: height,
          decoration: BoxDecoration(color: AppColors.border, borderRadius: BorderRadius.circular(6)),
        ),
      );

  @override
  Widget build(BuildContext context) {
    if (!_visible) return const SizedBox(height: 240);
    return Semantics(
      role: SemanticsRole.status, // read aloud when it appears
      container: true,
      label: _slow ? 'Still loading. The server may be starting.' : 'Loading',
      excludeSemantics: true,
      child: AppStack(
        children: [
          if (_slow)
            const Text('Still loading. The server may be starting, which can take a minute.', style: AppText.muted),
          FadeTransition(
            opacity: _pulse,
            child: AppStack(
              children: [
                if (widget.stats > 0)
                  AppGrid(
                    children: [
                      for (var i = 0; i < widget.stats; i++)
                        AppCard(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            spacing: 14,
                            children: [_bar(0.5), _bar(0.35, 26), _bar(0.7)],
                          ),
                        ),
                    ],
                  ),
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    spacing: 24,
                    children: [_bar(0.25, 18), for (final width in const [0.9, 0.75, 0.85, 0.7]) _bar(width)],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Says what went wrong, also to screen readers, and offers to try again.
class AppError extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;

  const AppError({super.key, required this.message, required this.onRetry});

  @override
  Widget build(BuildContext context) => AppCard(
        child: Row(
          spacing: 12,
          children: [
            const Icon(Icons.error_outline_rounded, color: AppColors.danger),
            Expanded(
              child: Semantics(liveRegion: true, container: true, child: Text(message, style: AppText.body)),
            ),
            AppButton('Retry', dense: true, onPressed: onRetry),
          ],
        ),
      );
}

/// There is nothing to show, which is not an error. Says what to do next if there is something to do.
class AppEmpty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String? message;
  final Widget? action;

  const AppEmpty({super.key, this.icon = Icons.inbox_outlined, required this.title, this.message, this.action});

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 44),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: [
            Icon(icon, size: 40, color: AppColors.muted),
            Text(title, textAlign: TextAlign.center, style: AppText.heading),
            if (message != null) Text(message!, textAlign: TextAlign.center, style: AppText.muted),
            if (action != null) Padding(padding: const EdgeInsets.only(top: 8), child: Center(child: action)),
          ],
        ),
      );
}
