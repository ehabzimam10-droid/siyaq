import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/models/task_item.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/weekday_multi_selector.dart';
import 'weekly_timeline_geometry.dart';

/// Full 7-day visual week calendar grid (Saturday -> Friday across columns,
/// 24-hour vertical clock) so users can inspect the entire week at a glance.
class WeeklyCalendarGridView extends StatefulWidget {
  final List<TaskItem> routineTasks;
  final List<TimelinePrayerBand> prayerBands;
  final List<TimelineTaskVisual> taskVisuals;
  final void Function(int dayIndex) onTapDayHeader;
  final void Function(TaskItem task, int weekday, TimelineTaskVisual visual) onTapTask;
  final void Function(int weekday, TimeOfDay startTime) onTapEmptyCell;

  const WeeklyCalendarGridView({
    super.key,
    required this.routineTasks,
    required this.prayerBands,
    required this.taskVisuals,
    required this.onTapDayHeader,
    required this.onTapTask,
    required this.onTapEmptyCell,
  });

  @override
  State<WeeklyCalendarGridView> createState() => _WeeklyCalendarGridViewState();
}

class _WeeklyCalendarGridViewState extends State<WeeklyCalendarGridView> {
  static const double _hourHeight = 52.0;
  static const double _timeGutterWidth = 46.0;
  static const double _headerHeight = 44.0;
  static const double _gridHeight = 24 * _hourHeight;

  final ScrollController _headerHScroll = ScrollController();
  final ScrollController _bodyHScroll = ScrollController();
  final ScrollController _timeVScroll = ScrollController();
  final ScrollController _bodyVScroll = ScrollController();

  bool _syncingH = false;
  bool _syncingV = false;

