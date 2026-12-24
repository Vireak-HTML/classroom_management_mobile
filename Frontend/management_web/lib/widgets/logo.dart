import 'package:material_ui/material_ui.dart';

import '../core/theme.dart';

class Logo extends StatelessWidget {
  final bool withName;
  final Color color;
  final Color background;

  const Logo({super.key, this.withName = true, this.color = AppColors.text, this.background = AppColors.primary});

  @override
  Widget build(BuildContext context) => Row(
        mainAxisSize: MainAxisSize.min,
        spacing: 10,
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(10)),
            child: Icon(
              Icons.school_rounded,
              color: background == AppColors.primary ? Colors.white : AppColors.primary,
              size: 20,
            ),
          ),
          if (withName) Text('ClassMaster', style: AppText.heading.copyWith(color: color)),
        ],
      );
}
