import '../config/app_config.dart';
import '../models/availability_model.dart';
import '../services/supabase_service.dart';
import '../utils/extensions.dart';

/// Artisan weekly availability schedule management using Supabase.
class AvailabilityRepository {
  AvailabilityRepository({SupabaseService? supabase})
    : _supabase = supabase ?? SupabaseService();

  final SupabaseService _supabase;

  Future<AvailabilityModel> getOrCreate(String artisanId) async {
    final doc = await _supabase.getDoc(
      AppConfig.availabilityCollection,
      artisanId,
    );
    if (doc != null) {
      return AvailabilityModel.fromMap(doc, artisanId);
    }

    final defaultSchedule = AvailabilityModel.defaultSchedule(artisanId);
    await _supabase.setDoc(
      AppConfig.availabilityCollection,
      artisanId,
      defaultSchedule.toMap(),
    );
    return defaultSchedule;
  }

  Stream<AvailabilityModel?> streamByArtisan(String artisanId) {
    return _supabase.docStream(AppConfig.availabilityCollection, artisanId).map(
      (doc) {
        if (doc == null) return null;
        return AvailabilityModel.fromMap(doc, artisanId);
      },
    );
  }

  Future<void> update(AvailabilityModel availability) async {
    final updated = AvailabilityModel(
      id: availability.id,
      artisanId: availability.artisanId,
      weeklySchedule: availability.weeklySchedule,
      blockedDates: availability.blockedDates,
      updatedAt: DateTime.now(),
    );
    await _supabase.setDoc(
      AppConfig.availabilityCollection,
      availability.artisanId,
      updated.toMap(),
    );
  }

  Future<void> blockDate(String artisanId, DateTime date) async {
    final current = await getOrCreate(artisanId);
    final blocked = List<DateTime>.from(current.blockedDates);
    if (!blocked.any((d) => d.isSameDay(date))) {
      blocked.add(date.dateOnly);
    }
    await update(current.copyWithBlockedDates(blocked));
  }

  Future<void> unblockDate(String artisanId, DateTime date) async {
    final current = await getOrCreate(artisanId);
    final blocked = current.blockedDates
        .where((d) => !d.isSameDay(date))
        .toList();
    await update(current.copyWithBlockedDates(blocked));
  }

  Future<bool> isDateAvailable(String artisanId, DateTime date) async {
    final availability = await getOrCreate(artisanId);
    return availability.isAvailableOn(date);
  }
}

extension on AvailabilityModel {
  AvailabilityModel copyWithBlockedDates(List<DateTime> blockedDates) {
    return AvailabilityModel(
      id: id,
      artisanId: artisanId,
      weeklySchedule: weeklySchedule,
      blockedDates: blockedDates,
      updatedAt: DateTime.now(),
    );
  }
}
