/// One day's puzzle: a level plus the law that rules it that day.
class DailyPuzzle {
  const DailyPuzzle({
    required this.assetPath,
    required this.lawAr,
    required this.lawEn,
  });

  final String assetPath;

  /// The law that changes from day to day, written for the player.
  final String lawAr;
  final String lawEn;

  String law(bool isArabic) => isArabic ? lawAr : lawEn;
}

/// The daily challenge: the same puzzle under the same law for everyone,
/// chosen by the calendar day so two players can compare answers.
class DailyChallenge {
  const DailyChallenge({this.pool = defaultPool});

  /// Grows as more daily laws are written. The law lives inside each level's
  /// own JSON rules, so adding an entry is adding one file.
  static const List<DailyPuzzle> defaultPool = [
    DailyPuzzle(
      assetPath: 'assets/levels/04_daily.json',
      lawAr: 'الشعاع ينعكس مرتين بس',
      lawEn: 'The beam may bounce twice only',
    ),
    DailyPuzzle(
      assetPath: 'assets/levels/05_daily_colour.json',
      lawAr: 'المرايا تعكس لون واحد بس',
      lawEn: 'Mirrors reflect one colour only',
    ),
    DailyPuzzle(
      assetPath: 'assets/levels/06_daily_push.json',
      lawAr: 'البلوكات تتحرك بس وهي مضاءة',
      lawEn: 'Stones move only while lit',
    ),
  ];

  final List<DailyPuzzle> pool;

  /// Days are counted in UTC, so the puzzle flips at one agreed moment for
  /// everyone rather than at each player's midnight.
  static int dayNumber(DateTime date) {
    final utc = DateTime.utc(date.year, date.month, date.day);
    return utc.millisecondsSinceEpoch ~/ Duration.millisecondsPerDay;
  }

  DailyPuzzle forDate(DateTime date) {
    if (pool.isEmpty) {
      throw StateError('the daily pool is empty');
    }
    return pool[dayNumber(date) % pool.length];
  }

  DailyPuzzle today() => forDate(DateTime.now().toUtc());
}
