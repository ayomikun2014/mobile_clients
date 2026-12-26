import 'package:equatable/equatable.dart';

/// Weekly availability schedule for an artisan in the `availability` table.
class AvailabilityModel extends Equatable {
  final String id;
  final String artisanId;
  final Map<String, DaySchedule> weeklySchedule;
  final List<DateTime> blockedDates;
  final DateTime updatedAt;

  const AvailabilityModel({
    required this.id,
    required this.artisanId,
    required this.weeklySchedule,
    this.blockedDates = const [],
    required this.updatedAt,
  });

  factory AvailabilityModel.defaultSchedule(String artisanId) {
    final days = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
    ];
    final schedule = <String, DaySchedule>{
      for (final day in days)
        day: const DaySchedule(
          isAvailable: true,
          startTime: '08:00 AM',
          endTime: '06:00 PM',
        ),
      'sunday': const DaySchedule(
        isAvailable: false,
        startTime: '08:00 AM',
        endTime: '06:00 PM',
      ),
    };
    return AvailabilityModel(
      id: artisanId,
      artisanId: artisanId,
      weeklySchedule: schedule,
      updatedAt: DateTime.now(),
    );
  }

  factory AvailabilityModel.fromMap(Map<String, dynamic> map, [String? id]) {
    final docId = (id != null && id.isNotEmpty)
        ? id
        : (map['id'] ?? map['artisan_id'] ?? '').toString();

    final raw =
        (map['weekly_schedule'] ?? map['weeklySchedule'])
            as Map<String, dynamic>? ??
        {};
    final schedule = raw.map(
      (key, value) => MapEntry(
        key,
        DaySchedule.fromMap(Map<String, dynamic>.from(value as Map)),
      ),
    );

    final rawBlocked = map['custom_days_off'] ?? map['blockedDates'] ?? [];
    final blockedDates = (rawBlocked as List<dynamic>)
        .map((e) => DateTime.tryParse(e.toString()) ?? DateTime.now())
        .toList();

    return AvailabilityModel(
      id: docId,
      artisanId: (map['artisan_id'] ?? map['artisanId'] as String?) ?? docId,
      weeklySchedule: schedule,
      blockedDates: blockedDates,
      updatedAt: _parseDate(map['updated_at'] ?? map['updatedAt']),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'weekly_schedule': weeklySchedule.map((k, v) => MapEntry(k, v.toMap())),
      'custom_days_off': blockedDates.map((d) => d.toIso8601String()).toList(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  bool isAvailableOn(DateTime date) {
    final weekday = _weekdayName(date.weekday);
    final day = weeklySchedule[weekday];
    if (day == null || !day.isAvailable) return false;
    final blocked = blockedDates.any(
      (d) => d.year == date.year && d.month == date.month && d.day == date.day,
    );
    return !blocked;
  }

  static String _weekdayName(int weekday) {
    const names = [
      'monday',
      'tuesday',
      'wednesday',
      'thursday',
      'friday',
      'saturday',
      'sunday',
    ];
    return names[weekday - 1];
  }

  static DateTime _parseDate(dynamic value) {
    if (value == null) return DateTime.now();
    if (value is DateTime) return value;
    if (value is String) return DateTime.tryParse(value) ?? DateTime.now();
    return DateTime.now();
  }

  @override
  List<Object?> get props => [id, artisanId, weeklySchedule];
}

class DaySchedule extends Equatable {
  final bool isAvailable;
  final String startTime;
  final String endTime;

  const DaySchedule({
    required this.isAvailable,
    required this.startTime,
    required this.endTime,
  });

  factory DaySchedule.fromMap(Map<String, dynamic> map) {
    return DaySchedule(
      isAvailable:
          (map['is_available'] ?? map['isAvailable']) as bool? ?? false,
      startTime:
          (map['start_time'] ?? map['startTime']) as String? ?? '08:00 AM',
      endTime: (map['end_time'] ?? map['endTime']) as String? ?? '06:00 PM',
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'is_available': isAvailable,
      'start_time': startTime,
      'end_time': endTime,
    };
  }

  DaySchedule copyWith({
    bool? isAvailable,
    String? startTime,
    String? endTime,
  }) {
    return DaySchedule(
      isAvailable: isAvailable ?? this.isAvailable,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
    );
  }

  @override
  List<Object?> get props => [isAvailable, startTime, endTime];
}
