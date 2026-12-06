import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/localization/l10n_ext.dart';
import '../../../core/models/task_item.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/weekday_multi_selector.dart';
import 'weekly_timeline_geometry.dart';

/// Continuous 7-day vertical timeline with 30-minute ticks, clear day dividers,
/// subtle prayer windows, and visual prayer-reaction rendering on tasks.
class WeeklyContinuousTimelineView extends StatefulWidget {
  final List<TaskItem> routineTasks;
  final List<TimelinePrayerBand> prayerBands;
  final List<TimelineTaskVisual> taskVisuals;
  final int initialDayIndex;
  final void Function(int weekday, TimeOfDay? startTime) onAddTask;
  final void Function(TaskItem task, int weekday, TimelineTaskVisual visual) onTapTask;
  final void Function(int weekday, List<TaskItem> dayTasks) onPushDay;
  final void Function(int weekday) onImportDay;
  final void Function(int weekday, int count) onClearDay;

  const WeeklyContinuousTimelineView({
    super.key,
    required this.routineTasks,
    required this.prayerBands,
    required this.taskVisuals,
    required this.initialDayIndex,
    required this.onAddTask,
    required this.onTapTask,
    required this.onPushDay,
    required this.onImportDay,
    required this.onClearDay,
  });

  @override
  State<WeeklyContinuousTimelineView> createState() =>
      WeeklyContinuousTimelineViewState();
}

