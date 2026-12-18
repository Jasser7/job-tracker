import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/stats.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../widgets/application_card.dart';
import 'detail_screen.dart';
import 'editor_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.store, this.initialTab = 0});

  final AppStore store;
  final int initialTab;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late int _tab = widget.initialTab;
  AppStatus? _filter;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  void _openEditor() => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => EditorScreen(store: widget.store),
      ));

  void _openDetail(String id) => Navigator.of(context).push(MaterialPageRoute(
        builder: (_) => DetailScreen(store: widget.store, id: id),
      ));

  @override
  Widget build(BuildContext context) {
    final store = widget.store;
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final stats = store.stats;
        final dark = Theme.of(context).brightness == Brightness.dark;
        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: Column(
              children: [
                _header(context, stats),
                Expanded(
                  child: IndexedStack(
                    index: _tab,
                    children: [
                      _applicationsTab(context, dark),
                      _followUpsTab(context, dark),
                      _statsTab(context, dark, stats),
                    ],
                  ),
                ),
              ],
            ),
          ),
          floatingActionButton: _tab == 2
              ? null
              : FloatingActionButton.extended(
                  onPressed: _openEditor,
                  backgroundColor: Palette.brand,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.add_rounded, size: 20),
                  label: const Text('تقديم جديد',
                      style: TextStyle(fontFamily: 'PlexArabic', fontWeight: FontWeight.w600)),
                ),
          bottomNavigationBar: NavigationBar(
            selectedIndex: _tab,
            onDestinationSelected: (index) => setState(() => _tab = index),
            backgroundColor: dark ? Palette.darkSurface : Palette.surface,
            indicatorColor: dark ? const Color(0xFF24303E) : Palette.brandSoft,
            height: 66,
            labelBehavior: NavigationDestinationLabelBehavior.alwaysShow,
            destinations: const [
              NavigationDestination(
                icon: Icon(Icons.list_alt_rounded, size: 20),
                label: 'التقديمات',
              ),
              NavigationDestination(
                icon: Icon(Icons.notifications_active_outlined, size: 20),
                label: 'المتابعة',
              ),
              NavigationDestination(
                icon: Icon(Icons.bar_chart_rounded, size: 20),
                label: 'إحصائيات',
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _header(BuildContext context, Stats stats) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final muted = dark ? Palette.darkMuted : Palette.muted;
    final titles = ['التقديمات', 'المتابعة', 'إحصائيات'];
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titles[_tab], style: Theme.of(context).textTheme.headlineMedium),
                const SizedBox(height: 2),
                Text(
                  _tab == 1 && stats.dueFollowUps > 0
                      ? '${stats.dueFollowUps} متابعة مستنية منك'
                      : arabicDate(widget.store.today),
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted),
                ),
              ],
            ),
          ),
          IconButton(
            tooltip: dark ? 'وضع النهار' : 'وضع الليل',
            icon: Icon(dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined, size: 20),
            onPressed: () => widget.store.setDark(!dark),
          ),
        ],
      ),
    );
  }

  Widget _applicationsTab(BuildContext context, bool dark) {
    final store = widget.store;
    final filtered = store.search(_search.text).where((item) {
      if (_filter == null) return true;
      if (_filter == AppStatus.responded) return item.status.isResponse;
      return item.status == _filter;
    }).toList();
    final line = dark ? Palette.darkLine : Palette.line;

    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
          child: TextField(
            controller: _search,
            onChanged: (_) => setState(() {}),
            style: Theme.of(context).textTheme.bodyLarge,
            decoration: InputDecoration(
              hintText: 'دوّر على شركة أو وظيفة',
              prefixIcon: const Icon(Icons.search_rounded, size: 19),
              isDense: true,
              fillColor: dark ? Palette.darkSurface : Palette.surface,
            ),
          ),
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 34,
          child: ListView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            children: [
              _filterChip('الكل', _filter == null, () => setState(() => _filter = null), dark),
              _filterChip('ردّوا', _filter == AppStatus.responded,
                  () => setState(() => _filter = AppStatus.responded), dark),
              _filterChip('مقابلة', _filter == AppStatus.interview,
                  () => setState(() => _filter = AppStatus.interview), dark),
              _filterChip('عرض', _filter == AppStatus.offer,
                  () => setState(() => _filter = AppStatus.offer), dark),
              _filterChip('رفض', _filter == AppStatus.rejected,
                  () => setState(() => _filter = AppStatus.rejected), dark),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Expanded(
          child: filtered.isEmpty
              ? _empty(
                  context,
                  icon: Icons.work_outline_rounded,
                  title: store.items.isEmpty ? 'لسه مفيش تقديمات' : 'مفيش نتايج للفلتر ده',
                  body: store.items.isEmpty
                      ? 'ابدأ بأول تقديم وشوف الردود والمتابعات في مكان واحد.'
                      : 'جرّب فلتر تاني أو دوّر باسم تاني.',
                  actionLabel: store.items.isEmpty ? 'أضف أول تقديم' : null,
                  onAction: store.items.isEmpty ? _openEditor : null,
                )
              : ListView.separated(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 96),
                  itemCount: filtered.length,
                  separatorBuilder: (_, _) => const SizedBox(height: 9),
                  itemBuilder: (context, index) {
                    final item = filtered[index];
                    return ApplicationCard(
                      item: item,
                      today: store.today,
                      onTap: () => _openDetail(item.id),
                    );
                  },
                ),
        ),
        Container(height: 1, color: line),
      ],
    );
  }

  Widget _followUpsTab(BuildContext context, bool dark) {
    final store = widget.store;
    final due = store.dueFollowUps();
    final soon = store.items.where((item) {
      if (item.followUpAt == null) return false;
      final diff = daysBetween(store.today, item.followUpAt!);
      return diff > 0 && diff <= 7;
    }).toList()
      ..sort((a, b) => a.followUpAt!.compareTo(b.followUpAt!));

    if (due.isEmpty && soon.isEmpty) {
      return _empty(
        context,
        icon: Icons.check_circle_outline_rounded,
        title: 'مفيش متابعات مستنية',
        body: 'كل تقديم ليه يوم متابعة، وهنفكّرك هنا لما ييجي.',
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 96),
      children: [
        if (due.isNotEmpty) ...[
          _sectionLabel(context, 'مستنية منك دلوقتي', Palette.red),
          const SizedBox(height: 8),
          ...due.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: _followUpCard(context, item, dark, overdue: true),
              )),
          const SizedBox(height: 14),
        ],
        if (soon.isNotEmpty) ...[
          _sectionLabel(context, 'قريب', dark ? Palette.darkMuted : Palette.muted),
          const SizedBox(height: 8),
          ...soon.map((item) => Padding(
                padding: const EdgeInsets.only(bottom: 9),
                child: _followUpCard(context, item, dark, overdue: false),
              )),
        ],
      ],
    );
  }

  Widget _followUpCard(BuildContext context, JobApplication item, bool dark, {required bool overdue}) {
    final line = dark ? Palette.darkLine : Palette.line;
    final muted = dark ? Palette.darkMuted : Palette.muted;
    final late = overdue && daysBetween(widget.store.today, item.followUpAt!) < 0;
    return Container(
      padding: const EdgeInsets.fromLTRB(13, 12, 13, 10),
      decoration: BoxDecoration(
        color: dark ? Palette.darkSurface : Palette.surface,
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: late ? Palette.red.withValues(alpha: 0.35) : line),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => _openDetail(item.id),
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(item.company, style: Theme.of(context).textTheme.titleMedium),
                      const SizedBox(height: 2),
                      Text(
                        '${item.role} · ${item.source}',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted),
                      ),
                    ],
                  ),
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      relativeDay(widget.store.today, item.followUpAt!),
                      style: TextStyle(
                        fontFamily: 'PlexArabic',
                        fontSize: 11.5,
                        fontWeight: FontWeight.w600,
                        color: late ? Palette.red : (dark ? Palette.darkMuted : Palette.muted),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(shortDate(item.followUpAt!),
                        style: Theme.of(context).textTheme.bodySmall),
                  ],
                ),
              ],
            ),
          ),
          if (overdue) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => widget.store.snoozeFollowUp(item.id),
                    icon: const Icon(Icons.schedule_rounded, size: 15),
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size(0, 36),
                      foregroundColor: dark ? Palette.darkInk : Palette.ink,
                      side: BorderSide(color: line),
                      textStyle: const TextStyle(fontFamily: 'PlexArabic', fontSize: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                    ),
                    label: const Text('اتابعت — بعد أسبوع'),
                  ),
                ),
                const SizedBox(width: 8),
                OutlinedButton(
                  onPressed: () => widget.store.setStatus(item.id, AppStatus.rejected),
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(0, 36),
                    foregroundColor: Palette.red,
                    side: BorderSide(color: Palette.red.withValues(alpha: 0.4)),
                    textStyle: const TextStyle(fontFamily: 'PlexArabic', fontSize: 12),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(9)),
                  ),
                  child: const Text('قفلها'),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _statsTab(BuildContext context, bool dark, Stats stats) {
    final muted = dark ? Palette.darkMuted : Palette.muted;
    final line = dark ? Palette.darkLine : Palette.line;
    if (stats.total == 0) {
      return _empty(
        context,
        icon: Icons.bar_chart_rounded,
        title: 'الإحصائيات هتظهر هنا',
        body: 'ضيف تقديماتك وهنحسب لك نسبة الردود وأحسن مصدر بيجيب نتيجة.',
        actionLabel: 'أضف أول تقديم',
        onAction: _openEditor,
      );
    }
    final maxMonth = stats.perMonth.isEmpty
        ? 1
        : stats.perMonth.map((row) => row.$3).reduce((a, b) => a > b ? a : b);

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: dark ? Palette.darkSurface : Palette.surface,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: line),
          ),
          child: Row(
            children: [
              SizedBox(
                width: 74,
                height: 74,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 74,
                      height: 74,
                      child: CircularProgressIndicator(
                        value: stats.responsePercent / 100,
                        strokeWidth: 7,
                        backgroundColor: dark ? const Color(0xFF24303E) : Palette.brandSoft,
                        valueColor: const AlwaysStoppedAnimation(Palette.brand),
                        strokeCap: StrokeCap.round,
                      ),
                    ),
                    Text('${stats.responsePercent}%',
                        style: const TextStyle(
                            fontFamily: 'PlexArabic',
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: Palette.brand)),
                  ],
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('نسبة الردود', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 3),
                    Text(
                      '${stats.responses} من ${stats.total} تقديم ردّوا عليك',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted),
                    ),
                    const SizedBox(height: 6),
                    Text('${stats.open} تقديم لسه مفتوح',
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted)),
                  ],
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            _metric(context, dark, 'مقابلات', stats.interviews, Palette.amber),
            const SizedBox(width: 9),
            _metric(context, dark, 'عروض', stats.offers, Palette.green),
            const SizedBox(width: 9),
            _metric(context, dark, 'رفض', stats.rejections, Palette.red),
          ],
        ),
        const SizedBox(height: 20),
        _sectionLabel(context, 'الردود حسب المصدر', muted),
        const SizedBox(height: 10),
        ...stats.bySource.map((row) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(row.source, style: Theme.of(context).textTheme.bodyMedium),
                      const Spacer(),
                      Text('${row.responses}/${row.total} · ${row.ratePercent}%',
                          style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted)),
                    ],
                  ),
                  const SizedBox(height: 5),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: row.ratePercent / 100,
                      minHeight: 7,
                      backgroundColor: dark ? const Color(0xFF24303E) : const Color(0xFFEDF1F5),
                      valueColor: const AlwaysStoppedAnimation(Palette.brand),
                    ),
                  ),
                ],
              ),
            )),
        const SizedBox(height: 12),
        _sectionLabel(context, 'التقديمات بالشهر', muted),
        const SizedBox(height: 10),
        SizedBox(
          height: 142,
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: stats.perMonth.map((row) {
              final height = 12 + (row.$3 / maxMonth) * 74;
              return Expanded(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 5),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.end,
                    children: [
                      Text('${row.$3}', style: Theme.of(context).textTheme.bodySmall),
                      const SizedBox(height: 4),
                      Container(
                        height: height,
                        decoration: BoxDecoration(
                          color: Palette.brand.withValues(alpha: 0.85),
                          borderRadius: const BorderRadius.vertical(top: Radius.circular(5)),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(monthNames[row.$2 - 1],
                          maxLines: 1,
                          overflow: TextOverflow.clip,
                          style: TextStyle(
                              fontFamily: 'PlexArabic', fontSize: 9.5, color: muted)),
                    ],
                  ),
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  Widget _metric(BuildContext context, bool dark, String label, int value, Color color) {
    final line = dark ? Palette.darkLine : Palette.line;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 12),
        decoration: BoxDecoration(
          color: dark ? Palette.darkSurface : Palette.surface,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: line),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$value',
                style: TextStyle(
                    fontFamily: 'PlexArabic', fontSize: 21, fontWeight: FontWeight.w700, color: color)),
            Text(label, style: Theme.of(context).textTheme.bodySmall),
          ],
        ),
      ),
    );
  }

  Widget _filterChip(String label, bool selected, VoidCallback onTap, bool dark) {
    return Padding(
      padding: const EdgeInsets.only(left: 8),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 13),
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: selected
                ? (dark ? const Color(0xFF24303E) : Palette.ink)
                : (dark ? Palette.darkSurface : Palette.surface),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
                color: selected
                    ? Colors.transparent
                    : (dark ? Palette.darkLine : Palette.line)),
          ),
          child: Text(label,
              style: TextStyle(
                fontFamily: 'PlexArabic',
                fontSize: 12,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                color: selected
                    ? (dark ? Palette.darkInk : Colors.white)
                    : (dark ? Palette.darkMuted : Palette.muted),
              )),
        ),
      ),
    );
  }

  Widget _sectionLabel(BuildContext context, String text, Color color) => Text(text,
      style: TextStyle(
          fontFamily: 'PlexArabic', fontSize: 11.5, fontWeight: FontWeight.w600, color: color));

  Widget _empty(BuildContext context,
      {required IconData icon,
      required String title,
      required String body,
      String? actionLabel,
      VoidCallback? onAction}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final muted = dark ? Palette.darkMuted : Palette.muted;
    return Center(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(36, 0, 36, 60),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 62,
              height: 62,
              decoration: BoxDecoration(
                color: dark ? Palette.darkSurface : Palette.surface,
                shape: BoxShape.circle,
                border: Border.all(color: dark ? Palette.darkLine : Palette.line),
              ),
              child: Icon(icon, size: 26, color: muted),
            ),
            const SizedBox(height: 14),
            Text(title,
                textAlign: TextAlign.center, style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 5),
            Text(body,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted)),
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: onAction,
                icon: const Icon(Icons.add_rounded, size: 18),
                style: FilledButton.styleFrom(
                  backgroundColor: Palette.brand,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(0, 44),
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  textStyle: const TextStyle(
                      fontFamily: 'PlexArabic',
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(11)),
                ),
                label: Text(actionLabel),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
