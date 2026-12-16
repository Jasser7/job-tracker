import 'package:material_ui/material_ui.dart';

import '../../core/theme.dart';
import '../../data/models.dart';

({Color fg, Color bg}) statusColors(AppStatus status, bool dark) => switch (status) {
      AppStatus.applied => (fg: Palette.brand, bg: dark ? const Color(0xFF1C2740) : Palette.brandSoft),
      AppStatus.responded => (fg: Palette.violet, bg: dark ? const Color(0xFF2A2140) : Palette.violetSoft),
      AppStatus.interview => (fg: Palette.amber, bg: dark ? const Color(0xFF3A2C15) : Palette.amberSoft),
      AppStatus.offer => (fg: Palette.green, bg: dark ? const Color(0xFF16311F) : Palette.greenSoft),
      AppStatus.rejected => (fg: Palette.red, bg: dark ? const Color(0xFF3A1D1A) : Palette.redSoft),
    };

class StatusChip extends StatelessWidget {
  const StatusChip({super.key, required this.status, this.dense = false});

  final AppStatus status;
  final bool dense;

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final colors = statusColors(status, dark);
    return Container(
      padding: EdgeInsets.symmetric(horizontal: dense ? 8 : 10, vertical: dense ? 3 : 5),
      decoration: BoxDecoration(color: colors.bg, borderRadius: BorderRadius.circular(20)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: colors.fg, shape: BoxShape.circle),
          ),
          const SizedBox(width: 6),
          Text(
            status.label,
            style: TextStyle(
              fontFamily: 'PlexArabic',
              fontSize: dense ? 10.5 : 11.5,
              fontWeight: FontWeight.w600,
              color: colors.fg,
            ),
          ),
        ],
      ),
    );
  }
}
