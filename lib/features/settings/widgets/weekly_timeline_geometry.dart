import 'dart:math' as math;
import '../../../core/models/prayer_config.dart';
import '../../../core/models/prayer_times.dart';
import '../../../core/models/task_item.dart';
import '../../../core/services/schedule_adjuster.dart';

/// Ordered week matching Meeqaf's Saturday -> Friday flow.
const List<int> kOrderedWeekdays = [6, 7, 1, 2, 3, 4, 5];

int dayIndexForWeekday(int weekday) {
  final idx = kOrderedWeekdays.indexOf(weekday);
  return idx == -1 ? 0 : idx;
}

int weekdayForDayIndex(int dayIndex) =>
    kOrderedWeekdays[dayIndex.clamp(0, kOrderedWeekdays.length - 1)];

DateTime nextDateForWeekday(int weekday, {DateTime? reference}) {
  final now = reference ?? DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final diff = (weekday - today.weekday + 7) % 7;
  return today.add(Duration(days: diff));
}

class TimelinePrayerBand {
  final int dayIndex;
  final int weekday;
  final String nameAr;
  final String nameEn;
  final int startMinOfWeek;
  final int endMinOfWeek;
  final DateTime startTime;
  final DateTime endTime;

  const TimelinePrayerBand({
    required this.dayIndex,
    required this.weekday,
    required this.nameAr,
    required this.nameEn,
    required this.startMinOfWeek,
    required this.endMinOfWeek,
    required this.startTime,
    required this.endTime,
  });

  int get startMinOfDay => startMinOfWeek - (dayIndex * 1440);
  int get endMinOfDay => endMinOfWeek - (dayIndex * 1440);
}

enum TimelineSegmentKind {
  normal,
  pausedForPrayer,
  ghostOriginal,
  cancelled,
}

class TimelineTaskSegment {
  final int startMinOfWeek;
  final int endMinOfWeek;
  final TimelineSegmentKind kind;
  final String? prayerNameAr;
  final String? prayerNameEn;

  const TimelineTaskSegment({
    required this.startMinOfWeek,
    required this.endMinOfWeek,
    required this.kind,
    this.prayerNameAr,
    this.prayerNameEn,
  });

  int get durationMinutes => math.max(0, endMinOfWeek - startMinOfWeek);
}

class TimelineTaskVisual {
  final TaskItem originalTask;
  final int sourceDayIndex;
  final int sourceWeekday;
  final int boundingStartMin;
  final int boundingEndMin;
  final List<TimelineTaskSegment> segments;
  final String? reactionNoteAr;
  final String? reactionNoteEn;
  final int laneIndex;
  final int laneCount;

  const TimelineTaskVisual({
    required this.originalTask,
    required this.sourceDayIndex,
    required this.sourceWeekday,
    required this.boundingStartMin,
    required this.boundingEndMin,
    required this.segments,
    this.reactionNoteAr,
    this.reactionNoteEn,
    this.laneIndex = 0,
    this.laneCount = 1,
  });

  TimelineTaskVisual copyWithLane({
    required int laneIndex,
    required int laneCount,
  }) {
    return TimelineTaskVisual(
      originalTask: originalTask,
      sourceDayIndex: sourceDayIndex,
      sourceWeekday: sourceWeekday,
      boundingStartMin: boundingStartMin,
      boundingEndMin: boundingEndMin,
      segments: segments,
      reactionNoteAr: reactionNoteAr,
      reactionNoteEn: reactionNoteEn,
      laneIndex: laneIndex,
      laneCount: laneCount,
    );
  }
}

/// Pure geometry engine for the 7-day continuous timeline and weekly calendar grid.
/// Never injects synthetic prayer tasks or free-time tasks into the task list.
class WeeklyTimelineGeometry {
  static const int totalWeekMinutes = 7 * 1440; // 10080

