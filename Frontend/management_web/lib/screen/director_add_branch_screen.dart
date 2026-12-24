import 'package:material_ui/material_ui.dart';
import '../services/api_service.dart';
import 'director_shell.dart';
import 'director_widgets.dart';

class DirectorAddBranchScreen extends StatefulWidget {
  const DirectorAddBranchScreen({super.key});

  @override
  State<DirectorAddBranchScreen> createState() => _DirectorAddBranchScreenState();
}

class _DirectorAddBranchScreenState extends State<DirectorAddBranchScreen> with ApiScreen {
  final _nameController = TextEditingController();
  final _cityController = TextEditingController();
  final _addressController = TextEditingController();
  final _capacityController = TextEditingController(text: '500');
  final _openingDateController = TextEditingController();
  final _managerEmailController = TextEditingController();
  final _managerNameController = TextEditingController();

  final Set<String> _selectedGrades = {};
  List<String> _gradeLevels = [];
  String _selectedPreset = 'Branch Manager (default)';
  bool _submitting = false;

  /// Starts with every grade level of the school chosen.
  @override
  Future<VoidCallback> fetch() async {
    final settings = await ApiService.instance.getSchoolSettings();
    return () => _selectedGrades.addAll(_gradeLevels = asTexts(settings['grade_levels']));
  }

