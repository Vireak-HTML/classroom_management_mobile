import 'package:material_ui/material_ui.dart';

import '../../services/api.dart';
import '../../services/data.dart';
import '../../theme/app_theme.dart';
import '../../widgets/loads.dart';
import '../../widgets/ui.dart';

const themeNames = {'light': 'Light', 'dark': 'Dark', 'system': 'System'};

class AppearanceScreen extends StatefulWidget {
  const AppearanceScreen({super.key});

  @override
  State<AppearanceScreen> createState() => _AppearanceScreenState();
}

class _AppearanceScreenState extends State<AppearanceScreen> with Busy {
  String _theme = textOr(Api.instance.user?['appearance'], 'light');
  double _size = (asNum(Api.instance.user?['text_scale']) ?? 0.5).toDouble().clamp(0, 1);

  /// Shows the change right away and keeps it for the person's other devices.
  Future<void> _save(Json change) async {
    final before = {for (final key in change.keys) key: Api.instance.user?[key]};
    Api.instance.updateUser(change);
    if (await run(() => Api.instance.patch('/account/preferences', change)) || !mounted) return;
    Api.instance.updateUser(before);
    setState(() {
      _theme = textOr(Api.instance.user?['appearance'], 'light');
      _size = (asNum(Api.instance.user?['text_scale']) ?? 0.5).toDouble();
    });
  }

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Appearance',
        children: [
          const SectionLabel('Theme'),
          EvenRow(
            children: [
              for (final theme in themeNames.entries)
                _ThemeChoice(
                  id: theme.key,
                  name: theme.value,
                  selected: _theme == theme.key,
                  onTap: busy
                      ? null
                      : () {
                          setState(() => _theme = theme.key);
                          _save({'appearance': theme.key});
                        },
                ),
            ],
          ),
          const SectionLabel('Text size'),
          AppCard(
            child: Column(
              children: [
                Slider(
                  value: _size,
                  divisions: 4,
                  label: '${(textScaleFor(_size) * 100).round()}%',
                  semanticFormatterCallback: (v) => '${(textScaleFor(v) * 100).round()} percent',
                  onChanged: busy ? null : (v) => setState(() => _size = v),
                  onChangeEnd: (v) => _save({'text_scale': v}),
                ),
                const Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [Note('Small'), Note('Default'), Note('Large')],
                ),
                const SizedBox(height: 16),
                MediaQuery.withNoTextScaling(
                  child: Text(
                    'Preview: Your next class starts in 15 minutes.',
                    style: TextStyle(fontSize: 15 * textScaleFor(_size), color: context.colors.onSurface),
                  ),
                ),
              ],
            ),
          ),
        ],
      );
}

class _ThemeChoice extends StatelessWidget {
  const _ThemeChoice({required this.id, required this.name, required this.selected, required this.onTap});

  final String id;
  final String name;
  final bool selected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    Widget sample(ThemeData theme) {
      final colors = theme.extension<AppColors>()!;
      return Expanded(
        child: Container(
          height: 56,
          color: colors.surface,
          alignment: Alignment.center,
          child: Text(
            'Aa',
            textScaler: TextScaler.noScaling,
            style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: colors.onSurface),
          ),
        ),
      );
    }

    return Semantics(
      button: true,
      selected: selected,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: c.card,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: selected ? c.primary : c.border, width: selected ? 2 : 1),
          ),
          child: Column(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: Row(
                  children: [
                    if (id != 'dark') sample(AppTheme.light),
                    if (id != 'light') sample(AppTheme.dark),
                  ],
                ),
              ),
              const SizedBox(height: 10),
              Text(name, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: c.onSurface)),
              const SizedBox(height: 6),
              Icon(
                selected ? Icons.radio_button_checked : Icons.radio_button_off,
                size: 20,
                color: selected ? c.primary : c.onSurfaceVariant,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