  static List<TimelinePrayerBand> buildPrayerBands({
    required Map<int, PrayerTimes?> prayersByWeekday,
    required Map<String, PrayerConfig> prayerConfigs,
  }) {
    final adjuster = ScheduleAdjuster(prayerConfigs: prayerConfigs);
    final bands = <TimelinePrayerBand>[];

    for (int dayIdx = 0; dayIdx < kOrderedWeekdays.length; dayIdx++) {
      final wd = kOrderedWeekdays[dayIdx];
      final prayers = prayersByWeekday[wd];
      if (prayers == null) continue;

      final slots = [
        ('الفجر', 'Fajr', prayers.fajr),
        ('الظهر', 'Dhuhr', prayers.dhuhr),
        ('العصر', 'Asr', prayers.asr),
        ('المغرب', 'Maghrib', prayers.maghrib),
        ('العشاء', 'Isha', prayers.isha),
      ];

      for (final (nameAr, nameEn, adhan) in slots) {
        final block = adjuster.getPrayerBlock(nameEn, adhan);
        if (block == null) continue;
        final start = block['start']!;
        final end = block['end']!;
        final startMinDay = start.hour * 60 + start.minute;
        var endMinDay = end.hour * 60 + end.minute;
        if (endMinDay <= startMinDay) endMinDay += 1440;

        final startWeek = dayIdx * 1440 + startMinDay;
        final endWeek = math.min(totalWeekMinutes, dayIdx * 1440 + endMinDay);
        bands.add(
          TimelinePrayerBand(
            dayIndex: dayIdx,
            weekday: wd,
            nameAr: nameAr,
            nameEn: nameEn,
            startMinOfWeek: startWeek,
            endMinOfWeek: endWeek,
            startTime: start,
            endTime: end,
          ),
        );
      }
    }

    bands.sort((a, b) => a.startMinOfWeek.compareTo(b.startMinOfWeek));
    return bands;
  }

  static List<TimelineTaskVisual> buildTaskVisuals({
    required List<TaskItem> routineTasks,
    required List<TimelinePrayerBand> prayerBands,
  }) {
    final rawVisuals = <TimelineTaskVisual>[];

    for (final task in routineTasks) {
      final wd = task.weekday;
      if (wd == null) continue;
      final dayIdx = dayIndexForWeekday(wd);
      final startMinDay = task.startTime.hour * 60 + task.startTime.minute;
      var endMinDay = task.endTime.hour * 60 + task.endTime.minute;
      if (endMinDay <= startMinDay) endMinDay += 1440;
      final duration = endMinDay - startMinDay;

      final rawStart = dayIdx * 1440 + startMinDay;
      final rawEnd = rawStart + duration;

      final visual = _computeTaskVisual(
        task: task,
        dayIdx: dayIdx,
        weekday: wd,
        rawStart: rawStart,
        rawEnd: rawEnd,
        prayerBands: prayerBands,
      );
      rawVisuals.add(visual);
    }

    rawVisuals.sort((a, b) {
      final cmp = a.boundingStartMin.compareTo(b.boundingStartMin);
      return cmp != 0 ? cmp : a.boundingEndMin.compareTo(b.boundingEndMin);
    });

    return _assignLanes(rawVisuals);
  }

