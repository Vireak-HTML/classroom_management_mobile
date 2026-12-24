import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';
import 'dialogs.dart';

/// Text to write down or copy, such as backup codes.
class CopyBox extends StatelessWidget {
  final String text;

  /// What the button copies when it is not the same as the [text].
  final String? copy;

  const CopyBox(this.text, {super.key, this.copy});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.fromLTRB(14, 12, 6, 12),
        decoration: BoxDecoration(color: AppColors.background, borderRadius: BorderRadius.circular(8)),
        child: Row(
          children: [
            Expanded(
              child: SelectableText(
                text,
                style: AppText.strong.copyWith(height: 1.6, fontFamily: 'monospace'),
              ),
            ),
            IconButton(
              tooltip: 'Copy',
              icon: const Icon(Icons.copy_rounded, size: 18),
              onPressed: () async {
                await Clipboard.setData(ClipboardData(text: copy ?? text));
                if (context.mounted) showMessage(context, 'Copied.');
              },
            ),
          ],
        ),
      );
}
