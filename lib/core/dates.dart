const monthNames = [
  'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
  'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر',
];

const weekdayNames = ['الاتنين', 'الثلاثاء', 'الأربعاء', 'الخميس', 'الجمعة', 'السبت', 'الأحد'];

DateTime dayOnly(DateTime value) => DateTime(value.year, value.month, value.day);

String arabicDate(DateTime value) => '${value.day} ${monthNames[value.month - 1]} ${value.year}';

String shortDate(DateTime value) => '${value.day} ${monthNames[value.month - 1]}';

/// How many whole days from [today] to [target]: negative means in the past.
int daysBetween(DateTime today, DateTime target) =>
    dayOnly(target).difference(dayOnly(today)).inDays;

/// "النهاردة" / "بكرة" / "امبارح" / "من 3 أيام" / "بعد 5 أيام".
String relativeDay(DateTime today, DateTime target) {
  final diff = daysBetween(today, target);
  if (diff == 0) return 'النهاردة';
  if (diff == 1) return 'بكرة';
  if (diff == -1) return 'امبارح';
  if (diff < 0) {
    final n = -diff;
    return n == 2 ? 'من يومين' : 'من $n أيام';
  }
  if (diff == 2) return 'بعد يومين';
  if (diff <= 10) return 'بعد $diff أيام';
  return shortDate(target);
}