  static TimelineTaskVisual _computeTaskVisual({
    required TaskItem task,
    required int dayIdx,
    required int weekday,
    required int rawStart,
    required int rawEnd,
    required List<TimelinePrayerBand> prayerBands,
  }) {
    final clampedRawEnd = math.min(totalWeekMinutes, rawEnd);
    final duration = rawEnd - rawStart;

    if (task.isSleepTime || task.prayerReaction == 'none') {
      return TimelineTaskVisual(
        originalTask: task,
        sourceDayIndex: dayIdx,
        sourceWeekday: weekday,
        boundingStartMin: rawStart,
        boundingEndMin: clampedRawEnd,
        segments: [
          TimelineTaskSegment(
            startMinOfWeek: rawStart,
            endMinOfWeek: clampedRawEnd,
            kind: TimelineSegmentKind.normal,
          ),
        ],
      );
    }

    // Find overlapping prayers within [rawStart, clampedRawEnd]
    final conflicts = prayerBands
        .where(
          (p) =>
              rawStart < p.endMinOfWeek && clampedRawEnd > p.startMinOfWeek,
        )
        .toList();

    if (conflicts.isEmpty) {
      return TimelineTaskVisual(
        originalTask: task,
        sourceDayIndex: dayIdx,
        sourceWeekday: weekday,
        boundingStartMin: rawStart,
        boundingEndMin: clampedRawEnd,
        segments: [
          TimelineTaskSegment(
            startMinOfWeek: rawStart,
            endMinOfWeek: clampedRawEnd,
            kind: TimelineSegmentKind.normal,
          ),
        ],
      );
    }

    final firstPrayer = conflicts.first;

    switch (task.prayerReaction) {
      case 'pause':
        // Render normal segment before prayer, gray/muted paused segment during prayer,
        // and normal continuation segment after prayer (preserving total task work time!).
        final segments = <TimelineTaskSegment>[];
        int cursor = rawStart;
        int remainingWork = duration;
        final pausedPrayerNamesAr = <String>[];
        final pausedPrayerNamesEn = <String>[];

        for (final p in prayerBands) {
          if (remainingWork <= 0) break;
          if (p.endMinOfWeek <= cursor) continue;
          final tentativeEnd = cursor + remainingWork;
          if (p.startMinOfWeek >= tentativeEnd) break;

          // Work before prayer
          if (p.startMinOfWeek > cursor) {
            final workBefore = math.min(remainingWork, p.startMinOfWeek - cursor);
            segments.add(
              TimelineTaskSegment(
                startMinOfWeek: cursor,
                endMinOfWeek: math.min(totalWeekMinutes, cursor + workBefore),
                kind: TimelineSegmentKind.normal,
              ),
            );
            remainingWork -= workBefore;
          }

          // Paused gray block across prayer window
          final pauseStart = math.max(cursor, p.startMinOfWeek);
          final pauseEnd = math.min(totalWeekMinutes, p.endMinOfWeek);
          if (pauseEnd > pauseStart) {
            segments.add(
              TimelineTaskSegment(
                startMinOfWeek: pauseStart,
                endMinOfWeek: pauseEnd,
                kind: TimelineSegmentKind.pausedForPrayer,
                prayerNameAr: p.nameAr,
                prayerNameEn: p.nameEn,
              ),
            );
            pausedPrayerNamesAr.add(p.nameAr);
            pausedPrayerNamesEn.add(p.nameEn);
          }
          cursor = pauseEnd;
        }

        if (remainingWork > 0 && cursor < totalWeekMinutes) {
          segments.add(
            TimelineTaskSegment(
              startMinOfWeek: cursor,
              endMinOfWeek: math.min(totalWeekMinutes, cursor + remainingWork),
              kind: TimelineSegmentKind.normal,
            ),
          );
        }

        final boundStart = segments.first.startMinOfWeek;
        final boundEnd = segments.last.endMinOfWeek;
        return TimelineTaskVisual(
          originalTask: task,
          sourceDayIndex: dayIdx,
          sourceWeekday: weekday,
          boundingStartMin: boundStart,
          boundingEndMin: boundEnd,
          segments: segments,
          reactionNoteAr: '⏸ متوقف أثناء ${pausedPrayerNamesAr.join(' و ')} ثم يستكمل',
          reactionNoteEn: '⏸ Pauses for ${pausedPrayerNamesEn.join(' & ')} then resumes',
        );

      case 'shift':
        final shiftedStart = firstPrayer.endMinOfWeek;
        final shiftedEnd = math.min(totalWeekMinutes, shiftedStart + duration);
        final segments = <TimelineTaskSegment>[
          TimelineTaskSegment(
            startMinOfWeek: rawStart,
            endMinOfWeek: clampedRawEnd,
            kind: TimelineSegmentKind.ghostOriginal,
            prayerNameAr: firstPrayer.nameAr,
            prayerNameEn: firstPrayer.nameEn,
          ),
          TimelineTaskSegment(
            startMinOfWeek: shiftedStart,
            endMinOfWeek: shiftedEnd,
            kind: TimelineSegmentKind.normal,
            prayerNameAr: firstPrayer.nameAr,
            prayerNameEn: firstPrayer.nameEn,
          ),
        ];
        return TimelineTaskVisual(
          originalTask: task,
          sourceDayIndex: dayIdx,
          sourceWeekday: weekday,
          boundingStartMin: math.min(rawStart, shiftedStart),
          boundingEndMin: math.max(clampedRawEnd, shiftedEnd),
          segments: segments,
          reactionNoteAr: '↪ مؤجل بعد صلاة ${firstPrayer.nameAr}',
          reactionNoteEn: '↪ Shifted after ${firstPrayer.nameEn}',
        );

      case 'shift_before':
        final shiftedEnd = firstPrayer.startMinOfWeek;
        final shiftedStart = math.max(0, shiftedEnd - duration);
        final segments = <TimelineTaskSegment>[
          TimelineTaskSegment(
            startMinOfWeek: shiftedStart,
            endMinOfWeek: shiftedEnd,
            kind: TimelineSegmentKind.normal,
            prayerNameAr: firstPrayer.nameAr,
            prayerNameEn: firstPrayer.nameEn,
          ),
          TimelineTaskSegment(
            startMinOfWeek: rawStart,
            endMinOfWeek: clampedRawEnd,
            kind: TimelineSegmentKind.ghostOriginal,
            prayerNameAr: firstPrayer.nameAr,
            prayerNameEn: firstPrayer.nameEn,
          ),
        ];
        return TimelineTaskVisual(
          originalTask: task,
          sourceDayIndex: dayIdx,
          sourceWeekday: weekday,
          boundingStartMin: math.min(rawStart, shiftedStart),
          boundingEndMin: math.max(clampedRawEnd, shiftedEnd),
          segments: segments,
          reactionNoteAr: '↩ مقدم قبل صلاة ${firstPrayer.nameAr}',
          reactionNoteEn: '↩ Shifted before ${firstPrayer.nameEn}',
        );

      case 'cancel':
        // Normal outside prayer, faded/cancelled strikethrough across conflicting prayer slice
        final segments = <TimelineTaskSegment>[];
        int cursor = rawStart;
        for (final p in conflicts) {
          if (p.startMinOfWeek > cursor) {
            segments.add(
              TimelineTaskSegment(
                startMinOfWeek: cursor,
                endMinOfWeek: math.min(clampedRawEnd, p.startMinOfWeek),
                kind: TimelineSegmentKind.normal,
              ),
            );
          }
          final cStart = math.max(cursor, p.startMinOfWeek);
          final cEnd = math.min(clampedRawEnd, p.endMinOfWeek);
          if (cEnd > cStart) {
            segments.add(
              TimelineTaskSegment(
                startMinOfWeek: cStart,
                endMinOfWeek: cEnd,
                kind: TimelineSegmentKind.cancelled,
                prayerNameAr: p.nameAr,
                prayerNameEn: p.nameEn,
              ),
            );
          }
          cursor = math.max(cursor, cEnd);
        }
        if (cursor < clampedRawEnd) {
          segments.add(
            TimelineTaskSegment(
              startMinOfWeek: cursor,
              endMinOfWeek: clampedRawEnd,
              kind: TimelineSegmentKind.normal,
            ),
          );
        }
        return TimelineTaskVisual(
          originalTask: task,
          sourceDayIndex: dayIdx,
          sourceWeekday: weekday,
          boundingStartMin: rawStart,
          boundingEndMin: clampedRawEnd,
          segments: segments,
          reactionNoteAr: '✕ يُلغى الجزء المتعارض مع صلاة ${firstPrayer.nameAr}',
          reactionNoteEn: '✕ Overlap cancelled for ${firstPrayer.nameEn}',
        );

      default:
        return TimelineTaskVisual(
          originalTask: task,
          sourceDayIndex: dayIdx,
          sourceWeekday: weekday,
          boundingStartMin: rawStart,
          boundingEndMin: clampedRawEnd,
          segments: [
            TimelineTaskSegment(
              startMinOfWeek: rawStart,
              endMinOfWeek: clampedRawEnd,
              kind: TimelineSegmentKind.normal,
            ),
          ],
        );
    }
  }

