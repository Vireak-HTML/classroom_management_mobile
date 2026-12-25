import 'dart:async';

import 'package:http/http.dart' show ClientException;
import 'package:material_ui/material_ui.dart';

import '../services/api.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'buttons.dart';
import 'labels.dart';

/// In place of a list with nothing in it: what will be here, and how to get it.
class EmptyNote extends StatelessWidget {
  const EmptyNote(this.message, {this.title, this.icon = Icons.inbox_outlined, this.action, super.key});

  final String message;
  final String? title;
  final IconData icon;
  final Widget? action;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 36, horizontal: Space.l),
        child: Column(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: context.colors.primaryContainer,
              child: Icon(icon, size: 28, color: context.colors.primaryText),
            ),
            const SizedBox(height: Space.l),
            if (title != null) ...[
              Text(title!, textAlign: TextAlign.center, style: context.text.titleMedium),
              const SizedBox(height: Space.xs),
            ],
            Note(message, center: true),
            if (action != null) ...[const SizedBox(height: Space.l), action!],
          ],
        ),
      );
}

String describeError(Object error) => switch (error) {
      ApiException(:final message) => message,
      TimeoutException() => 'ClassMaster is taking too long to answer. Try again.',
      ClientException() => "Can't reach ClassMaster. Check your internet connection and try again.",
      _ => 'Something went wrong. Try again.',
    };

/// In place of what couldn't be loaded.
class LoadFailed extends StatelessWidget {
  const LoadFailed(this.error, {required this.onRetry, this.other, super.key});

  final Object error;
  final VoidCallback onRetry;

  /// Another way out.
  final Widget? other;

  @override
  Widget build(BuildContext context) => EmptyNote(
        describeError(error),
        icon: Icons.cloud_off_outlined,
        action: Column(children: [AppButton('Try again', compact: true, onPressed: onRetry), ?other]),
      );
}

/// The shape of what is loading, so the page doesn't jump when it arrives.
class LoadingCards extends StatefulWidget {
  const LoadingCards({super.key});

  @override
  State<LoadingCards> createState() => _LoadingCardsState();
}

class _LoadingCardsState extends State<LoadingCards> with SingleTickerProviderStateMixin {
  late final _pulse = AnimationController(vsync: this, duration: const Duration(milliseconds: 900), value: 1, lowerBound: 0.5);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    MediaQuery.disableAnimationsOf(context) ? _pulse.stop() : _pulse.repeat(reverse: true);
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Semantics(
        label: 'Loading',
        liveRegion: true,
        child: Column(
          spacing: Space.l,
          children: [
            for (final height in const [72.0, 120.0, 120.0])
              FadeTransition(
                opacity: _pulse,
                child: Container(
                  height: height,
                  decoration: BoxDecoration(color: context.colors.track, borderRadius: BorderRadius.circular(Corner.m)),
                ),
              ),
            const SlowNote(),
          ],
        ),
      );
}

/// Explains a long wait: free hosting sleeps when nobody uses it and needs up to a minute to wake up.
class SlowNote extends StatefulWidget {
  const SlowNote({super.key});

  @override
  State<SlowNote> createState() => _SlowNoteState();
}

class _SlowNoteState extends State<SlowNote> {
  bool _slow = false;
  late final Timer _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer(const Duration(seconds: 5), () => setState(() => _slow = true));
  }

  @override
  void dispose() {
    _timer.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => _slow
      ? Semantics(
          liveRegion: true,
          child: const Note('ClassMaster is waking up. The first time can take up to a minute.', center: true),
        )
      : const SizedBox();
}
