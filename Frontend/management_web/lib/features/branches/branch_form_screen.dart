import 'package:material_ui/material_ui.dart';

import '../../core/api/api_service.dart';
import '../../core/json.dart';
import '../../widgets/api_screen.dart';
import '../../widgets/card.dart';
import '../../widgets/chips.dart';
import '../../widgets/dialogs.dart';
import '../../widgets/fields.dart';
import '../../widgets/form.dart';
import '../../widgets/layout.dart';
import '../../widgets/page.dart';
import '../../widgets/pill.dart';
import '../../widgets/rows.dart';
import '../auth/google_sign_in.dart';
import '../settings/settings_api.dart';
import 'branches_api.dart';

class BranchFormScreen extends StatefulWidget {
  const BranchFormScreen({super.key});

  @override
  State<BranchFormScreen> createState() => _BranchFormScreenState();
}

class _BranchFormScreenState extends State<BranchFormScreen> with ApiScreen {
  final _name = TextEditingController();
  final _city = TextEditingController();
  final _address = TextEditingController();
  final _capacity = TextEditingController(text: '500');
  final _openingDate = TextEditingController();
  final _managerName = TextEditingController();
  final _managerEmail = TextEditingController();
  List<String> _gradeLevels = [];
  Set<String> _offered = {};
  String _preset = _presets.first;

  static const _presets = ['Branch Manager (default)', 'Limited Access'];

  /// Starts with every grade level of the school chosen.
  @override
  Future<VoidCallback> fetch() async {
    final settings = await ApiService.instance.getSchoolSettings();
    return () => _offered = {..._gradeLevels = asTexts(settings['grade_levels'])};
  }

  @override
  void dispose() {
    for (final c in [_name, _city, _address, _capacity, _openingDate, _managerName, _managerEmail]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _save() async {
    Map<String, dynamic> created = {};
    final saved = await submit(() async {
      created = await ApiService.instance.createBranch({
        'name': _name.text.trim(),
        'city': _city.text.trim(),
        'address': _address.text.trim(),
        'student_capacity': int.parse(_capacity.text.trim()),
        'opening_date': ?optionalText(_openingDate.text),
        'grade_levels': _gradeLevels.where(_offered.contains).toList(),
        'manager_email': ?optionalText(_managerEmail.text),
        'manager_name': ?optionalText(_managerName.text),
        'permission_preset': _preset,
      });
    });
    if (!saved || !mounted) return;
    final email = textOr(asMap(created['manager'])['email'], '');
    showMessage(
      context,
      email.isEmpty
          ? '${_name.text.trim()} was added.'
          : asBool(created['invite_sent'])
              ? '${_name.text.trim()} was added. ${GoogleSignIn.instance.isOn ? 'We emailed its manager, $email, a link to confirm the address. After that they sign in with Google, or choose a password with “Forgot password?”.' : 'We emailed $email a link to choose a password and sign in as its manager.'} $spamHint'
              : '${_name.text.trim()} was added, and $email is its manager.',
    );
    context.leaveForm('/director/branches/${created['id']}');
  }

  static String? _checkCapacity(String text) =>
      (int.tryParse(text) ?? 0) < 1 ? 'Enter how many students fit, as a number.' : null;

  @override
  Widget build(BuildContext context) => AppPage(
        title: 'Add branch',
        parents: const [(label: 'Branches', path: '/director/branches')],
        child: content(
          () => AppSplit(
            flex: const [2, 1],
            minWidth: 280,
            children: [
              AppCard(
                child: AppForm(
                  action: 'Create branch',
                  busy: busy,
                  onSubmit: _save,
                  onCancel: () => context.leaveForm('/director/branches'),
                  children: [
                    AppSplit.fields(
                      children: [
                        AppTextField(label: 'Branch name', hint: 'e.g. Kampot', controller: _name, required: true),
                        AppTextField(label: 'City', controller: _city, required: true),
                      ],
                    ),
                    AppTextField(label: 'Address', controller: _address, required: true),
                    AppSplit.fields(
                      children: [
                        AppTextField(
                          label: 'Student capacity',
                          hint: 'e.g. 500',
                          controller: _capacity,
                          required: true,
                          keyboardType: TextInputType.number,
                          check: _checkCapacity,
                        ),
                        AppDateField(label: 'Opening date', controller: _openingDate),
                      ],
                    ),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const FieldLabel('Grade levels offered'),
                        AppChips.many(
                          options: [for (final g in _gradeLevels) (value: g, label: g)],
                          selected: _offered,
                          onChanged: (grades) => setState(() => _offered = grades),
                        ),
                      ],
                    ),
                    AppSplit.fields(
                      children: [
                        AppTextField(label: 'Branch manager name', hint: 'Full name', controller: _managerName),
                        AppTextField.email(label: 'Branch manager email', controller: _managerEmail),
                      ],
                    ),
                    AppDropdown<String>(
                      label: 'What the manager may do',
                      value: _preset,
                      items: [for (final p in _presets) (value: p, label: p)],
                      onChanged: (p) => setState(() => _preset = p),
                    ),
                  ],
                ),
              ),
              const AppSection(
                title: 'What happens next',
                child: AppList(
                  empty: '',
                  children: [
                    AppListRow(
                      title: 'Branch is created',
                      subtitle: 'It appears in Branches right away',
                      trailing: AppPill('Step 1'),
                    ),
                    AppListRow(
                      title: 'Manager is invited',
                      subtitle: 'By email, with a link to get started',
                      trailing: AppPill('Step 2'),
                    ),
                    AppListRow(
                      title: 'Manager completes setup',
                      subtitle: 'Then sends you their first requests',
                      trailing: AppPill('Step 3'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      );
}
