import '../data/models.dart';

class SourceStat {
  const SourceStat({required this.source, required this.total, required this.responses});

  final String source;
  final int total;
  final int responses;

  int get ratePercent => total == 0 ? 0 : ((responses * 100) / total).round();
}

class Stats {
  const Stats({
    required this.total,
    required this.responses,
    required this.interviews,
    required this.offers,
    required this.rejections,
    required this.open,
    required this.dueFollowUps,
    required this.bySource,
    required this.perMonth,
  });

  final int total;
  final int responses;
  final int interviews;
  final int offers;
  final int rejections;
  final int open;
  final int dueFollowUps;

  /// One row per source that actually has applications, busiest first.
  final List<SourceStat> bySource;

  /// Applications per month, oldest first, as (year, month, count).
  final List<(int, int, int)> perMonth;

  int get responsePercent => total == 0 ? 0 : ((responses * 100) / total).round();

  static Stats from(List<JobApplication> items, DateTime today) {
    final responses = items.where((item) => item.status.isResponse).length;
    final interviews = items
        .where((item) => item.status == AppStatus.interview || item.status == AppStatus.offer)
        .length;
    final offers = items.where((item) => item.status == AppStatus.offer).length;
    final rejections = items.where((item) => item.status == AppStatus.rejected).length;
    final open = items.where((item) => item.isOpen).length;
    final due = items.where((item) => item.followUpAt != null && !item.followUpAt!.isAfter(today)).length;

    final groups = <String, List<JobApplication>>{};
    for (final item in items) {
      groups.putIfAbsent(item.source, () => []).add(item);
    }
    final bySource = groups.entries
        .map((entry) => SourceStat(
              source: entry.key,
              total: entry.value.length,
              responses: entry.value.where((item) => item.status.isResponse).length,
            ))
        .toList()
      ..sort((a, b) => a.total == b.total ? a.source.compareTo(b.source) : b.total.compareTo(a.total));

    final buckets = <String, (int, int, int)>{};
    for (final item in items) {
      final key = '${item.appliedAt.year}-${item.appliedAt.month}';
      final current = buckets[key];
      buckets[key] = (item.appliedAt.year, item.appliedAt.month, (current?.$3 ?? 0) + 1);
    }
    final perMonth = buckets.values.toList()
      ..sort((a, b) => a.$1 == b.$1 ? a.$2.compareTo(b.$2) : a.$1.compareTo(b.$1));

    return Stats(
      total: items.length,
      responses: responses,
      interviews: interviews,
      offers: offers,
      rejections: rejections,
      open: open,
      dueFollowUps: due,
      bySource: bySource,
      perMonth: perMonth,
    );
  }
}