class WeeklyContinuousTimelineViewState
    extends State<WeeklyContinuousTimelineView> {
  static const double dayHeaderHeight = 46.0;
  static const double hourHeight = 76.0; // 38px per 30-minute step
  static const double dayBodyHeight = 24 * hourHeight; // 1824px
  static const double daySlotHeight = dayHeaderHeight + dayBodyHeight; // 1870px
  static const double timeGutterWidth = 58.0;
  static const double totalHeight = 7 * daySlotHeight + 80.0;

  late final ScrollController _scrollController;
  late int _activeDayIndex;

  @override
  void initState() {
    super.initState();
    _activeDayIndex = widget.initialDayIndex.clamp(0, 6);
    _scrollController = ScrollController();
    _scrollController.addListener(_handleScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) jumpToDay(_activeDayIndex, animate: false);
    });
  }

  @override
  void dispose() {
    _scrollController.removeListener(_handleScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _handleScroll() {
    if (!_scrollController.hasClients) return;
    final offset = _scrollController.offset;
    final idx = ((offset + 120) / daySlotHeight).floor().clamp(0, 6);
    if (idx != _activeDayIndex && mounted) {
      setState(() => _activeDayIndex = idx);
    }
  }

  /// Smoothly scrolls the continuous 7-day timeline directly to [dayIndex] (0=Sat..6=Fri).
  void jumpToDay(int dayIndex, {bool animate = true}) {
    final safeIdx = dayIndex.clamp(0, 6);
    setState(() => _activeDayIndex = safeIdx);
    if (!_scrollController.hasClients) return;

    // Smart landing: jump right to the day header (or 06:00 if tasks start later, keeping header visible)
    final targetOffset = (safeIdx * daySlotHeight)
        .clamp(0.0, _scrollController.position.maxScrollExtent);
    if (animate) {
      _scrollController.animateTo(
        targetOffset,
        duration: const Duration(milliseconds: 380),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scrollController.jumpTo(targetOffset);
    }
  }

  double _yForMinuteOfWeek(int minOfWeek) {
    final clamped = minOfWeek.clamp(0, WeeklyTimelineGeometry.totalWeekMinutes);
    if (clamped == WeeklyTimelineGeometry.totalWeekMinutes) {
      return 7 * daySlotHeight;
    }
    final dayIdx = clamped ~/ 1440;
    final minInDay = clamped - dayIdx * 1440;
    return dayIdx * daySlotHeight +
        dayHeaderHeight +
        (minInDay / 60.0) * hourHeight;
  }

  void _handleCanvasTap(TapUpDetails details) {
    final dy = details.localPosition.dy;
    if (dy < 0 || dy >= 7 * daySlotHeight) return;
    final dayIdx = (dy / daySlotHeight).floor().clamp(0, 6);
    final withinDay = dy - dayIdx * daySlotHeight - dayHeaderHeight;
    if (withinDay < 0) return;

    // Snap to nearest 30-minute slot
    final rawMinutes = (withinDay / hourHeight) * 60.0;
    final snapped = ((rawMinutes / 30).floor() * 30).clamp(0, 23 * 60 + 30);
    final wd = weekdayForDayIndex(dayIdx);
    widget.onAddTask(wd, TimeOfDay(hour: snapped ~/ 60, minute: snapped % 60));
  }

  String _fmtHm(int minOfWeek) {
    final minDay = minOfWeek % 1440;
    final h = (minDay ~/ 60).toString().padLeft(2, '0');
    final m = (minDay % 60).toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final isAr = context.isArabic;
    final isRtl = Directionality.of(context) == TextDirection.rtl;
    final accent = isDark ? SiyaqColors.accentGold : const Color(0xFFD97706);

    final countsByDay = <int, int>{};
    for (final t in widget.routineTasks) {
      if (t.weekday != null) {
        countsByDay[t.weekday!] = (countsByDay[t.weekday!] ?? 0) + 1;
      }
    }

    return Column(
      children: [
        // 1. Pinned 7-Day Jump Strip
        SizedBox(
          height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            itemCount: kOrderedWeekdays.length,
            separatorBuilder: (_, __) => const SizedBox(width: 6),
            itemBuilder: (ctx, i) {
              final wd = kOrderedWeekdays[i];
              final selected = _activeDayIndex == i;
              final count = countsByDay[wd] ?? 0;
              final label = WeekdayMultiSelector.labelFor(context, wd);

              return InkWell(
                borderRadius: BorderRadius.circular(14),
                onTap: () => jumpToDay(i),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12,
                    vertical: 6,
                  ),
                  decoration: BoxDecoration(
                    color: selected
                        ? accent
                        : (isDark
                            ? Colors.white.withValues(alpha: 0.07)
                            : Colors.white.withValues(alpha: 0.85)),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: selected
                          ? accent
                          : (isDark
                              ? Colors.white.withValues(alpha: 0.14)
                              : const Color(0xFFCBD5E1)),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight:
                              selected ? FontWeight.bold : FontWeight.w600,
                          color: selected
                              ? (isDark
                                  ? const Color(0xFF0F172A)
                                  : Colors.white)
                              : (isDark
                                  ? Colors.white70
                                  : const Color(0xFF334155)),
                        ),
                      ),
                      if (count > 0) ...[
                        const SizedBox(width: 5),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 5,
                            vertical: 1,
                          ),
                          decoration: BoxDecoration(
                            color: selected
                                ? Colors.black.withValues(alpha: 0.18)
                                : accent.withValues(alpha: 0.18),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            '$count',
                            style: TextStyle(
                              fontSize: 10.5,
                              fontWeight: FontWeight.bold,
                              color: selected
                                  ? (isDark
                                      ? const Color(0xFF0F172A)
                                      : Colors.white)
                                  : accent,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              );
            },
          ),
        ),

        // Compact legend hint
        Padding(
          padding: const EdgeInsets.fromLTRB(14, 2, 14, 6),
          child: Row(
            children: [
              Icon(
                Icons.touch_app_rounded,
                size: 13,
                color: isDark ? Colors.white54 : const Color(0xFF64748B),
              ),
              const SizedBox(width: 5),
              Expanded(
                child: Text(
                  isAr
                      ? 'اضغط أي خانة زمنية فارغة للإضافة، أو اسحب متصلاً عبر أيام الأسبوع'
                      : 'Tap any empty 30-min slot to add, or scroll continuously across all 7 days',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 11,
                    color: isDark ? Colors.white54 : const Color(0xFF64748B),
                  ),
                ),
              ),
            ],
          ),
        ),

        // 2. Continuous 7-Day Timeline Scroll Surface
        Expanded(
          child: LayoutBuilder(
            builder: (context, constraints) {
              final canvasWidth = constraints.maxWidth;
              final trackWidth =
                  math.max(140.0, canvasWidth - timeGutterWidth - 16.0);

              return SingleChildScrollView(
                controller: _scrollController,
                physics: const BouncingScrollPhysics(
                  parent: AlwaysScrollableScrollPhysics(),
                ),
                child: SizedBox(
                  height: totalHeight,
                  width: canvasWidth,
                  child: GestureDetector(
                    behavior: HitTestBehavior.translucent,
                    onTapUp: _handleCanvasTap,
                    child: Stack(
                      clipBehavior: Clip.none,
                      children: [
                        // Layer A: 30-minute ticks, hour labels, and subtle prayer bands
                        Positioned.fill(
                          child: RepaintBoundary(
                            child: CustomPaint(
                              painter: _ContinuousTimelinePainter(
                                isDark: isDark,
                                isAr: isAr,
                                isRtl: isRtl,
                                prayerBands: widget.prayerBands,
                                dayHeaderHeight: dayHeaderHeight,
                                hourHeight: hourHeight,
                                daySlotHeight: daySlotHeight,
                                timeGutterWidth: timeGutterWidth,
                              ),
                            ),
                          ),
                        ),

                        // Layer B: 7 Slim Day Dividers at 00:00 of each day
                        for (int dayIdx = 0; dayIdx < 7; dayIdx++)
                          Positioned(
                            top: dayIdx * daySlotHeight,
                            left: 8,
                            right: 8,
                            height: dayHeaderHeight,
                            child: _buildDayDividerBar(
                              context: context,
                              dayIdx: dayIdx,
                              isDark: isDark,
                              isAr: isAr,
                              accent: accent,
                            ),
                          ),

                        // Layer C: Real User Routine Tasks (with visual prayer-reaction segments)
                        for (final visual in widget.taskVisuals)
                          ..._buildTaskVisualWidgets(
                            visual: visual,
                            trackWidth: trackWidth,
                            isDark: isDark,
                            isAr: isAr,
                            isRtl: isRtl,
                          ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildDayDividerBar({
    required BuildContext context,
    required int dayIdx,
    required bool isDark,
    required bool isAr,
    required Color accent,
  }) {
    final wd = weekdayForDayIndex(dayIdx);
    final dayTasks = widget.routineTasks.where((t) => t.weekday == wd).toList();
    final dayLabel = WeekdayMultiSelector.labelFor(context, wd);

    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: isDark
            ? const Color(0xE0132238)
            : Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: accent.withValues(alpha: isDark ? 0.45 : 0.40),
          width: 1.1,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: accent, shape: BoxShape.circle),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Row(
              children: [
                Flexible(
                  child: Text(
                    dayLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 13.5,
                      color: isDark ? Colors.white : const Color(0xFF0F172A),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  dayTasks.isEmpty
                      ? (isAr ? '· فارغ' : '· Empty')
                      : (isAr
                          ? '· ${dayTasks.length}'
                          : '· ${dayTasks.length}'),
                  style: TextStyle(
                    fontSize: 11.5,
                    color: isDark ? Colors.white60 : const Color(0xFF64748B),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: EdgeInsets.zero,
              minimumSize: const Size(30, 30),
            ),
            icon: Icon(Icons.add_rounded, size: 18, color: accent),
            tooltip: isAr ? 'إضافة مهمة لهذا اليوم' : 'Add task to day',
            onPressed: () => widget.onAddTask(wd, null),
          ),
          IconButton(
            style: IconButton.styleFrom(
              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
              padding: EdgeInsets.zero,
              minimumSize: const Size(28, 30),
            ),
            icon: Icon(
              Icons.file_download_outlined,
              size: 16,
              color: isDark ? Colors.white70 : const Color(0xFF475569),
            ),
            tooltip: isAr ? 'استيراد من يوم آخر' : 'Import from another day',
            onPressed: () => widget.onImportDay(wd),
          ),
          if (dayTasks.isNotEmpty) ...[
            IconButton(
              style: IconButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: EdgeInsets.zero,
                minimumSize: const Size(28, 30),
              ),
              icon: Icon(
                Icons.drive_file_move_rtl_rounded,
                size: 16,
                color: isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488),
              ),
              tooltip: isAr ? 'تعميم هذا اليوم لأيام أخرى' : 'Copy day to others',
              onPressed: () => widget.onPushDay(wd, dayTasks),
            ),
            IconButton(
              style: IconButton.styleFrom(
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                padding: EdgeInsets.zero,
                minimumSize: const Size(28, 30),
              ),
              icon: const Icon(
                Icons.delete_sweep_outlined,
                size: 16,
                color: Colors.redAccent,
              ),
              tooltip: isAr ? 'مسح مهام هذا اليوم' : 'Clear day',
              onPressed: () => widget.onClearDay(wd, dayTasks.length),
            ),
          ],
        ],
      ),
    );
  }

  List<Widget> _buildTaskVisualWidgets({
    required TimelineTaskVisual visual,
    required double trackWidth,
    required bool isDark,
    required bool isAr,
    required bool isRtl,
  }) {
    final task = visual.originalTask;
    final laneWidth = trackWidth / math.max(1, visual.laneCount);
    final laneOffset = visual.laneIndex * laneWidth;
    final leftPos = isRtl
        ? 8.0 + laneOffset
        : timeGutterWidth + 8.0 + laneOffset;
    final cardWidth = math.max(48.0, laneWidth - 4.0);

    final bool isSleep = task.isSleepTime;
    final Color baseColor = isSleep
        ? (isDark ? const Color(0xFF6366F1) : const Color(0xFF4338CA))
        : (isDark ? SiyaqColors.accentGold : const Color(0xFFD97706));

    bool shownTitleOnce = false;
    final widgets = <Widget>[];

    for (final seg in visual.segments) {
      final topY = _yForMinuteOfWeek(seg.startMinOfWeek);
      final bottomY = _yForMinuteOfWeek(seg.endMinOfWeek);
      final height = math.max(24.0, bottomY - topY);

      final isNormal = seg.kind == TimelineSegmentKind.normal;
      final showHeader = isNormal && !shownTitleOnce;
      if (showHeader) shownTitleOnce = true;

      widgets.add(
        Positioned(
          top: topY,
          left: leftPos,
          width: cardWidth,
          height: height,
          child: GestureDetector(
            onTap: () => widget.onTapTask(task, visual.sourceWeekday, visual),
            child: _buildSegmentBox(
              seg: seg,
              visual: visual,
              baseColor: baseColor,
              height: height,
              showHeader: showHeader,
              isDark: isDark,
              isAr: isAr,
            ),
          ),
        ),
      );
    }

    return widgets;
  }

  Widget _buildSegmentBox({
    required TimelineTaskSegment seg,
    required TimelineTaskVisual visual,
    required Color baseColor,
    required double height,
    required bool showHeader,
    required bool isDark,
    required bool isAr,
  }) {
    final task = visual.originalTask;

    switch (seg.kind) {
      case TimelineSegmentKind.pausedForPrayer:
        // Distinct grayed-out hatched block right alongside the prayer window!
        final pName = isAr ? (seg.prayerNameAr ?? 'الصلاة') : (seg.prayerNameEn ?? 'Prayer');
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: CustomPaint(
            painter: _DiagonalHatchPainter(
              lineColor: isDark
                  ? Colors.white.withValues(alpha: 0.14)
                  : Colors.black.withValues(alpha: 0.09),
              bgColor: isDark
                  ? const Color(0xB8334155)
                  : const Color(0xD8E2E8F0),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: isDark
                      ? Colors.white.withValues(alpha: 0.24)
                      : const Color(0xFF94A3B8),
                  width: 1,
                ),
              ),
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                isAr ? '⏸ متوقف لـ $pName' : '⏸ Paused for $pName',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  fontWeight: FontWeight.w600,
                  color: isDark ? Colors.white70 : const Color(0xFF475569),
                ),
              ),
            ),
          ),
        );

      case TimelineSegmentKind.ghostOriginal:
        return Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
          decoration: BoxDecoration(
            color: baseColor.withValues(alpha: isDark ? 0.07 : 0.06),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: baseColor.withValues(alpha: 0.42),
              width: 1,
            ),
          ),
          child: Align(
            alignment: AlignmentDirectional.topStart,
            child: Text(
              isAr
                  ? '${task.title} (${_fmtHm(seg.startMinOfWeek)} · أصلي)'
                  : '${task.title} (${_fmtHm(seg.startMinOfWeek)} · original)',
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontStyle: FontStyle.italic,
                color: isDark ? Colors.white54 : const Color(0xFF64748B),
              ),
            ),
          ),
        );

      case TimelineSegmentKind.cancelled:
        final pName = isAr ? (seg.prayerNameAr ?? 'الصلاة') : (seg.prayerNameEn ?? 'Prayer');
        return ClipRRect(
          borderRadius: BorderRadius.circular(10),
          child: CustomPaint(
            painter: _DiagonalHatchPainter(
              lineColor: Colors.redAccent.withValues(alpha: 0.22),
              bgColor: Colors.redAccent.withValues(alpha: isDark ? 0.14 : 0.10),
            ),
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                border: Border.all(
                  color: Colors.redAccent.withValues(alpha: 0.45),
                ),
              ),
              alignment: AlignmentDirectional.centerStart,
              child: Text(
                isAr ? '✕ ملغى ($pName)' : '✕ Cancelled ($pName)',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 10.5,
                  decoration: TextDecoration.lineThrough,
                  color: isDark ? Colors.red[200] : Colors.red[800],
                ),
              ),
            ),
          ),
        );

      case TimelineSegmentKind.normal:
        final note = isAr ? visual.reactionNoteAr : visual.reactionNoteEn;
        final isCompact = height < 44;
        return Container(
          padding: EdgeInsets.symmetric(
            horizontal: 10,
            vertical: isCompact ? 3 : 6,
          ),
          decoration: BoxDecoration(
            color: isDark
                ? baseColor.withValues(alpha: 0.24)
                : baseColor.withValues(alpha: 0.15),
            borderRadius: BorderRadius.circular(13),
            border: Border.all(
              color: baseColor.withValues(alpha: isDark ? 0.65 : 0.55),
              width: 1.2,
            ),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(
                    task.isSleepTime
                        ? Icons.bedtime_rounded
                        : Icons.task_alt_rounded,
                    size: 13,
                    color: baseColor,
                  ),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(
                      showHeader
                          ? task.title
                          : (isAr ? '${task.title} (تكملة)' : '${task.title} (cont.)'),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        fontWeight: FontWeight.bold,
                        fontSize: isCompact ? 11.5 : 13,
                        color: isDark ? Colors.white : const Color(0xFF0F172A),
                      ),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '${_fmtHm(seg.startMinOfWeek)}–${_fmtHm(seg.endMinOfWeek)}',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w600,
                      color: isDark ? Colors.white70 : const Color(0xFF475569),
                    ),
                  ),
                ],
              ),
              if (!isCompact && note != null && showHeader && height >= 56) ...[
                const SizedBox(height: 3),
                Text(
                  note,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: isDark ? SiyaqColors.accentTeal : const Color(0xFF0F766E),
                  ),
                ),
              ],
            ],
          ),
        );
    }
  }
}