  /// Groups overlapping tasks into connected clusters and assigns side-by-side lanes.
  static List<TimelineTaskVisual> _assignLanes(
    List<TimelineTaskVisual> sorted,
  ) {
    if (sorted.isEmpty) return const [];
    final result = <TimelineTaskVisual>[];
    final cluster = <TimelineTaskVisual>[];
    int clusterEnd = -1;

    void flushCluster() {
      if (cluster.isEmpty) return;
      final laneEnds = <int>[];
      final assigned = <(TimelineTaskVisual, int)>[];

      for (final item in cluster) {
        int chosen = -1;
        for (int i = 0; i < laneEnds.length; i++) {
          if (laneEnds[i] <= item.boundingStartMin) {
            chosen = i;
            laneEnds[i] = item.boundingEndMin;
            break;
          }
        }
        if (chosen == -1) {
          chosen = laneEnds.length;
          laneEnds.add(item.boundingEndMin);
        }
        assigned.add((item, chosen));
      }

      final totalLanes = laneEnds.length;
      for (final (item, lane) in assigned) {
        result.add(item.copyWithLane(laneIndex: lane, laneCount: totalLanes));
      }
      cluster.clear();
    }

    for (final item in sorted) {
      if (cluster.isEmpty || item.boundingStartMin < clusterEnd) {
        cluster.add(item);
        clusterEnd = math.max(clusterEnd, item.boundingEndMin);
      } else {
        flushCluster();
        cluster.add(item);
        clusterEnd = item.boundingEndMin;
      }
    }
    flushCluster();
    return result;
  }
}
