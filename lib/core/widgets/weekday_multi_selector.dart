import 'package:flutter/material.dart';
import '../localization/l10n_ext.dart';
import '../theme/colors.dart';

/// Reusable multi-day weekday picker with Workdays, Weekend, and All presets.
class WeekdayMultiSelector extends StatelessWidget {
  final Set<int> selectedWeekdays;
  final ValueChanged<Set<int>> onChanged;
  final Set<int> disabledWeekdays;
  final bool requireAtLeastOne;

  const WeekdayMultiSelector({
    super.key,
    required this.selectedWeekdays,
    required this.onChanged,
    this.disabledWeekdays = const {},
    this.requireAtLeastOne = false,
  });

  /// Saturday (6) through Friday (5) matching Meeqaf's weekly tab order.
  static const List<int> orderedWeekdays = [6, 7, 1, 2, 3, 4, 5];
  static const Set<int> workdaysSet = {7, 1, 2, 3, 4}; // Sun-Thu
  static const Set<int> weekendSet = {5, 6}; // Fri-Sat

  static String labelFor(BuildContext context, int weekday) {
    final l10n = context.l10n;
    switch (weekday) {
      case 1:
        return l10n.dayMonday;
      case 2:
        return l10n.dayTuesday;
      case 3:
        return l10n.dayWednesday;
      case 4:
        return l10n.dayThursday;
      case 5:
        return l10n.dayFriday;
      case 6:
        return l10n.daySaturday;
      case 7:
      default:
        return l10n.daySunday;
    }
  }

  void _applyPreset(Set<int> target) {
    final allowed = target.difference(disabledWeekdays);
    if (allowed.isEmpty) return;
    final alreadyAllSelected =
        allowed.every(selectedWeekdays.contains) &&
        selectedWeekdays.length == allowed.length;
    if (alreadyAllSelected && !requireAtLeastOne) {
      onChanged({});
    } else {
      onChanged(allowed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final gold = isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Wrap(
          spacing: 6,
          runSpacing: 6,
          children: [
            _PresetPill(
              label: isAr ? 'أيام العمل' : 'Workdays',
              icon: Icons.work_outline_rounded,
              isDark: isDark,
              accent: gold,
              onTap: () => _applyPreset(workdaysSet),
            ),
            _PresetPill(
              label: isAr ? 'نهاية الأسبوع' : 'Weekend',
              icon: Icons.weekend_outlined,
              isDark: isDark,
              accent: gold,
              onTap: () => _applyPreset(weekendSet),
            ),
            _PresetPill(
              label: isAr ? 'كل الأيام' : 'All Days',
              icon: Icons.select_all_rounded,
              isDark: isDark,
              accent: gold,
              onTap: () => _applyPreset(orderedWeekdays.toSet()),
            ),
          ],
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: orderedWeekdays.map((day) {
            final isDisabled = disabledWeekdays.contains(day);
            final isSelected = !isDisabled && selectedWeekdays.contains(day);

            return FilterChip(
              label: Text(
                labelFor(context, day),
                style: TextStyle(
                  fontSize: 12.5,
                  fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
                  color: isDisabled
                      ? (isDark ? Colors.white24 : const Color(0xFF94A3B8))
                      : isSelected
                          ? (isDark ? const Color(0xFF0F172A) : Colors.white)
                          : (isDark ? Colors.white70 : const Color(0xFF334155)),
                ),
              ),
              selected: isSelected,
              showCheckmark: false,
              visualDensity: VisualDensity.compact,
              materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
              backgroundColor: isDark
                  ? Colors.white.withValues(alpha: 0.06)
                  : const Color(0xFFF1F5F9),
              selectedColor: gold,
              disabledColor: isDark
                  ? Colors.white.withValues(alpha: 0.03)
                  : const Color(0xFFF8FAFC),
              side: BorderSide(
                color: isSelected
                    ? gold
                    : (isDark
                        ? Colors.white.withValues(alpha: 0.12)
                        : const Color(0xFFCBD5E1)),
              ),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              onSelected: isDisabled
                  ? null
                  : (checked) {
                      final next = Set<int>.from(selectedWeekdays);
                      if (checked) {
                        next.add(day);
                      } else {
                        if (requireAtLeastOne && next.length <= 1) return;
                        next.remove(day);
                      }
                      onChanged(next);
                    },
            );
          }).toList(),
        ),
      ],
    );
  }
}

class _PresetPill extends StatelessWidget {
  final String label;
  final IconData icon;
  final bool isDark;
  final Color accent;
  final VoidCallback onTap;

  const _PresetPill({
    required this.label,
    required this.icon,
    required this.isDark,
    required this.accent,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
        decoration: BoxDecoration(
          color: accent.withValues(alpha: isDark ? 0.14 : 0.10),
          borderRadius: BorderRadius.circular(10),
          border: Border.all(
            color: accent.withValues(alpha: 0.35),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: accent),
            const SizedBox(width: 5),
            Text(
              label,
              style: TextStyle(
                fontSize: 12,
                fontWeight: FontWeight.w600,
                color: isDark ? Colors.white : const Color(0xFF92400E),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
