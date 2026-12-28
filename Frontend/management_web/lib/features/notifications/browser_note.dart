import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../widgets/button.dart';
import '../../widgets/dialogs.dart';
import 'news.dart';

/// Offers notifications in this browser, or says why there are none.
class BrowserNote extends StatefulWidget {
  final EdgeInsets padding;
  final bool sayWhenOn;

  const BrowserNote({super.key, required this.padding, this.sayWhenOn = false});

  @override
  State<BrowserNote> createState() => _BrowserNoteState();
}

class _BrowserNoteState extends State<BrowserNote> {
  bool _busy = false;

  Future<void> _turnOn() async {
    setState(() => _busy = true);
    try {
      await News.instance.turnOn();
    } catch (e) {
      if (mounted) showError(context, e);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final permission = News.instance.permission();
    final text = switch (permission) {
      'default' => 'Hear about news right away on this computer, also while the portal is closed.',
      'denied' => 'This browser blocks notifications from ClassMaster. You can allow them in the browser’s settings for this website.',
      'granted' when widget.sayWhenOn => 'Notifications are on in this browser while you are signed in.',
      _ => null,
    };
    if (text == null) return const SizedBox.shrink();
    return Padding(
      padding: widget.padding,
      child: Row(
        spacing: 12,
        children: [
          Expanded(child: Text(text, style: AppText.muted)),
          if (permission == 'default') AppButton.soft('Turn on', dense: true, busy: _busy, onPressed: _turnOn),
        ],
      ),
    );
  }
}
