import 'package:material_ui/material_ui.dart';

import '../core/format.dart';
import '../core/theme.dart';
import 'tap.dart';

/// The initials of a person in a circle, or their [photo] once it has loaded.
class Initials extends StatelessWidget {
  final String name;
  final String? photo;
  final double size;

  const Initials(this.name, {super.key, this.photo, this.size = 32});

  @override
  Widget build(BuildContext context) {
    final letters = CircleAvatar(
      radius: size / 2,
      backgroundColor: AppColors.primarySoft,
      child: Text(
        initialsFromName(name),
        textScaler: TextScaler.noScaling,
        style: AppText.label.copyWith(fontSize: size * 0.38, color: AppColors.primary),
      ),
    );
    final photo = this.photo;
    return ExcludeSemantics(
      child: photo == null
          ? letters
          : ClipOval(
              child: Image.network(
                photo,
                width: size,
                height: size,
                fit: BoxFit.cover,
                // The file storage may not let a page read its files, but a browser can still show them.
                webHtmlElementStrategy: WebHtmlElementStrategy.fallback,
                frameBuilder: (_, image, frame, _) => frame == null ? letters : image,
                errorBuilder: (_, _, _) => letters,
              ),
            ),
    );
  }
}

class PersonName extends StatelessWidget {
  final String name;

  const PersonName(this.name, {super.key});

  @override
  Widget build(BuildContext context) => Row(
        spacing: 10,
        children: [
          Initials(name),
          Expanded(child: Text(name, overflow: TextOverflow.ellipsis, style: AppText.strong)),
        ],
      );
}

/// A record in a list: a title, a line about it and something at the end, such as its status.
class AppListRow extends StatelessWidget {
  final Widget? leading;
  final String title;
  final String? subtitle;
  final Widget? trailing;

  /// Sits below the texts and uses the full width.
  final Widget? below;
  final VoidCallback? onTap;

  const AppListRow({super.key, this.leading, required this.title, this.subtitle, this.trailing, this.below, this.onTap});

  @override
  Widget build(BuildContext context) => AppTap(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 11),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            spacing: 8,
            children: [
              Row(
                spacing: 12,
                children: [
                  ?leading,
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(title, style: AppText.strong),
                        if (subtitle != null) Text(subtitle!, style: AppText.muted),
                      ],
                    ),
                  ),
                  ?trailing,
                ],
              ),
              ?below,
            ],
          ),
        ),
      );
}

/// Rows with a line between them, or [empty] when there are none.
class AppList extends StatelessWidget {
  final String empty;
  final List<Widget> children;

  const AppList({super.key, required this.empty, required this.children});

  @override
  Widget build(BuildContext context) {
    if (children.isEmpty) return Text(empty, style: AppText.muted);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final (i, child) in children.indexed) ...[if (i > 0) const Divider(), child],
      ],
    );
  }
}

/// A label above its value.
class AppInfo extends StatelessWidget {
  final String label;
  final String value;

  const AppInfo(this.label, this.value, {super.key});

  @override
  Widget build(BuildContext context) => MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.only(bottom: 14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [Text(label, style: AppText.muted), Text(value, style: AppText.strong)],
          ),
        ),
      );
}