  @override
  void initState() {
    super.initState();
    _headerHScroll.addListener(() {
      if (_syncingH || !_bodyHScroll.hasClients) return;
      _syncingH = true;
      _bodyHScroll.jumpTo(_headerHScroll.offset.clamp(
        0.0,
        _bodyHScroll.position.maxScrollExtent,
      ));
      _syncingH = false;
    });
    _bodyHScroll.addListener(() {
      if (_syncingH || !_headerHScroll.hasClients) return;
      _syncingH = true;
      _headerHScroll.jumpTo(_bodyHScroll.offset.clamp(
        0.0,
        _headerHScroll.position.maxScrollExtent,
      ));
      _syncingH = false;
    });
    _bodyVScroll.addListener(() {
      if (_syncingV || !_timeVScroll.hasClients) return;
      _syncingV = true;
      _timeVScroll.jumpTo(_bodyVScroll.offset.clamp(
        0.0,
        _timeVScroll.position.maxScrollExtent,
      ));
      _syncingV = false;
    });
    _timeVScroll.addListener(() {
      if (_syncingV || !_bodyVScroll.hasClients) return;
      _syncingV = true;
      _bodyVScroll.jumpTo(_timeVScroll.offset.clamp(
        0.0,
        _bodyVScroll.position.maxScrollExtent,
      ));
      _syncingV = false;
    });

    // Start scrolled near 05:00 (around Fajr / morning start) for immediate clarity
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && _bodyVScroll.hasClients) {
        _bodyVScroll.jumpTo(4.5 * _hourHeight);
      }
    });
  }

  @override
  void dispose() {
    _headerHScroll.dispose();
    _bodyHScroll.dispose();
    _timeVScroll.dispose();
    _bodyVScroll.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final accent = isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);

    final countsByDay = <int, int>{};
    for (final t in widget.routineTasks) {
      if (t.weekday != null) {
        countsByDay[t.weekday!] = (countsByDay[t.weekday!] ?? 0) + 1;
      }
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final availW = math.max(200.0, constraints.maxWidth - _timeGutterWidth);
        final colW = math.max(114.0, availW / 7.0);
        final totalColsW = colW * 7.0;

        return Column(
          children: [
            // Sticky Top Row: corner cell + 7 day headers
            SizedBox(
              height: _headerHeight,
              child: Row(
                children: [
                  SizedBox(
                    width: _timeGutterWidth,
                    child: Center(
                      child: Icon(
                        Icons.schedule_rounded,
                        size: 16,
                        color: isDark ? Colors.white54 : const Color(0xFF64748B),
                      ),
                    ),
                  ),
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _headerHScroll,
                      scrollDirection: Axis.horizontal,
                      child: SizedBox(
                        width: totalColsW,
                        child: Row(
                          children: List.generate(7, (dayIdx) {
                            final wd = kOrderedWeekdays[dayIdx];
                            final count = countsByDay[wd] ?? 0;
                            final isToday = DateTime.now().weekday == wd;
                            return InkWell(
                              onTap: () => widget.onTapDayHeader(dayIdx),
                              child: Container(
                                width: colW,
                                height: _headerHeight,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  color: isToday
                                      ? accent.withValues(
                                          alpha: isDark ? 0.18 : 0.12,
                                        )
                                      : Colors.transparent,
                                  border: Border(
                                    bottom: BorderSide(
                                      color: isDark
                                          ? Colors.white12
                                          : const Color(0xFFCBD5E1),
                                    ),
                                    right: BorderSide(
                                      color: isDark
                                          ? Colors.white10
                                          : const Color(0xFFE2E8F0),
                                    ),
                                  ),
                                ),
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(horizontal: 4),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Flexible(
                                        child: Text(
                                          WeekdayMultiSelector.labelFor(context, wd),
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.bold,
                                            color: isToday
                                                ? accent
                                                : (isDark
                                                    ? Colors.white
                                                    : const Color(0xFF0F172A)),
                                          ),
                                        ),
                                      ),
                                      if (count > 0) ...[
                                        const SizedBox(width: 4),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 5,
                                            vertical: 1,
                                          ),
                                          decoration: BoxDecoration(
                                            color: accent.withValues(alpha: 0.2),
                                            borderRadius:
                                                BorderRadius.circular(8),
                                          ),
                                          child: Text(
                                            '$count',
                                            style: TextStyle(
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                              color: accent,
                                            ),
                                          ),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Body: Sticky time column + 2D scrollable 7-day grid
            Expanded(
              child: Row(
                children: [
                  // Time labels column
                  SizedBox(
                    width: _timeGutterWidth,
                    child: SingleChildScrollView(
                      controller: _timeVScroll,
                      child: SizedBox(
                        height: _gridHeight + 40,
                        child: Stack(
                          children: List.generate(24, (h) {
                            return Positioned(
                              top: h * _hourHeight + 2,
                              left: 0,
                              right: 4,
                              child: Text(
                                '${h.toString().padLeft(2, '0')}:00',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.w600,
                                  color: isDark
                                      ? Colors.white54
                                      : const Color(0xFF64748B),
                                ),
                              ),
                            );
                          }),
                        ),
                      ),
                    ),
                  ),

                  // 7-column grid
                  Expanded(
                    child: SingleChildScrollView(
                      controller: _bodyHScroll,
                      scrollDirection: Axis.horizontal,
                      child: SingleChildScrollView(
                        controller: _bodyVScroll,
                        child: SizedBox(
                          width: totalColsW,
                          height: _gridHeight + 40,
                          child: Row(
                            children: List.generate(7, (dayIdx) {
                              return _buildDayColumn(
                                dayIdx: dayIdx,
                                colW: colW,
                                isDark: isDark,
                                isAr: isAr,
                              );
                            }),
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildDayColumn({
    required int dayIdx,
    required double colW,
    required bool isDark,
    required bool isAr,
  }) {
    final wd = kOrderedWeekdays[dayIdx];
    final dayStartMin = dayIdx * 1440;
    final dayEndMin = (dayIdx + 1) * 1440;
    final dayPrayers =
        widget.prayerBands.where((p) => p.dayIndex == dayIdx).toList();

    // Collect all task segments that fall into this day (including overnight spillover!)
    final daySlices = <(TimelineTaskVisual, TimelineTaskSegment)>[];
    for (final v in widget.taskVisuals) {
      for (final seg in v.segments) {
        if (seg.endMinOfWeek > dayStartMin && seg.startMinOfWeek < dayEndMin) {
          daySlices.add((v, seg));
        }
      }
    }

    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onTapUp: (details) {
        final rawMin = (details.localPosition.dy / _hourHeight) * 60.0;
        final snapped = ((rawMin / 30).floor() * 30).clamp(0, 23 * 60 + 30);
        widget.onTapEmptyCell(
          wd,
          TimeOfDay(hour: snapped ~/ 60, minute: snapped % 60),
        );
      },
      child: SizedBox(
        width: colW,
        height: _gridHeight + 40,
        child: Stack(
          children: [
            // Background gridlines + subtle prayer bands for this day column
            Positioned.fill(
              child: CustomPaint(
                painter: _DayColumnGridPainter(
                  isDark: isDark,
                  isAr: isAr,
                  hourHeight: _hourHeight,
                  prayers: dayPrayers,
                ),
              ),
            ),

            // Task segments belonging to this day column
            for (final (visual, seg) in daySlices)
              _buildColumnSegment(
                visual: visual,
                seg: seg,
                dayStartMin: dayStartMin,
                dayEndMin: dayEndMin,
                colW: colW,
                isDark: isDark,
                isAr: isAr,
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildColumnSegment({
    required TimelineTaskVisual visual,
    required TimelineTaskSegment seg,
    required int dayStartMin,
    required int dayEndMin,
    required double colW,
    required bool isDark,
    required bool isAr,
  }) {
    final sMin = math.max(seg.startMinOfWeek, dayStartMin) - dayStartMin;
    final eMin = math.min(seg.endMinOfWeek, dayEndMin) - dayStartMin;
    final topY = (sMin / 60.0) * _hourHeight;
    final height = math.max(18.0, ((eMin - sMin) / 60.0) * _hourHeight);

    final laneW = (colW - 4) / math.max(1, visual.laneCount);
    final left = 2.0 + visual.laneIndex * laneW;
    final task = visual.originalTask;

    final Color baseColor = task.isSleepTime
        ? (isDark ? const Color(0xFF6366F1) : const Color(0xFF4338CA))
        : (isDark ? SiyaqColors.accentGold : const Color(0xFFD97706));

    Color bg;
    Color border;
    Color textCol;
    String label;

    switch (seg.kind) {
      case TimelineSegmentKind.pausedForPrayer:
        bg = isDark ? const Color(0xB8334155) : const Color(0xFFE2E8F0);
        border = isDark ? Colors.white24 : const Color(0xFF94A3B8);
        textCol = isDark ? Colors.white70 : const Color(0xFF475569);
        label = isAr ? '⏸ صلاة' : '⏸ Prayer';
        break;
      case TimelineSegmentKind.ghostOriginal:
        bg = baseColor.withValues(alpha: 0.06);
        border = baseColor.withValues(alpha: 0.35);
        textCol = isDark ? Colors.white38 : const Color(0xFF94A3B8);
        label = task.title;
        break;
      case TimelineSegmentKind.cancelled:
        bg = Colors.redAccent.withValues(alpha: 0.14);
        border = Colors.redAccent.withValues(alpha: 0.45);
        textCol = isDark ? Colors.red[200]! : Colors.red[800]!;
        label = '✕ ${task.title}';
        break;
      case TimelineSegmentKind.normal:
        bg = baseColor.withValues(alpha: isDark ? 0.28 : 0.18);
        border = baseColor.withValues(alpha: 0.65);
        textCol = isDark ? Colors.white : const Color(0xFF0F172A);
        label = task.title;
        break;
    }

    return Positioned(
      top: topY,
      left: left,
      width: math.max(24.0, laneW - 2),
      height: height,
      child: GestureDetector(
        onTap: () => widget.onTapTask(task, visual.sourceWeekday, visual),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 2),
          decoration: BoxDecoration(
            color: bg,
            borderRadius: BorderRadius.circular(7),
            border: Border.all(color: border, width: 1),
          ),
          child: Text(
            label,
            maxLines: height > 34 ? 2 : 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: seg.kind == TimelineSegmentKind.normal
                  ? FontWeight.bold
                  : FontWeight.w500,
              decoration: seg.kind == TimelineSegmentKind.cancelled
                  ? TextDecoration.lineThrough
                  : null,
              color: textCol,
            ),
          ),
        ),
      ),
    );
  }
}

class _DayColumnGridPainter extends CustomPainter {
  final bool isDark;
  final bool isAr;
  final double hourHeight;
  final List<TimelinePrayerBand> prayers;

  _DayColumnGridPainter({
    required this.isDark,
    required this.isAr,
    required this.hourHeight,
    required this.prayers,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final borderPaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.08)
          : const Color(0xFFE2E8F0)
      ..strokeWidth = 1.0;

    final halfPaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.04)
          : const Color(0xFFF1F5F9)
      ..strokeWidth = 0.8;

    // Right column separator
    canvas.drawLine(
      Offset(size.width - 0.5, 0),
      Offset(size.width - 0.5, 24 * hourHeight),
      borderPaint,
    );

    // Subtle prayer bands
    final prayerColor = isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488);
    final prayerFill = Paint()
      ..color = prayerColor.withValues(alpha: isDark ? 0.12 : 0.09);

    for (final p in prayers) {
      final topY = (p.startMinOfDay / 60.0) * hourHeight;
      final botY = (p.endMinOfDay / 60.0) * hourHeight;
      final h = math.max(10.0, botY - topY);
      canvas.drawRect(Rect.fromLTRB(1, topY, size.width - 1, topY + h), prayerFill);

      final tp = TextPainter(
        text: TextSpan(
          text: isAr ? p.nameAr : p.nameEn,
          style: TextStyle(
            fontSize: 8.5,
            fontWeight: FontWeight.w600,
            color: prayerColor.withValues(alpha: 0.85),
          ),
        ),
        textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      )..layout();
      tp.paint(canvas, Offset(size.width - tp.width - 4, topY + 1));
    }

    // Hour & half-hour horizontal dividers
    for (int h = 0; h < 24; h++) {
      final y = h * hourHeight;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), borderPaint);
      final halfY = y + hourHeight / 2;
      canvas.drawLine(Offset(0, halfY), Offset(size.width, halfY), halfPaint);
    }
  }

  @override
  bool shouldRepaint(covariant _DayColumnGridPainter oldDelegate) =>
      oldDelegate.isDark != isDark || oldDelegate.prayers != prayers;
}
