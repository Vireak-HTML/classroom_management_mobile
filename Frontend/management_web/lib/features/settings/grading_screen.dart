import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/json.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/card.dart';
import '../../widgets/table.dart';
import 'settings_api.dart';
import 'settings_page.dart';

class GradingScreen extends StatefulWidget {
  const GradingScreen({super.key});

  @override
  State<GradingScreen> createState() => _GradingScreenState();
}

class _GradingScreenState extends State<GradingScreen> with ApiScreen {
  List<Map<String, dynamic>> _scale = [];

  @override
  Future<VoidCallback> fetch() async {
    final settings = await ApiService.instance.getSchoolSettings();
    return () => _scale = asMaps(settings['grading_scale']);
  }

  static String _range(Map<String, dynamic> g) => (asNum(g['min']) ?? 0) == 0
      ? 'Below ${(asInt(g['max']) ?? 0) + 1}'
      : '${g['min']} to ${g['max']}';

  @override
  Widget build(BuildContext context) => SettingsPage(
        path: '/director/settings/grading',
        child: content(
          () => AppSection(
            title: 'Grading scale',
            child: AppTable(
              caption: 'Grading scale',
              columns: const [AppColumn('Grade'), AppColumn('Range'), AppColumn('Meaning')],
              empty: 'No grading scale saved.',
              rows: [
                for (final g in _scale) AppRow([textOr(g['grade']), _range(g), textOr(g['meaning'])]),
              ],
            ),
          ),
        ),
      );
}
