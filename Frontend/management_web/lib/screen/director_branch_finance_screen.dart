import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorBranchFinanceScreen extends StatelessWidget {
  const DirectorBranchFinanceScreen({super.key});

  static const _tabs = [
    'Overview',
    'Teachers',
    'Students',
    'Finance',
    'Permissions',
  ];

  static const _grades = [
    (label: 'Grade 7', pct: 0.95, text: '95%', low: false),
    (label: 'Grade 8', pct: 0.94, text: '94%', low: false),
    (label: 'Grade 9', pct: 0.92, text: '92%', low: false),
    (label: 'Grade 10', pct: 0.93, text: '93%', low: false),
    (label: 'Grade 11', pct: 0.91, text: '91%', low: false),
    (label: 'Grade 12', pct: 0.88, text: '88%', low: true),
  ];

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Branches',
      title: 'Phnom Penh Central',
      subtitle: 'Branches / Phnom Penh Central',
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
          'View as Branch Manager',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            children: _tabs.map((tab) {
              final selected = tab == 'Finance';
              return Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: selected ? DirectorColors.primaryBlue : Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: selected
                      ? null
                      : Border.all(color: DirectorColors.inputBorder),
                ),
                child: Text(
                  tab,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: selected ? Colors.white : DirectorColors.textDark,
                  ),
                ),
              );
            }).toList(),
          ),
          const SizedBox(height: 18),
          const Row(
            children: [
              Expanded(
                child: DirectorKpiCard(
                  label: 'Fees collected',
                  value: '\$66,200',
                  delta: '+3.8%',
                  deltaContext: 'this month',
                  deltaBg: DirectorColors.greenBg,
                  deltaText: DirectorColors.greenText,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: DirectorKpiCard(
                  label: 'Outstanding',
                  value: '\$5,100',
                  delta: '-\$600',
                  deltaContext: 'vs last month',
                  deltaBg: DirectorColors.greenBg,
                  deltaText: DirectorColors.greenText,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: DirectorKpiCard(
                  label: 'Collection rate',
                  value: '93%',
                  delta: '+1 pt',
                  deltaContext: 'this month',
                  deltaBg: DirectorColors.greenBg,
                  deltaText: DirectorColors.greenText,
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
                  'Fees by grade level',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: DirectorColors.textDark,
                  ),
                ),
                const SizedBox(height: 16),
                ..._grades.map((g) {
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 14),
                    child: Row(
                      children: [
                        SizedBox(
                          width: 100,
                          child: Text(
                            g.label,
                            style: const TextStyle(
                              fontSize: 13,
                              color: DirectorColors.textDark,
                            ),
                          ),
                        ),
                        Expanded(
                          child: DirectorProgressBar(
                            progress: g.pct,
                            color: g.low
                                ? DirectorColors.redText
                                : DirectorColors.primaryBlue,
                          ),
                        ),
                        const SizedBox(width: 24),
                        SizedBox(
                          width: 36,
                          child: Text(
                            g.text,
                            textAlign: TextAlign.right,
                            style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: DirectorColors.textDark,
                            ),
                          ),
                        ),
                      ],
                    ),
                  );
                }),
              ],
            ),
          ),
        ],
      ),
    );
  }
}