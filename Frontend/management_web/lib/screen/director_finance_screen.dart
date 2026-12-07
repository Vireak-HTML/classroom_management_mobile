import 'package:material_ui/material_ui.dart';
import 'director_shell.dart';

class DirectorFinanceScreen extends StatelessWidget {
  const DirectorFinanceScreen({super.key});

  static const _monthlyFees = [
    (month: 'Jun', amount: 152, label: '152k'),
    (month: 'Jul', amount: 168, label: '168k'),
    (month: 'Aug', amount: 171, label: '171k'),
    (month: 'Sep', amount: 176, label: '176k'),
    (month: 'Oct', amount: 181, label: '181k'),
    (month: 'Nov', amount: 186, label: '186k'),
  ];

  static const _branchFinance = [
    (
      branch: 'Phnom Penh Central',
      collected: '\$66,200',
      outstanding: '\$5,100',
      rate: 0.93,
      rateLabel: '93%',
      low: false,
    ),
    (
      branch: 'Siem Reap',
      collected: '\$47,100',
      outstanding: '\$9,800',
      rate: 0.83,
      rateLabel: '83%',
      low: true,
    ),
    (
      branch: 'Battambang',
      collected: '\$38,900',
      outstanding: '\$7,300',
      rate: 0.84,
      rateLabel: '84%',
      low: true,
    ),
    (
      branch: 'Sihanoukville',
      collected: '\$34,200',
      outstanding: '\$2,700',
      rate: 0.93,
      rateLabel: '93%',
      low: false,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return DirectorShell(
      activeNav: 'Finance',
      title: 'Finance',
      subtitle: 'Fees and expenses · Nov 2026',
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
          'Export finance report',
          style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600),
        ),
      ),
      child: Column(
        children: [
          const Row(
            children: [
              Expanded(
                child: DirectorKpiCard(
                  label: 'Fees collected',
                  value: '\$186,400',
                  delta: '+4.1%',
                  deltaContext: 'this month',
                  deltaBg: DirectorColors.greenBg,
                  deltaText: DirectorColors.greenText,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: DirectorKpiCard(
                  label: 'Outstanding',
                  value: '\$24,900',
                  delta: '-\$3,200',
                  deltaContext: 'vs last month',
                  deltaBg: DirectorColors.greenBg,
                  deltaText: DirectorColors.greenText,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: DirectorKpiCard(
                  label: 'Collection rate',
                  value: '88%',
                  delta: '+2 pts',
                  deltaContext: 'this month',
                  deltaBg: DirectorColors.greenBg,
                  deltaText: DirectorColors.greenText,
                ),
              ),
              SizedBox(width: 16),
              Expanded(
                child: DirectorKpiCard(
                  label: 'Expenses',
                  value: '\$142,000',
                  delta: '+1.8%',
                  deltaContext: 'this month',
                  deltaBg: DirectorColors.redBg,
                  deltaText: DirectorColors.redText,
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                flex: 2,
                child: DirectorCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Fees collected, last 6 months',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      const SizedBox(height: 24),
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.end,
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: _monthlyFees.map((m) {
                          final barH = (m.amount / 186) * 140;
                          return Column(
                            children: [
                              Text(
                                m.label,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                              const SizedBox(height: 6),
                              Container(
                                width: 44,
                                height: barH,
                                decoration: BoxDecoration(
                                  color: DirectorColors.primaryBlue,
                                  borderRadius: BorderRadius.circular(6),
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                m.month,
                                style: const TextStyle(
                                  fontSize: 11,
                                  color: DirectorColors.textMuted,
                                ),
                              ),
                            ],
                          );
                        }).toList(),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                flex: 1,
                child: DirectorCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'Needs follow-up',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textDark,
                        ),
                      ),
                      SizedBox(height: 16),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Siem Reap outstanding fees',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: DirectorColors.textDark,
                                  ),
                                ),
                                Text(
                                  '\$9,800 overdue',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: DirectorColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          DirectorPill(
                            text: 'High',
                            bgColor: DirectorColors.redBg,
                            textColor: DirectorColors.redText,
                          ),
                        ],
                      ),
                      Divider(height: 24, color: DirectorColors.divider),
                      Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'Battambang outstanding fees',
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w700,
                                    color: DirectorColors.textDark,
                                  ),
                                ),
                                Text(
                                  '\$7,300 overdue',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    color: DirectorColors.textMuted,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          DirectorPill(
                            text: 'Medium',
                            bgColor: DirectorColors.amberBg,
                            textColor: DirectorColors.amberText,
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
                  'By branch',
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
                      flex: 3,
                      child: Text(
                        'BRANCH',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textMuted,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        'COLLECTED',
                        style: TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                          color: DirectorColors.textMuted,
                        ),
                      ),
                    ),
                    Expanded(
                      flex: 2,
                      child: Text(
                        'OUTSTANDING',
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
                        'COLLECTION RATE',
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
                ..._branchFinance.map((b) {
                  return Column(
                    children: [
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          children: [
                            Expanded(
                              flex: 3,
                              child: Text(
                                b.branch,
                                style: const TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                b.collected,
                                style: const TextStyle(
                                  fontSize: 13,
                                  color: DirectorColors.textDark,
                                ),
                              ),
                            ),
                            Expanded(
                              flex: 2,
                              child: Text(
                                b.outstanding,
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
                                  Expanded(
                                    child: DirectorProgressBar(
                                      progress: b.rate,
                                      color: b.low
                                          ? DirectorColors.redText
                                          : DirectorColors.primaryBlue,
                                    ),
                                  ),
                                  const SizedBox(width: 10),
                                  Text(
                                    b.rateLabel,
                                    style: const TextStyle(
                                      fontSize: 12.5,
                                      color: DirectorColors.textDark,
                                    ),
                                  ),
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
}