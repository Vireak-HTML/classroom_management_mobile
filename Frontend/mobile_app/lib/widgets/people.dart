import 'package:material_ui/material_ui.dart';

import '../services/api.dart';
import '../services/data.dart';
import '../theme/app_colors.dart';
import '../theme/app_theme.dart';
import 'cards.dart';
import 'labels.dart';
import 'rows.dart';

class Avatar extends StatelessWidget {
  const Avatar({required this.name, this.url, this.size = 40, super.key});

  /// Someone as the API sends them: with a `name` and an `avatar_url`.
  Avatar.of(Json person, {this.size = 40, super.key})
      : name = person['name'],
        url = person['avatar_url'];

  final Object? name;
  final Object? url;
  final double size;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final letters = Center(
      child: Text(
        initials(name),
        textScaler: TextScaler.noScaling,
        style: context.text.labelLarge!.copyWith(fontSize: size * 0.34, color: c.primaryText),
      ),
    );
    final photo = textOr(url);
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(color: c.primaryContainer, shape: BoxShape.circle),
        child: photo.isEmpty
            ? letters
            : Image.network(
                photo,
                fit: BoxFit.cover,
                cacheWidth: (size * MediaQuery.devicePixelRatioOf(context)).round(),
                errorBuilder: (_, _, _) => letters,
              ),
      ),
    );
  }
}

/// Someone in a list.
class PersonTile extends StatelessWidget {
  const PersonTile(this.person, {this.subtitle, this.subtitleColor, this.trailing, this.end, this.onTap, super.key});

  final Json person;
  final String? subtitle;
  final Color? subtitleColor;
  final Widget? trailing;
  final Widget? end;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) => RowTile(
        leading: Avatar.of(person),
        title: textOr(person['name'], 'Student'),
        subtitle: subtitle,
        subtitleColor: subtitleColor,
        trailing: trailing,
        end: end,
        onTap: onTap,
      );
}

/// Someone at the top of a page about them.
class ProfileCard extends StatelessWidget {
  const ProfileCard(this.person, {required this.detail, this.action, super.key});

  final Json person;
  final String detail;
  final Widget? action;

  @override
  Widget build(BuildContext context) => AppCard(
        padding: const EdgeInsets.all(Space.xl),
        child: Column(
          children: [
            Avatar.of(person, size: 72),
            const SizedBox(height: Space.m),
            Text(textOr(person['name']), textAlign: TextAlign.center, style: context.text.titleLarge),
            const SizedBox(height: Space.xs),
            Note(detail, center: true),
            if (action != null) ...[const SizedBox(height: Space.m), action!],
          ],
        ),
      );
}
