/// Entry-level pay for a role, as stored in assets/roles/roles.json.
///
/// Pure Dart, so it can be unit tested and reused by the web app. How the
/// numbers are researched and why they are rough: docs/salary-data.md.
library;

import 'region.dart';

/// A monthly pay range in whole rands, [low] below [high].
///
/// A rounded spread of entry-level averages from several sources, not real
/// pay percentiles, so it is shown as "about R… to R…".
class SalaryRange {
  const SalaryRange(this.low, this.high);

  final int low;
  final int high;

  @override
  bool operator ==(Object other) =>
      other is SalaryRange && other.low == low && other.high == high;

  @override
  int get hashCode => Object.hash(low, high);

  @override
  String toString() => 'SalaryRange($low, $high)';
}

/// Where a range came from: a publisher name and the page that was read.
class SalarySource {
  const SalarySource({required this.name, required this.url});

  final String name;
  final String url;
}

/// The month the sources were last checked.
typedef YearMonth = ({int year, int month});

/// A role's pay: either sourced, or explicitly not sourced yet.
///
/// Sealed, so a screen must handle both cases: a `switch` that forgets
/// [SalaryNotYetSourced] doesn't compile.
sealed class RoleSalary {
  const RoleSalary();
}

/// Pay backed by at least two publishers.
class SourcedSalary extends RoleSalary {
  const SourcedSalary({
    required this.national,
    required this.byRegion,
    required this.sources,
    required this.checked,
  });

  /// The range for South Africa as a whole. Always present.
  final SalaryRange national;

  /// Ranges for regions with their own sourced data. Most regions have
  /// none, and fall back to [national].
  final Map<Region, SalaryRange> byRegion;

  final List<SalarySource> sources;
  final YearMonth checked;
}

/// No two decent sources were found yet. The app shows "Pay range coming
/// soon" and never a made-up number.
class SalaryNotYetSourced extends RoleSalary {
  const SalaryNotYetSourced();
}

/// The range to show for one role and region.
class PayForRegion {
  const PayForRegion({
    required this.range,
    required this.isRegional,
    required this.region,
    required this.salary,
  });

  final SalaryRange range;

  /// True when [range] is the region's own range. False when it is the
  /// national range, so the screen says we lack data for that area.
  final bool isRegional;

  /// The region asked about, or null if the person skipped the question.
  final Region? region;

  /// For the "Checked … · sources" line.
  final SourcedSalary salary;
}

/// The range to show for [salary] in [region]: the region's own range if
/// there is one, otherwise the national range. Null when the role is not
/// sourced yet.
PayForRegion? payFor(RoleSalary salary, Region? region) {
  switch (salary) {
    case SalaryNotYetSourced():
      return null;
    case SourcedSalary():
      final regional = region == null ? null : salary.byRegion[region];
      return PayForRegion(
        range: regional ?? salary.national,
        isRegional: regional != null,
        region: region,
        salary: salary,
      );
  }
}
