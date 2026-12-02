/// Where someone wants to work, picked on the region step after the quiz.
///
/// Deliberately coarse: a province-level area, never a location. It is only
/// used to choose which pay range to show, and it stays on the device (see
/// docs/salary-data.md, POPIA). The order here is the order on screen.
enum Region {
  gauteng('gauteng'),
  westernCape('western_cape'),
  kwazuluNatal('kwazulu_natal'),
  otherSa('other_sa'),
  remote('remote'),
  notSure('not_sure');

  const Region(this.id);

  /// The id used in assets/roles/roles.json, the copy file and on the
  /// device. Never rename one: stored choices would stop being read.
  final String id;

  /// The region with this [id], or null for null or an unknown id (for
  /// example a value stored by a newer version of the app).
  static Region? fromId(String? id) {
    for (final region in values) {
      if (region.id == id) return region;
    }
    return null;
  }
}
