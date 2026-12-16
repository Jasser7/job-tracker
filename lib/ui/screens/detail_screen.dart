import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import '../../data/store.dart';
import '../widgets/status_chip.dart';
import 'editor_screen.dart';

class DetailScreen extends StatelessWidget {
  const DetailScreen({super.key, required this.store, required this.id});

  final AppStore store;
  final String id;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: store,
      builder: (context, _) {
        final matches = store.items.where((item) => item.id == id);
        if (matches.isEmpty) {
          return const Scaffold(body: SizedBox.shrink());
        }
        final item = matches.first;
        final dark = Theme.of(context).brightness == Brightness.dark;
        final muted = dark ? Palette.darkMuted : Palette.muted;
        final line = dark ? Palette.darkLine : Palette.line;

        return Scaffold(
          appBar: AppBar(
            title: Text(item.company, style: Theme.of(context).textTheme.titleLarge),
            actions: [
              IconButton(
                tooltip: 'تعديل',
                icon: const Icon(Icons.edit_outlined, size: 20),
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                  builder: (_) => EditorScreen(store: store, existing: item),
                )),
              ),
              IconButton(
                tooltip: 'مسح',
                icon: const Icon(Icons.delete_outline_rounded, size: 20),
                onPressed: () async {
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (dialogContext) => AlertDialog(
                      title: const Text('تمسح التقديم؟', style: TextStyle(fontFamily: 'PlexArabic')),
                      content: Text('${item.company} — ${item.role} هيتشال من القايمة.',
                          style: const TextStyle(fontFamily: 'PlexArabic')),
                      actions: [
                        TextButton(
                          onPressed: () => Navigator.of(dialogContext).pop(false),
                          child: const Text('لا', style: TextStyle(fontFamily: 'PlexArabic')),
                        ),
                        TextButton(
                          onPressed: () => Navigator.of(dialogContext).pop(true),
                          child: const Text('امسح',
                              style: TextStyle(fontFamily: 'PlexArabic', color: Palette.red)),
                        ),
                      ],
                    ),
                  );
                  if (ok != true) return;
                  await store.remove(item.id);
                  if (context.mounted) Navigator.of(context).pop();
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 28),
            children: [
              Text(item.role, style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: muted)),
              const SizedBox(height: 10),
              Row(
                children: [
                  StatusChip(status: item.status),
                  const SizedBox(width: 8),
                  Text('اتقدمت ${arabicDate(item.appliedAt)}',
                      style: Theme.of(context).textTheme.bodySmall),
                ],
              ),
              const SizedBox(height: 20),
              _section('حرّك الحالة', context),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: AppStatus.values.map((status) {
                  final active = item.status == status;
                  final colors = statusColors(status, dark);
                  return InkWell(
                    onTap: active ? null : () => store.setStatus(item.id, status),
                    borderRadius: BorderRadius.circular(10),
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                      decoration: BoxDecoration(
                        color: active ? colors.bg : Colors.transparent,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(color: active ? colors.fg : line),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (active) ...[
                            Icon(Icons.check_rounded, size: 14, color: colors.fg),
                            const SizedBox(width: 4),
                          ],
                          Text(status.label,
                              style: TextStyle(
                                fontFamily: 'PlexArabic',
                                fontSize: 12.5,
                                fontWeight: active ? FontWeight.w600 : FontWeight.w400,
                                color: active ? colors.fg : (dark ? Palette.darkInk : Palette.ink),
                              )),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
              if (item.followUpAt != null) ...[
                const SizedBox(height: 18),
                Container(
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: dark ? Palette.darkSurface : Palette.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: line),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.notifications_active_outlined, size: 18, color: muted),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('المتابعة ${relativeDay(store.today, item.followUpAt!)}',
                                style: Theme.of(context).textTheme.titleMedium),
                            const SizedBox(height: 2),
                            Text(arabicDate(item.followUpAt!),
                                style: Theme.of(context).textTheme.bodySmall),
                          ],
                        ),
                      ),
                      TextButton(
                        onPressed: () => store.snoozeFollowUp(item.id),
                        child: const Text('اتابعت تاني بعد أسبوع',
                            style: TextStyle(fontFamily: 'PlexArabic', fontSize: 11.5)),
                      ),
                    ],
                  ),
                ),
              ],
              if (item.notes.trim().isNotEmpty) ...[
                const SizedBox(height: 20),
                _section('ملاحظات', context),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(13),
                  decoration: BoxDecoration(
                    color: dark ? Palette.darkSurface : Palette.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: line),
                  ),
                  child: Text(item.notes, style: Theme.of(context).textTheme.bodyLarge),
                ),
              ],
              const SizedBox(height: 20),
              _section('المسار', context),
              const SizedBox(height: 10),
              ...item.history.reversed.map((change) => Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          margin: const EdgeInsets.only(top: 5),
                          width: 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: statusColors(change.status, dark).fg,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Text('${change.status.label} — ${arabicDate(change.at)}',
                              style: Theme.of(context).textTheme.bodyMedium),
                        ),
                      ],
                    ),
                  )),
            ],
          ),
        );
      },
    );
  }

  Widget _section(String title, BuildContext context) => Text(title,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(fontWeight: FontWeight.w600));
}
