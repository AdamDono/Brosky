import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class DailyCheckinService {
  final SupabaseClient _client = Supabase.instance.client;

  String get _todayDateString {
    final now = DateTime.now();
    return "${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}";
  }

  /// Get today's checkin for the currently logged in user
  Future<Map<String, dynamic>?> getTodayCheckin() async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    try {
      final res = await _client
          .from('daily_checkins')
          .select()
          .eq('user_id', user.id)
          .eq('checkin_date', _todayDateString)
          .maybeSingle();
      return res;
    } catch (e) {
      debugPrint('Error getting today checkin: $e');
      return null;
    }
  }

  /// Submit today's checkin
  Future<Map<String, dynamic>?> submitCheckin({
    required String category,
    String? note,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    try {
      final res = await _client.from('daily_checkins').upsert({
        'user_id': user.id,
        'category': category.toLowerCase(),
        'note': note,
        'checkin_date': _todayDateString,
      }, onConflict: 'user_id,checkin_date').select().single();

      return res;
    } catch (e) {
      debugPrint('Error submitting checkin: $e');
      return null;
    }
  }

  /// Get streak count for a user
  Future<int> getUserStreak([String? userId]) async {
    final uid = userId ?? _client.auth.currentUser?.id;
    if (uid == null) return 0;

    try {
      final res = await _client
          .from('profiles')
          .select('streak_count, last_checkin_date')
          .eq('id', uid)
          .maybeSingle();

      if (res == null) return 0;
      final streak = (res['streak_count'] as int?) ?? 0;
      final lastDateStr = res['last_checkin_date'] as String?;

      if (lastDateStr == null) return 0;

      // Verify streak is not broken (last checkin was today or yesterday)
      final lastDate = DateTime.tryParse(lastDateStr);
      if (lastDate != null) {
        final now = DateTime.now();
        final today = DateTime(now.year, now.month, now.day);
        final checkinDay = DateTime(lastDate.year, lastDate.month, lastDate.day);
        final diff = today.difference(checkinDay).inDays;
        if (diff > 1) {
          // Streak expired
          return 0;
        }
      }

      return streak;
    } catch (e) {
      debugPrint('Error getting user streak: $e');
      return 0;
    }
  }

  /// Get past 7 days checkin history for progress dots
  Future<List<Map<String, dynamic>>> getRecentCheckins([String? userId]) async {
    final uid = userId ?? _client.auth.currentUser?.id;
    if (uid == null) return [];

    try {
      final res = await _client
          .from('daily_checkins')
          .select('category, checkin_date')
          .eq('user_id', uid)
          .order('checkin_date', ascending: false)
          .limit(7);

      return List<Map<String, dynamic>>.from(res);
    } catch (e) {
      debugPrint('Error fetching recent checkins: $e');
      return [];
    }
  }
}
