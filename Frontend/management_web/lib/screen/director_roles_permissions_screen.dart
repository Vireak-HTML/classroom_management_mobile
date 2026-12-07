import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class PermissionRowModel {
  final String name;
  final bool directorEnabled;
  final String directorScope;
  bool managerEnabled;
  final String? managerScope;

  PermissionRowModel({
    required this.name,
    required this.directorEnabled,
    required this.directorScope,
    required this.managerEnabled,
    this.managerScope,
  });
}

class DirectorRolesPermissionsScreen extends StatefulWidget {
  const DirectorRolesPermissionsScreen({super.key});

  @override
  State<DirectorRolesPermissionsScreen> createState() =>
      _DirectorRolesPermissionsScreenState();
}

class _DirectorRolesPermissionsScreenState
    extends State<DirectorRolesPermissionsScreen> {
  final List<PermissionRowModel> _permissions = [
    PermissionRowModel(
      name: 'View school-wide dashboard',
      directorEnabled: true,
      directorScope: 'All branches',
      managerEnabled: false,
    ),
    PermissionRowModel(
      name: 'View branch dashboard',
      directorEnabled: true,
      directorScope: 'All branches',
      managerEnabled: true,
      managerScope: 'Own branch',
    ),
    PermissionRowModel(
      name: 'Create and edit branches',
      directorEnabled: true,
      directorScope: 'All branches',
      managerEnabled: false,
    ),
    PermissionRowModel(
      name: 'Manage teachers and staff',
      directorEnabled: true,
      directorScope: 'All branches',
      managerEnabled: true,
      managerScope: 'Own branch',
    ),
    PermissionRowModel(
      name: 'Hire new teachers',
      directorEnabled: true,
      directorScope: 'All branches',
      managerEnabled: false,
    ),
    PermissionRowModel(
      name: 'Manage students and enrollment',
      directorEnabled: true,
      directorScope: 'All branches',
      managerEnabled: true,
      managerScope: 'Own branch',
    ),
    PermissionRowModel(
      name: 'Create classes and schedules',
      directorEnabled: true,
      directorScope: 'All branches',
      managerEnabled: true,
      managerScope: 'Own branch',
    ),
    PermissionRowModel(
      name: 'Approve or reject requests',
      directorEnabled: true,
      directorScope: 'All branches',
      managerEnabled: false,
    ),
    PermissionRowModel(
      name: 'View finance',
      directorEnabled: true,
      directorScope: 'All branches',
      managerEnabled: true,
      managerScope: 'View only',
    ),
    PermissionRowModel(
      name: 'Edit fee structure',
      directorEnabled: true,
      directorScope: 'All branches',
      managerEnabled: false,
    ),
    PermissionRowModel(
      name: 'Send announcements',
      directorEnabled: true,
      directorScope: 'All branches',
      managerEnabled: true,
      managerScope: 'Own branch',
    ),
    PermissionRowModel(
      name: 'Manage roles and permissions',
      directorEnabled: true,
      directorScope: 'All branches',
      managerEnabled: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Roles & Permissions',
      title: 'Roles & Permissions',
      subtitle: 'Decide what each web role can see and do',
      headerAction: ElevatedButton(
        onPressed: () {},
        style: ElevatedButton.styleFrom(
          backgroundColor: DirectorColors.primaryBlue,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
        child: const Text(
          'Save changes',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      child: Column(
        children: [
          const Row(
            children: [
              Expanded(
                child: DirectorCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'School Director',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Oversees every branch. Full access, and the only role that approves requests and changes permissions.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: DirectorColors.textMuted,
                          height: 1.4,
                        ),
                      ),
                      SizedBox(height: 14),
                      Row(
                        children: [
                          DirectorPill(
                            text: 'All branches',
                            bgColor: DirectorColors.chipBlueBg,
                            textColor: DirectorColors.primaryBlue,
                          ),
                          SizedBox(width: 8),
                          DirectorPill(
                            text: '1 user',
                            bgColor: DirectorColors.greenBg,
                            textColor: DirectorColors.greenText,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: DirectorCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Branch Manager',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'Runs one branch. Sees only that branch, and sends hiring, leave and budget requests to the Director.',
                        style: TextStyle(
                          fontSize: 12.5,
                          color: DirectorColors.textMuted,
                          height: 1.4,
                        ),
                      ),
                      SizedBox(height: 14),
                      Row(
                        children: [
                          DirectorPill(
                            text: 'Own branch only',
                            bgColor: DirectorColors.amberBg,
                            textColor: DirectorColors.amberText,
                          ),
                          SizedBox(width: 8),
                          DirectorPill(
                            text: '4 users',
                            bgColor: DirectorColors.greenBg,
                            textColor: DirectorColors.greenText,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          DirectorCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Permissions',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: DirectorColors.textDark,
                  ),
                ),
                const SizedBox(height: 16),
                const Row(
                  children: [
                    Expanded(
                      flex: 4,
                      child: Text(
                        'PERMISSION',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textMuted,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        'SCHOOL DIRECTOR',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textMuted,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 3,
                      child: Text(
                        'BRANCH MANAGER',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textMuted,
                        ),
                      ),
                    ),
                  ],
                ),
                const Divider(height: 18, color: DirectorColors.divider),
                ..._permissions.map((p) {
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 4,
                              child: Text(
                                p.name,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Row(
                                children: [
                                  _buildCheckbox(p.directorEnabled, null),
                                  const SizedBox(width: 10),
                                  DirectorPill(
                                    text: p.directorScope,
                                    bgColor: DirectorColors.chipBlueBg,
                                    textColor: DirectorColors.primaryBlue,
                                  ),
                                ],
                              ),
                            ),
                            Expanded(
                              flex: 3,
                              child: Row(
                                children: [
                                  _buildCheckbox(
                                    p.managerEnabled,
                                    () => setState(
                                      () =>
                                          p.managerEnabled = !p.managerEnabled,
                                    ),
                                  ),
                                  if (p.managerEnabled &&
                                      p.managerScope != null) ...[
                                    const SizedBox(width: 10),
                                    DirectorPill(
                                      text: p.managerScope!,
                                      bgColor: DirectorColors.chipBlueBg,
                                      textColor: DirectorColors.primaryBlue,
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const Divider(height: 8, color: DirectorColors.divider),
                    ],
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCheckbox(bool checked, VoidCallback? onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 20,
        height: 20,
        decoration: BoxDecoration(
          color: checked ? DirectorColors.primaryBlue : Colors.white,
          borderRadius: BorderRadius.circular(5),
          border: Border.all(
            color: checked
                ? DirectorColors.primaryBlue
                : DirectorColors.textMuted,
            width: 1.5,
          ),
        ),
        child: checked
            ? const Icon(Icons.check_rounded, color: Colors.white, size: 14)
            : null,
      ),
    );
  }
}