import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:table_calendar/table_calendar.dart';

import '../../models/availability_model.dart';
import '../../providers/auth_provider.dart';
import '../../providers/availability_provider.dart';
import '../../utils/helpers.dart';
import '../../widgets/custom_button.dart';

class AvailabilityScreen extends StatefulWidget {
  const AvailabilityScreen({super.key});

  @override
  State<AvailabilityScreen> createState() => _AvailabilityScreenState();
}

class _AvailabilityScreenState extends State<AvailabilityScreen> {
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;

  static const _days = [
    'monday',
    'tuesday',
    'wednesday',
    'thursday',
    'friday',
    'saturday',
    'sunday',
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final uid = context.read<AuthProvider>().user?.uid;
      if (uid != null) context.read<AvailabilityProvider>().load(uid);
    });
  }

  Future<void> _pickTime(String day, DaySchedule schedule, bool isStart) async {
    final parsed = _parseTime(isStart ? schedule.startTime : schedule.endTime);
    final picked = await showTimePicker(
      context: context,
      initialTime: parsed ?? TimeOfDay.now(),
    );
    if (picked == null || !mounted) return;

    final formatted = DateFormat(
      'hh:mm a',
    ).format(DateTime(2000, 1, 1, picked.hour, picked.minute));

    final updated = isStart
        ? schedule.copyWith(startTime: formatted)
        : schedule.copyWith(endTime: formatted);

    context.read<AvailabilityProvider>().updateDaySchedule(day, updated);
  }

  TimeOfDay? _parseTime(String value) {
    try {
      final dt = DateFormat('hh:mm a').parse(value);
      return TimeOfDay(hour: dt.hour, minute: dt.minute);
    } catch (_) {
      return null;
    }
  }

  Future<void> _save() async {
    final ok = await context.read<AvailabilityProvider>().save();
    if (mounted) {
      Helpers.showSnack(
        context,
        ok
            ? 'Availability saved'
            : context.read<AvailabilityProvider>().errorMessage ??
                  'Save failed',
        isSuccess: ok,
        isError: !ok,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AvailabilityProvider>();
    final availability = provider.availability;

    return Scaffold(
      appBar: AppBar(title: const Text('Availability')),
      body: provider.isLoading && availability == null
          ? const Center(child: CircularProgressIndicator())
          : availability == null
          ? const Center(child: Text('Could not load availability'))
          : RefreshIndicator(
              onRefresh: () async {
                final uid = context.read<AuthProvider>().user?.uid;
                if (uid != null) {
                  await context.read<AvailabilityProvider>().load(uid);
                }
              },
              child: SingleChildScrollView(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Weekly Schedule',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    ..._days.map((day) {
                      final schedule =
                          availability.weeklySchedule[day] ??
                          const DaySchedule(
                            isAvailable: false,
                            startTime: '08:00 AM',
                            endTime: '06:00 PM',
                          );
                      return Card(
                        margin: const EdgeInsets.only(bottom: 8),
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Column(
                            children: [
                              SwitchListTile(
                                contentPadding: EdgeInsets.zero,
                                title: Text(day.capitalize),
                                value: schedule.isAvailable,
                                onChanged: (v) => provider.updateDaySchedule(
                                  day,
                                  schedule.copyWith(isAvailable: v),
                                ),
                              ),
                              if (schedule.isAvailable)
                                Row(
                                  children: [
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () =>
                                            _pickTime(day, schedule, true),
                                        child: Text(
                                          'Start: ${schedule.startTime}',
                                        ),
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                    Expanded(
                                      child: OutlinedButton(
                                        onPressed: () =>
                                            _pickTime(day, schedule, false),
                                        child: Text('End: ${schedule.endTime}'),
                                      ),
                                    ),
                                  ],
                                ),
                            ],
                          ),
                        ),
                      );
                    }),
                    const SizedBox(height: 24),
                    Text(
                      'Blocked Dates',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 8),
                    TableCalendar(
                      firstDay: DateTime.utc(2020),
                      lastDay: DateTime.utc(2030, 12, 31),
                      focusedDay: _focusedDay,
                      selectedDayPredicate: (day) =>
                          _selectedDay != null && isSameDay(_selectedDay!, day),
                      onDaySelected: (selected, focused) {
                        setState(() {
                          _selectedDay = selected;
                          _focusedDay = focused;
                        });
                        provider.toggleBlockedDate(selected);
                      },
                      calendarBuilders: CalendarBuilders(
                        defaultBuilder: (context, day, focusedDay) {
                          final blocked = availability.blockedDates.any(
                            (d) => isSameDay(d, day),
                          );
                          if (!blocked) return null;
                          return Container(
                            margin: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: Theme.of(
                                context,
                              ).colorScheme.error.withValues(alpha: 0.2),
                              shape: BoxShape.circle,
                            ),
                            alignment: Alignment.center,
                            child: Text('${day.day}'),
                          );
                        },
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Tap a date to block/unblock it.',
                      style: Theme.of(context).textTheme.bodySmall,
                    ),
                    const SizedBox(height: 24),
                    CustomButton(
                      label: 'Save Schedule',
                      isLoading: provider.isLoading,
                      onPressed: _save,
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}

extension on String {
  String get capitalize =>
      isEmpty ? this : '${this[0].toUpperCase()}${substring(1)}';
}