class _ContinuousTimelinePainter extends CustomPainter {
  final bool isDark;
  final bool isAr;
  final bool isRtl;
  final List<TimelinePrayerBand> prayerBands;
  final double dayHeaderHeight;
  final double hourHeight;
  final double daySlotHeight;
  final double timeGutterWidth;

  _ContinuousTimelinePainter({
    required this.isDark,
    required this.isAr,
    required this.isRtl,
    required this.prayerBands,
    required this.dayHeaderHeight,
    required this.hourHeight,
    required this.daySlotHeight,
    required this.timeGutterWidth,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final hourLinePaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.11)
          : const Color(0xFFCBD5E1).withValues(alpha: 0.85)
      ..strokeWidth = 1.0;

    final halfHourPaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.06)
          : const Color(0xFFE2E8F0)
      ..strokeWidth = 0.8;

    final dotPaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.25)
          : const Color(0xFF94A3B8);

    final trackLeft = isRtl ? 8.0 : timeGutterWidth + 8.0;
    final trackRight = isRtl ? size.width - timeGutterWidth - 8.0 : size.width - 8.0;
    final gutterX = isRtl ? size.width - timeGutterWidth : 4.0;
    final axisX = isRtl ? trackRight + 4.0 : trackLeft - 4.0;

    // 1. Draw vertical time ruler line
    final axisPaint = Paint()
      ..color = isDark
          ? Colors.white.withValues(alpha: 0.14)
          : const Color(0xFFCBD5E1)
      ..strokeWidth = 1.2;
    canvas.drawLine(
      Offset(axisX, dayHeaderHeight),
      Offset(axisX, 7 * daySlotHeight),
      axisPaint,
    );

    // 2. Draw subtle non-intrusive prayer bands FIRST (behind tasks)
    final prayerColor = isDark ? SiyaqColors.accentTeal : const Color(0xFF0D9488);
    final prayerFill = Paint()
      ..color = prayerColor.withValues(alpha: isDark ? 0.12 : 0.09);
    final prayerBorder = Paint()
      ..color = prayerColor.withValues(alpha: isDark ? 0.35 : 0.32)
      ..strokeWidth = 1.0;

    for (final p in prayerBands) {
      final topY = p.dayIndex * daySlotHeight +
          dayHeaderHeight +
          (p.startMinOfDay / 60.0) * hourHeight;
      final botY = p.dayIndex * daySlotHeight +
          dayHeaderHeight +
          (p.endMinOfDay / 60.0) * hourHeight;
      final h = math.max(14.0, botY - topY);

      final rect = RRect.fromRectAndRadius(
        Rect.fromLTRB(trackLeft, topY, trackRight, topY + h),
        const Radius.circular(6),
      );
      canvas.drawRRect(rect, prayerFill);
      canvas.drawLine(
        Offset(trackLeft, topY),
        Offset(trackRight, topY),
        prayerBorder,
      );

      final hh = p.startTime.hour.toString().padLeft(2, '0');
      final mm = p.startTime.minute.toString().padLeft(2, '0');
      final label = '${isAr ? p.nameAr : p.nameEn} $hh:$mm';
      final tp = TextPainter(
        text: TextSpan(
          text: '🕌 $label',
          style: TextStyle(
            fontSize: 10,
            fontWeight: FontWeight.w700,
            color: prayerColor.withValues(alpha: isDark ? 0.92 : 0.95),
          ),
        ),
        textDirection: isAr ? TextDirection.rtl : TextDirection.ltr,
      )..layout();
      final labelX = isRtl ? trackLeft + 6 : trackRight - tp.width - 6;
      tp.paint(canvas, Offset(labelX, topY + (h - tp.height) / 2));
    }

    // 3. Draw 24 hours + 30-minute ticks/dots for all 7 days
    for (int dayIdx = 0; dayIdx < 7; dayIdx++) {
      final dayBaseY = dayIdx * daySlotHeight + dayHeaderHeight;
      for (int h = 0; h < 24; h++) {
        final y = dayBaseY + h * hourHeight;

        // Full hour line
        canvas.drawLine(Offset(trackLeft, y), Offset(trackRight, y), hourLinePaint);
        canvas.drawCircle(Offset(axisX, y), 2.3, dotPaint);

        // Hour text label
        final hourText = '${h.toString().padLeft(2, '0')}:00';
        final tp = TextPainter(
          text: TextSpan(
            text: hourText,
            style: TextStyle(
              fontSize: 10.5,
              fontWeight: FontWeight.w600,
              color: isDark ? Colors.white54 : const Color(0xFF64748B),
            ),
          ),
          textDirection: TextDirection.ltr,
        )..layout();
        tp.paint(canvas, Offset(gutterX + 4, y - tp.height / 2));

        // Half-hour (30 min) dotted/dashed line + subtle dot on ruler
        final halfY = y + hourHeight / 2;
        canvas.drawCircle(Offset(axisX, halfY), 1.5, dotPaint);
        const dashW = 5.0;
        const dashGap = 5.0;
        double x = trackLeft;
        while (x < trackRight) {
          canvas.drawLine(
            Offset(x, halfY),
            Offset(math.min(x + dashW, trackRight), halfY),
            halfHourPaint,
          );
          x += dashW + dashGap;
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant _ContinuousTimelinePainter oldDelegate) {
    return oldDelegate.isDark != isDark ||
        oldDelegate.isAr != isAr ||
        oldDelegate.prayerBands != prayerBands;
  }
}

class _DiagonalHatchPainter extends CustomPainter {
  final Color lineColor;
  final Color bgColor;

  _DiagonalHatchPainter({required this.lineColor, required this.bgColor});

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(Offset.zero & size, Paint()..color = bgColor);
    final p = Paint()
      ..color = lineColor
      ..strokeWidth = 1.4;
    const step = 9.0;
    for (double x = -size.height; x < size.width + size.height; x += step) {
      canvas.drawLine(Offset(x, size.height), Offset(x + size.height, 0), p);
    }
  }

  @override
  bool shouldRepaint(covariant _DiagonalHatchPainter oldDelegate) =>
      oldDelegate.lineColor != lineColor || oldDelegate.bgColor != bgColor;
}
