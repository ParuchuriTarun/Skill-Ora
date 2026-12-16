/// Calculates how much lifetime a learner has already spent scrolling on
/// their phone and how much future life they can reclaim with Skill Ora.
class ScreenTimeImpact {
  ScreenTimeImpact({
    required int age,
    required int dailyWasteMinutes,
  })  : age = age.clamp(minAge, maxAge),
        dailyWasteMinutes = dailyWasteMinutes.clamp(
          minDailyWasteMinutes,
          maxDailyWasteMinutes,
        );

  static const int minAge = 8;
  static const int maxAge = 100;
  static const int minDailyWasteMinutes = 15;
  static const int maxDailyWasteMinutes = 720;
  static const int defaultDailyWasteMinutes = 240; // 4h/day
  static const int smartphoneStartAge = 12;
  static const int baselineLifespanYears = 80;
  static const double reclaimFraction = 0.75;

  final int age;
  final int dailyWasteMinutes;

  double get hoursPerDay => dailyWasteMinutes / 60.0;

  /// Estimated years of active smartphone scrolling so far.
  int get activePhoneYears =>
      age > smartphoneStartAge ? (age - smartphoneStartAge) : 1;

  /// Expected remaining years of life used for lifetime savings projection.
  int get remainingYears =>
      (age >= 75 ? age + 10 : baselineLifespanYears) - age;

  double get yearlyWasteHours => hoursPerDay * 365.25;

  double get alreadyWastedHours => yearlyWasteHours * activePhoneYears;

  double get alreadyWastedDays => alreadyWastedHours / 24.0;

  double get alreadyWastedYears => alreadyWastedDays / 365.25;

  int get savedMinutesPerDay => (dailyWasteMinutes * reclaimFraction).round();

  double get savedHoursPerYear => (savedMinutesPerDay / 60.0) * 365.25;

  double get savedDaysPerYear => savedHoursPerYear / 24.0;

  double get savedHoursLifetime => savedHoursPerYear * remainingYears;

  double get savedDaysLifetime => savedHoursLifetime / 24.0;

  double get savedYearsLifetime => savedDaysLifetime / 365.25;

  static String formatDailyDuration(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }

  static String formatDailyHoursSaved(int minutes) {
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '$m mins / day';
    if (m == 0) return '$h ${h == 1 ? 'hr' : 'hrs'} / day';
    final hrs = (minutes / 60.0).toStringAsFixed(1);
    return '$hrs hrs / day';
  }

  static String formatHeadlineDuration(double totalHours) {
    final days = totalHours / 24.0;
    final years = days / 365.25;
    if (years >= 1.0) {
      final rounded = years.toStringAsFixed(1);
      return rounded == '1.0' ? '1.0 year' : '$rounded years';
    }
    if (days >= 1.0) {
      final roundedDays = days.round();
      return roundedDays == 1 ? '1 day' : '$roundedDays days';
    }
    final roundedHrs = totalHours.round();
    return roundedHrs == 1 ? '1 hr' : '$roundedHrs hrs';
  }
}
