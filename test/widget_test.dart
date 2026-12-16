import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:job_tracker/core/theme.dart';
import 'package:job_tracker/data/models.dart';
import 'package:job_tracker/data/store.dart';
import 'package:job_tracker/ui/screens/home_screen.dart';

DateTime today = DateTime(2026, 12, 16);

JobApplication make({
  String id = 'a1',
  String company = 'فاليو',
  String role = 'مطور Flutter',
  Source source = Source.linkedin,
  AppStatus status = AppStatus.applied,
  DateTime? appliedAt,
  DateTime? followUpAt,
  String notes = '',
  List<StatusChange> history = const [],
}) =>
    JobApplication(
      id: id,
      company: company,
      role: role,
      source: source,
      appliedAt: appliedAt ?? today.subtract(const Duration(days: 3)),
      status: status,
      followUpAt: followUpAt,
      notes: notes,
      history: history,
    );

Widget wrap(AppStore store) => MaterialApp(
      theme: buildTheme(),
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder: (context, child) => Directionality(textDirection: TextDirection.rtl, child: child!),
      home: HomeScreen(store: store),
    );

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  group('store', () {
    test('add schedules a follow-up a week out and records history', () async {
      final store = AppStore()..seed([]);
      final item = await store.add(
        company: ' فاليو ',
        role: ' مطور ',
        source: Source.wuzzuf,
        appliedAt: today,
        status: AppStatus.applied,
      );
      expect(item.company, 'فاليو');
      expect(item.role, 'مطور');
      expect(item.followUpAt, today.add(const Duration(days: 7)));
      expect(item.history.single.status, AppStatus.applied);
    });

    test('a closed status clears the follow-up, reopening sets a new one', () async {
      final store = AppStore()..seed([make(followUpAt: today)]);
      await store.setStatus('a1', AppStatus.offer, now: today);
      expect(store.items.single.followUpAt, isNull);
      expect(store.items.single.history.length, 1);
      await store.setStatus('a1', AppStatus.interview, now: today);
      expect(store.items.single.followUpAt, today.add(const Duration(days: 7)));
    });

    test('setting the same status twice changes nothing', () async {
      final store = AppStore()..seed([make(status: AppStatus.applied)]);
      await store.setStatus('a1', AppStatus.applied, now: today);
      expect(store.items.single.history, isEmpty);
    });

    test('snoozing pushes the follow-up a week past today', () async {
      final store = AppStore()
        ..seed([make(followUpAt: today.subtract(const Duration(days: 9)))]);
      await store.snoozeFollowUp('a1', now: today);
      expect(store.items.single.followUpAt, today.add(const Duration(days: 7)));
    });

    test('due follow-ups include today and late ones, most overdue first', () {
      final store = AppStore()
        ..seed([
          make(id: 'a', followUpAt: today.add(const Duration(days: 3))),
          make(id: 'b', followUpAt: today.subtract(const Duration(days: 4))),
          make(id: 'c', followUpAt: today),
          make(id: 'd', followUpAt: null),
        ]);
      expect(store.dueFollowUps(now: today).map((item) => item.id), ['b', 'c']);
    });

    test('search matches company and role in either script', () {
      final store = AppStore()
        ..seed([make(company: 'Talabat', role: 'Backend'), make(id: 'x', company: 'فوري')]);
      expect(store.search('tala').single.id, 'a1');
      expect(store.search('فوري').single.id, 'x');
      expect(store.search('  ').length, 2);
    });

    test('json round-trips through storage, and corrupt data degrades to empty', () {
      final item = make(status: AppStatus.interview, followUpAt: today, notes: 'HR: منة');
      final restored = JobApplication.fromJson(item.toJson());
      expect(restored.company, item.company);
      expect(restored.status, AppStatus.interview);
      expect(restored.followUpAt, today);
      expect(restored.notes, 'HR: منة');
      expect(AppStore.decode('not json'), isEmpty);
      expect(AppStore.decode(null), isEmpty);
      expect(AppStore.decode('{"a":1}'), isEmpty);
    });

    test('remove deletes only the matching application', () async {
      final store = AppStore()..seed([make(), make(id: 'a2')]);
      await store.remove('a1');
      expect(store.items.single.id, 'a2');
    });
  });

  group('stats', () {
    test('response rate counts any reply, and per-source rates are exact', () {
      final store = AppStore()
        ..seed([
          make(id: '1', source: Source.linkedin, status: AppStatus.applied),
          make(id: '2', source: Source.linkedin, status: AppStatus.interview),
          make(id: '3', source: Source.wuzzuf, status: AppStatus.rejected),
          make(id: '4', source: Source.wuzzuf, status: AppStatus.applied),
        ]);
      final stats = store.stats;
      expect(stats.total, 4);
      expect(stats.responses, 2);
      expect(stats.responsePercent, 50);
      expect(stats.interviews, 1);
      expect(stats.rejections, 1);
      expect(stats.open, 3);
      final linkedin = stats.bySource.firstWhere((row) => row.source == Source.linkedin);
      expect(linkedin.total, 2);
      expect(linkedin.ratePercent, 50);
      final wuzzuf = stats.bySource.firstWhere((row) => row.source == Source.wuzzuf);
      expect(wuzzuf.ratePercent, 50);
    });

    test('an empty store reports zero, not a division error', () {
      final stats = (AppStore()..seed([])).stats;
      expect(stats.responsePercent, 0);
      expect(stats.bySource, isEmpty);
      expect(stats.perMonth, isEmpty);
    });

    test('months are bucketed oldest first', () {
      final store = AppStore()
        ..seed([
          make(id: '1', appliedAt: DateTime(2026, 11, 2)),
          make(id: '2', appliedAt: DateTime(2026, 12, 5)),
          make(id: '3', appliedAt: DateTime(2026, 12, 9)),
        ]);
      expect(store.stats.perMonth, [(2026, 11, 1), (2026, 12, 2)]);
    });
  });

  group('ui', () {
    testWidgets('empty state invites the first application', (tester) async {
      final store = AppStore()..seed([]);
      await tester.pumpWidget(wrap(store));
      await tester.pumpAndSettle();
      expect(find.text('لسه مفيش تقديمات'), findsOneWidget);
      expect(find.text('تقديم جديد'), findsOneWidget);
    });

    testWidgets('applications render with company, role and status', (tester) async {
      final store = AppStore()
        ..seed([
          make(company: 'فاليو', role: 'مطور Flutter', status: AppStatus.interview,
              followUpAt: today.add(const Duration(days: 2))),
        ]);
      await tester.pumpWidget(wrap(store));
      await tester.pumpAndSettle();
      expect(find.text('فاليو'), findsOneWidget);
      expect(find.text('مطور Flutter'), findsOneWidget);
      expect(find.text('مقابلة'), findsWidgets);
      expect(find.text('متابعة بعد يومين'), findsOneWidget);
    });

    testWidgets('the follow-up tab shows due applications and can snooze them',
        (tester) async {
      final store = AppStore()
        ..seed([make(company: 'طلبات', followUpAt: today.subtract(const Duration(days: 2)))]);
      await tester.pumpWidget(wrap(store));
      await tester.pumpAndSettle();
      await tester.tap(find.text('المتابعة'));
      await tester.pumpAndSettle();
      expect(find.text('مستنية منك دلوقتي'), findsOneWidget);
      expect(find.text('طلبات'), findsOneWidget);
      await tester.tap(find.text('اتابعت — بعد أسبوع'));
      await tester.pumpAndSettle();
      expect(store.items.single.followUpAt, today.add(const Duration(days: 7)));
      expect(find.text('مستنية منك دلوقتي'), findsNothing);
    });

    testWidgets('stats tab shows the response rate', (tester) async {
      final store = AppStore()
        ..seed([
          make(id: '1', status: AppStatus.applied),
          make(id: '2', status: AppStatus.offer),
        ]);
      await tester.pumpWidget(wrap(store));
      await tester.pumpAndSettle();
      await tester.tap(find.text('إحصائيات'));
      await tester.pumpAndSettle();
      expect(find.text('نسبة الردود'), findsOneWidget);
      expect(find.text('50%'), findsOneWidget);
    });

    testWidgets('dark mode toggle repaints without losing the list', (tester) async {
      final store = AppStore()..seed([make(company: 'فوري')]);
      await tester.pumpWidget(wrap(store));
      await tester.pumpAndSettle();
      await tester.tap(find.byTooltip('وضع الليل'));
      await tester.pumpAndSettle();
      expect(store.dark, isTrue);
      expect(find.text('فوري'), findsOneWidget);
    });
  });
}
