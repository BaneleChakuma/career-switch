import 'package:material_ui/material_ui.dart';

import '../../../theme/app_theme.dart';
import '../domain/pay_copy.dart';
import '../domain/region.dart';
import '../domain/salary.dart';

/// A role's typical starting pay, as docs/salary-data.md says to show it:
/// the range, when and where it was checked, the national-range note when
/// the region has no data of its own, and the disclaimer. A role that
/// isn't sourced yet shows "Pay range coming soon", never a number.
///
/// Read by screen readers as one piece, so the range and its caveats are
/// never heard apart.
class PayLines extends StatelessWidget {
  const PayLines({
    super.key,
    required this.salary,
    required this.region,
    required this.copy,
  });

  final RoleSalary salary;
  final Region? region;
  final PayLinesCopy copy;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;
    final pay = payFor(salary, region);

    final List<Widget> lines;
    if (pay == null) {
      lines = [Text(copy.comingSoon, style: textTheme.bodySmall)];
    } else {
      lines = [
        Text(
          copy.typicalRange(pay.range),
          style: textTheme.bodyMedium?.copyWith(color: AppColors.ink),
        ),
        Text(copy.checkedLine(pay.salary), style: textTheme.bodySmall),
        if (!pay.isRegional)
          Text(copy.nationalFallbackNote, style: textTheme.bodySmall),
        Text(copy.disclaimer, style: textTheme.bodySmall),
      ];
    }

    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: lines,
      ),
    );
  }
}
