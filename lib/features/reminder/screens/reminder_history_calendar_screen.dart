import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:scrollless/core/models/reminder_record.dart';
import 'package:scrollless/core/theme/app_theme.dart';
import 'package:scrollless/features/reminder/providers/reminder_providers.dart';
import 'package:scrollless/features/reminder/widgets/reminder_history_row.dart';

// Halaman kalender bulanan untuk melihat seluruh riwayat pengingat.
// Setiap bulan disusun dalam grid tujuh kali enam dengan titik status di setiap tanggal,
// lalu mengetuk tanggal akan menampilkan daftar catatan hari tersebut di bawah kalender.
class ReminderHistoryCalendarScreen extends ConsumerStatefulWidget {
  const ReminderHistoryCalendarScreen({super.key, this.now});

  // Parameter opsional untuk pengujian agar tanggalnya tetap; pada pemakaian biasa langsung memakai waktu sekarang.
  final DateTime? now;

  @override
  ConsumerState<ReminderHistoryCalendarScreen> createState() =>
      _ReminderHistoryCalendarScreenState();
}

class _ReminderHistoryCalendarScreenState
    extends ConsumerState<ReminderHistoryCalendarScreen> {
  static const _weekdays = <String>[
    'Mon',
    'Tue',
    'Wed',
    'Thu',
    'Fri',
    'Sat',
    'Sun',
  ];

  late final DateTime _today;
  late DateTime _visibleMonth;
  late DateTime _selectedDay;

  @override
  void initState() {
    super.initState();
    final now = widget.now ?? DateTime.now();
    _today = DateTime(now.year, now.month, now.day);
    _visibleMonth = DateTime(now.year, now.month);
    _selectedDay = _today;
  }

  bool get _canGoNext =>
      _visibleMonth.year < _today.year ||
      (_visibleMonth.year == _today.year && _visibleMonth.month < _today.month);

  void _selectDay(DateTime day) {
    final normalized = _dayOf(day);
    setState(() {
      if (normalized.year != _visibleMonth.year ||
          normalized.month != _visibleMonth.month) {
        _visibleMonth = DateTime(normalized.year, normalized.month);
      }
      _selectedDay = normalized;
    });
  }

  void _changeMonth(int delta) {
    if (delta > 0 && !_canGoNext) return;

    final next = DateTime(_visibleMonth.year, _visibleMonth.month + delta);
    final records =
        ref.read(historyListProvider).value ?? const <ReminderRecord>[];
    final nextMonthRecords = records
        .where(
          (r) =>
              r.notifiedAt.year == next.year &&
              r.notifiedAt.month == next.month,
        )
        .toList();

    DateTime selected;
    if (next.year == _today.year && next.month == _today.month) {
      selected = _today;
    } else if (nextMonthRecords.isNotEmpty) {
      final latest = nextMonthRecords.reduce(
        (a, b) => a.notifiedAt.isAfter(b.notifiedAt) ? a : b,
      );
      selected = _dayOf(latest.notifiedAt);
    } else {
      selected = DateTime(next.year, next.month, 1);
    }

    setState(() {
      _visibleMonth = next;
      _selectedDay = selected;
    });
  }

  @override
  Widget build(BuildContext context) {
    final history = ref.watch(historyListProvider);

    return Scaffold(
      appBar: AppBar(
        title: Text('Reminder history', style: AppTextStyles.titleSection),
      ),
      body: history.when(
        data: _buildCalendar,
        loading: () => const Center(
          child: CircularProgressIndicator(color: AppColors.actionPrimary),
        ),
        error: (_, _) => Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text('Couldn’t load history.', style: AppTextStyles.bodyMedium),
              TextButton(
                onPressed: () => ref.invalidate(historyListProvider),
                child: const Text('Retry'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCalendar(List<ReminderRecord> records) {
    final byDay = <DateTime, List<ReminderRecord>>{};
    for (final record in records) {
      byDay.putIfAbsent(_dayOf(record.notifiedAt), () => []).add(record);
    }

    final monthRecords = records
        .where(
          (r) =>
              r.notifiedAt.year == _visibleMonth.year &&
              r.notifiedAt.month == _visibleMonth.month,
        )
        .toList();
    final daysWithRecords = monthRecords
        .map((r) => _dayOf(r.notifiedAt))
        .toSet()
        .length;
    final selectedRecords =
        byDay[_dayOf(_selectedDay)] ?? const <ReminderRecord>[];

    final first = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final leading = first.weekday - 1;
    final daysInMonth = DateTime(
      _visibleMonth.year,
      _visibleMonth.month + 1,
      0,
    ).day;
    final cellCount = ((leading + daysInMonth + 6) ~/ 7) * 7;
    final start = first.subtract(Duration(days: leading));
    final days = List<DateTime>.generate(
      cellCount,
      (index) => start.add(Duration(days: index)),
    );

    return ListView(
      padding: const EdgeInsets.all(AppSpacing.s16),
      children: [
        Row(
          children: [
            IconButton(
              key: const Key('calendar-prev'),
              onPressed: () => _changeMonth(-1),
              tooltip: 'Previous month',
              icon: const Icon(Icons.chevron_left),
            ),
            Expanded(
              child: Text(
                DateFormat('MMMM yyyy').format(_visibleMonth),
                textAlign: TextAlign.center,
                style: AppTextStyles.titleMedium,
              ),
            ),
            IconButton(
              key: const Key('calendar-next'),
              onPressed: _canGoNext ? () => _changeMonth(1) : null,
              tooltip: 'Next month',
              icon: const Icon(Icons.chevron_right),
            ),
          ],
        ),
        Row(
          children: [
            for (final label in _weekdays)
              Expanded(
                child: Text(
                  label,
                  textAlign: TextAlign.center,
                  style: AppTextStyles.labelSmall,
                ),
              ),
          ],
        ),
        const SizedBox(height: AppSpacing.s4),
        GridView.count(
          crossAxisCount: 7,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          crossAxisSpacing: AppSpacing.s4,
          mainAxisSpacing: AppSpacing.s4,
          childAspectRatio: 1,
          children: [for (final day in days) _dayCell(day, byDay)],
        ),
        const SizedBox(height: AppSpacing.s12),
        const Wrap(
          alignment: WrapAlignment.center,
          spacing: AppSpacing.s12,
          runSpacing: AppSpacing.s4,
          children: [
            _LegendItem(color: AppColors.statusWithin, label: 'Taken Break'),
            _LegendItem(color: AppColors.statusOver, label: 'Continued'),
            _LegendItem(color: AppColors.textSecondary, label: 'Reminder sent'),
          ],
        ),
        const SizedBox(height: AppSpacing.s16),
        _dayDetail(selectedRecords),
        const SizedBox(height: AppSpacing.s16),
        Row(
          children: [
            Expanded(
              child: _SummaryTile(
                value: '$daysWithRecords',
                label: 'days with reminders',
              ),
            ),
            const SizedBox(width: AppSpacing.s12),
            Expanded(
              child: _SummaryTile(
                value: '${monthRecords.length}',
                label: 'events this month',
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _dayCell(DateTime day, Map<DateTime, List<ReminderRecord>> byDay) {
    final inMonth =
        day.year == _visibleMonth.year && day.month == _visibleMonth.month;
    final isToday = _sameDay(day, _today);
    final isSelected = _sameDay(day, _selectedDay);
    final dayRecords = byDay[day] ?? const <ReminderRecord>[];

    return InkWell(
      key: ValueKey('calendar-day-${_keyOf(day)}'),
      onTap: () => _selectDay(day),
      borderRadius: BorderRadius.circular(AppSpacing.s12),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.s4),
        decoration: BoxDecoration(
          color: isSelected ? AppColors.surfaceTonal : null,
          borderRadius: BorderRadius.circular(AppSpacing.s12),
          border: isSelected
              ? Border.all(color: AppColors.actionPrimary, width: 2)
              : isToday
              ? Border.all(color: AppColors.textPrimary)
              : null,
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              '${day.day}',
              style:
                  (inMonth
                          ? AppTextStyles.labelMedium
                          : AppTextStyles.labelSmall)
                      .copyWith(
                        color: inMonth
                            ? AppColors.textPrimary
                            : AppColors.textDisabled,
                      ),
            ),
            const SizedBox(height: 2),
            SizedBox(
              height: 5,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (final record in dayRecords.take(3))
                    Container(
                      width: 4,
                      height: 4,
                      margin: const EdgeInsets.symmetric(horizontal: 1),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: reminderOutcomeDotColor(record.outcome),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _dayDetail(List<ReminderRecord> records) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s16),
      decoration: BoxDecoration(
        color: AppColors.surfaceDefault,
        borderRadius: BorderRadius.circular(AppRadius.card),
        boxShadow: AppShadows.cardSubtle,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  DateFormat('EEEE, d MMMM').format(_selectedDay),
                  style: AppTextStyles.titleSection,
                ),
              ),
              if (_sameDay(_selectedDay, _today))
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: AppSpacing.s8,
                    vertical: AppSpacing.s4,
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceStatus,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                  child: Text('Today', style: AppTextStyles.labelSmall),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.s8),
          if (records.isEmpty)
            const _EmptyDay()
          else
            for (var i = 0; i < records.length; i++) ...[
              if (i > 0)
                const Divider(
                  height: AppSpacing.s24,
                  color: AppColors.borderSubtle,
                ),
              ReminderHistoryRow(
                record: records[i],
                timestampLabel: DateFormat('HH:mm')
                    .format(records[i].notifiedAt),
              ),
            ],
        ],
      ),
    );
  }
}

class _EmptyDay extends StatelessWidget {
  const _EmptyDay();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s24),
      child: Column(
        children: [
          Container(
            width: AppSpacing.touchTarget,
            height: AppSpacing.touchTarget,
            decoration: BoxDecoration(
              color: AppColors.surfaceStatus,
              borderRadius: BorderRadius.circular(AppSpacing.s12),
            ),
            child: const Icon(
              Icons.notifications_none,
              size: AppSpacing.s24,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: AppSpacing.s12),
          Text(
            'No reminders on this day',
            textAlign: TextAlign.center,
            style: AppTextStyles.titleMedium,
          ),
          const SizedBox(height: AppSpacing.s4),
          Text(
            'Pick another date or leave it as is.',
            textAlign: TextAlign.center,
            style: AppTextStyles.bodySmall,
          ),
        ],
      ),
    );
  }
}

class _LegendItem extends StatelessWidget {
  const _LegendItem({required this.color, required this.label});

  final Color color;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(shape: BoxShape.circle, color: color),
        ),
        const SizedBox(width: AppSpacing.s4),
        Text(label, style: AppTextStyles.labelSmall),
      ],
    );
  }
}

class _SummaryTile extends StatelessWidget {
  const _SummaryTile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.s12),
      decoration: BoxDecoration(
        color: AppColors.surfaceStatus,
        borderRadius: BorderRadius.circular(AppSpacing.s12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(value, style: AppTextStyles.titleMedium),
          const SizedBox(height: AppSpacing.s4),
          Text(label, style: AppTextStyles.bodySmall),
        ],
      ),
    );
  }
}

DateTime _dayOf(DateTime value) => DateTime(value.year, value.month, value.day);

bool _sameDay(DateTime a, DateTime b) =>
    a.year == b.year && a.month == b.month && a.day == b.day;

String _keyOf(DateTime value) {
  final month = value.month.toString().padLeft(2, '0');
  final day = value.day.toString().padLeft(2, '0');
  return '${value.year}-$month-$day';
}
