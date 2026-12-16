import 'package:material_ui/material_ui.dart';

import '../../core/dates.dart';
import '../../core/theme.dart';
import '../../data/models.dart';
import 'status_chip.dart';

class ApplicationCard extends StatelessWidget {
  const ApplicationCard({
    super.key,
    required this.item,
    required this.today,
    required this.onTap,
  });

  final JobApplication item;
  final DateTime today;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final muted = dark ? Palette.darkMuted : Palette.muted;
    final line = dark ? Palette.darkLine : Palette.line;
    final due = item.followUpAt != null && !dayOnly(item.followUpAt!).isAfter(dayOnly(today));
    final late = item.followUpAt != null && daysBetween(today, item.followUpAt!) < 0;

    return Material(
      color: dark ? Palette.darkSurface : Palette.surface,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          padding: const EdgeInsets.fromLTRB(14, 13, 14, 13),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: line),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 38,
                    height: 38,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: statusColors(item.status, dark).bg,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Text(
                      item.company.characters.first,
                      style: TextStyle(
                        fontFamily: 'PlexArabic',
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                        color: statusColors(item.status, dark).fg,
                      ),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(item.company,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 2),
                        Text(item.role,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: Theme.of(context).textTheme.bodySmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusChip(status: item.status, dense: true),
                ],
              ),
              const SizedBox(height: 11),
              Row(
                children: [
                  Icon(Icons.send_outlined, size: 13, color: muted),
                  const SizedBox(width: 4),
                  Text(shortDate(item.appliedAt),
                      style: Theme.of(context).textTheme.bodySmall),
                  const SizedBox(width: 12),
                  Container(width: 1, height: 10, color: line),
                  const SizedBox(width: 12),
                  Icon(Icons.link_rounded, size: 13, color: muted),
                  const SizedBox(width: 4),
                  Text(item.source.label, style: Theme.of(context).textTheme.bodySmall),
                  const Spacer(),
                  if (item.followUpAt != null)
                    Row(
                      children: [
                        Icon(
                          due ? Icons.notifications_active : Icons.notifications_none,
                          size: 13,
                          color: late ? Palette.red : (due ? Palette.amber : muted),
                        ),
                        const SizedBox(width: 4),
                        Text(
                          'متابعة ${relativeDay(today, item.followUpAt!)}',
                          style: TextStyle(
                            fontFamily: 'PlexArabic',
                            fontSize: 11,
                            fontWeight: due ? FontWeight.w600 : FontWeight.w400,
                            color: late ? Palette.red : (due ? Palette.amber : muted),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