  @override
  void dispose() {
    _nameController.dispose();
    _cityController.dispose();
    _addressController.dispose();
    _capacityController.dispose();
    _openingDateController.dispose();
    _managerEmailController.dispose();
    _managerNameController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final name = _nameController.text.trim();
    final city = _cityController.text.trim();
    final address = _addressController.text.trim();
    final capacity = int.tryParse(_capacityController.text.trim()) ?? 0;

    if (name.isEmpty || city.isEmpty || address.isEmpty || capacity < 1) {
      showMessage(context, 'Please fill in branch name, city, address, and a valid capacity.');
      return;
    }

    setState(() => _submitting = true);
    try {
      final created = await ApiService.instance.createBranch({
        'name': name,
        'city': city,
        'address': address,
        'student_capacity': capacity,
        if (_openingDateController.text.trim().isNotEmpty)
          'opening_date': _openingDateController.text.trim(),
        'grade_levels': _gradeLevels.where(_selectedGrades.contains).toList(),
        if (_managerEmailController.text.trim().isNotEmpty)
          'manager_email': _managerEmailController.text.trim(),
        if (_managerNameController.text.trim().isNotEmpty)
          'manager_name': _managerNameController.text.trim(),
        'permission_preset': _selectedPreset,
      });
      if (!mounted) return;
      Navigator.of(context).pushReplacementNamed(
        '/director/branches/created',
        arguments: created,
      );
    } catch (e) {
      if (!mounted) return;
      showMessage(context, describeError(e));
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Branches',
      title: 'Add branch',
      subtitle: 'Branches / Add branch',
      child: content(() => Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            flex: 2,
            child: DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'Branch details',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: DirectorColors.textDark),
                  ),
                  const SizedBox(height: 16),
                  Row(
                    children: [
                      Expanded(child: _buildTextField(label: 'Branch name', hint: 'e.g. Kampot', controller: _nameController)),
                      const SizedBox(width: 14),
                      Expanded(child: _buildTextField(label: 'City', hint: 'City', controller: _cityController)),
                    ],
                  ),
                  const SizedBox(height: 14),
                  _buildTextField(label: 'Address', hint: 'Street address', controller: _addressController),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(child: _buildTextField(label: 'Student capacity', hint: 'e.g. 500', controller: _capacityController)),
                      const SizedBox(width: 14),
                      Expanded(child: DirectorDateField(label: 'Opening date', controller: _openingDateController)),
                    ],
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Grade levels offered',
                    style: TextStyle(fontSize: 12.5, color: DirectorColors.textMuted, fontWeight: FontWeight.w500),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: _gradeLevels.map((grade) {
                      final selected = _selectedGrades.contains(grade);
                      return GestureDetector(
                        onTap: () {
                          setState(() {
                            if (selected) {
                              _selectedGrades.remove(grade);
                            } else {
                              _selectedGrades.add(grade);
                            }
                          });
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
                          decoration: BoxDecoration(
                            color: selected ? DirectorColors.primaryBlue : DirectorColors.chipBlueBg,
                            borderRadius: BorderRadius.circular(18),
                          ),
                          child: Text(
                            grade,
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w600,
                              color: selected ? Colors.white : DirectorColors.primaryBlue,
                            ),
                          ),
                        ),
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 16),
                  _buildTextField(label: 'Branch manager name', hint: 'Full name', controller: _managerNameController),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: _buildTextField(
                          label: 'Branch manager email',
                          hint: 'manager@school.edu',
                          controller: _managerEmailController,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const Text(
                              'Permission preset',
                              style: TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: DirectorColors.textDark),
                            ),
                            const SizedBox(height: 6),
                            Container(
                              height: 42,
                              padding: const EdgeInsets.symmetric(horizontal: 12),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(10),
                                border: Border.all(color: DirectorColors.inputBorder),
                              ),
                              child: DropdownButtonHideUnderline(
                                child: DropdownButton<String>(
                                  value: _selectedPreset,
                                  isExpanded: true,
                                  style: const TextStyle(fontSize: 13, color: DirectorColors.textDark),
                                  items: const [
                                    DropdownMenuItem(value: 'Branch Manager (default)', child: Text('Branch Manager (default)')),
                                    DropdownMenuItem(value: 'Limited Access', child: Text('Limited Access')),
                                  ],
                                  onChanged: (v) {
                                    if (v != null) setState(() => _selectedPreset = v);
                                  },
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      ElevatedButton(
                        onPressed: _submitting ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: DirectorColors.primaryBlue,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: Text(
                          _submitting ? 'Creating...' : 'Create branch',
                          style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700),
                        ),
                      ),
                      const SizedBox(width: 10),
                      ElevatedButton(
                        onPressed: () => Navigator.maybePop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: DirectorColors.chipBlueBg,
                          foregroundColor: DirectorColors.primaryBlue,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                        ),
                        child: const Text('Cancel', style: TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            flex: 1,
            child: DirectorCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    'What happens next',
                    style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: DirectorColors.textDark),
                  ),
                  const SizedBox(height: 16),
                  _buildStepRow(title: 'Branch is created', subtitle: 'It appears in Branches right away', step: 'Step 1'),
                  const Divider(height: 22, color: DirectorColors.divider),
                  _buildStepRow(title: 'Manager is invited', subtitle: 'Assign or invite the manager account', step: 'Step 2'),
                  const Divider(height: 22, color: DirectorColors.divider),
                  _buildStepRow(title: 'Manager completes setup', subtitle: 'Then sends you their first requests', step: 'Step 3'),
                ],
              ),
            ),
          ),
        ],
      )),
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required TextEditingController controller,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontSize: 12.5, fontWeight: FontWeight.w700, color: DirectorColors.textDark)),
        const SizedBox(height: 6),
        Container(
          height: 42,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(color: DirectorColors.inputBorder),
          ),
          child: TextField(
            controller: controller,
            style: const TextStyle(fontSize: 13.5, color: DirectorColors.textDark),
            decoration: InputDecoration(
              hintText: hint,
              hintStyle: const TextStyle(fontSize: 13, color: DirectorColors.textMuted),
              border: InputBorder.none,
              contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildStepRow({required String title, required String subtitle, required String step}) {
    return Row(
      children: [
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w700, color: DirectorColors.textDark)),
              const SizedBox(height: 2),
              Text(subtitle, style: const TextStyle(fontSize: 11.5, color: DirectorColors.textMuted)),
            ],
          ),
        ),
        DirectorPill(text: step, bgColor: DirectorColors.chipBlueBg, textColor: DirectorColors.primaryBlue),
      ],
    );
  }
}
