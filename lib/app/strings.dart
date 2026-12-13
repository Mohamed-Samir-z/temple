/// The game speaks only when it must: menus and labels. Play itself is
/// wordless. Arabic first, English one tap away.
class Strings {
  const Strings(this.isArabic);

  final bool isArabic;

  static const Strings ar = Strings(true);
  static const Strings en = Strings(false);

  String get appName => isArabic ? 'معبد' : 'Temple';
  String get tagline => isArabic ? 'ضوء وظل' : 'Light and shadow';
  String get play => isArabic ? 'ابدأ' : 'Begin';
  String get daily => isArabic ? 'تحدي اليوم' : 'Daily';
  String get levels => isArabic ? 'المراحل' : 'Levels';
  String get reset => isArabic ? 'إعادة' : 'Reset';
  String get next => isArabic ? 'التالي' : 'Next';
  String get replay => isArabic ? 'من جديد' : 'Again';
  String get sound => isArabic ? 'الصوت' : 'Sound';
  String get moves => isArabic ? 'حركات' : 'moves';
  String get best => isArabic ? 'الأفضل' : 'best';
  String get locked => isArabic ? 'مقفولة' : 'Locked';
  String get solved => isArabic ? 'الباب اتفتح' : 'The gate opens';
  String get hint => isArabic ? 'اضغط على المرآة تلفها' : 'Tap a mirror to turn it';
  String get language => isArabic ? 'EN' : 'ع';

  String levelTitle(String titleAr, String titleEn) =>
      isArabic ? titleAr : titleEn;

  String starLabel(int stars) => isArabic ? '$stars من 3' : '$stars of 3';
}
