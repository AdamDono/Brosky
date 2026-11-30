import 'package:flutter/foundation.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HuddleEventService {
  final SupabaseClient _client = Supabase.instance.client;

  /// Get the latest pinned upcoming event for a huddle
  Future<Map<String, dynamic>?> getPinnedEvent(String huddleId) async {
    try {
      final res = await _client
          .from('huddle_events')
          .select('*, profiles:creator_id(username, avatar_url), huddle_event_rsvps(id, user_id, profiles(username, avatar_url))')
          .eq('huddle_id', huddleId)
          .eq('is_pinned', true)
          .gte('event_time', DateTime.now().subtract(const Duration(hours: 4)).toIso8601String())
          .order('event_time', ascending: true)
          .limit(1)
          .maybeSingle();

      return res;
    } catch (e) {
      debugPrint('Error getting pinned event: $e');
      return null;
    }
  }

  /// Get all upcoming events for a huddle
  Future<List<Map<String, dynamic>>> getHuddleEvents(String huddleId) async {
    try {
      final res = await _client
          .from('huddle_events')
          .select('*, profiles:creator_id(username, avatar_url), huddle_event_rsvps(id, user_id, profiles(username, avatar_url))')
          .eq('huddle_id', huddleId)
          .gte('event_time', DateTime.now().subtract(const Duration(hours: 4)).toIso8601String())
          .order('event_time', ascending: true);

      return List<Map<String, dynamic>>.from(res);
    } catch (e) {
      debugPrint('Error fetching huddle events: $e');
      return [];
    }
  }

  /// Create a new event for a squad
  Future<Map<String, dynamic>?> createEvent({
    required String huddleId,
    required String title,
    String? description,
    String? location,
    required DateTime eventTime,
    bool isPinned = true,
  }) async {
    final user = _client.auth.currentUser;
    if (user == null) return null;

    try {
      final res = await _client.from('huddle_events').insert({
        'huddle_id': huddleId,
        'creator_id': user.id,
        'title': title,
        'description': description,
        'location': location,
        'event_time': eventTime.toIso8601String(),
        'is_pinned': isPinned,
      }).select().single();

      // Automatically RSVP the creator
      await toggleRsvp(eventId: res['id'] as String);

      return res;
    } catch (e) {
      debugPrint('Error creating event: $e');
      return null;
    }
  }

  /// Toggle RSVP: If in, remove; if not in, add
  Future<bool> toggleRsvp({required String eventId}) async {
    final user = _client.auth.currentUser;
    if (user == null) return false;

    try {
      final existing = await _client
          .from('huddle_event_rsvps')
          .select('id')
          .eq('event_id', eventId)
          .eq('user_id', user.id)
          .maybeSingle();

      if (existing != null) {
        // Remove RSVP
        await _client
            .from('huddle_event_rsvps')
            .delete()
            .eq('event_id', eventId)
            .eq('user_id', user.id);
        return false;
      } else {
        // Add RSVP
        await _client.from('huddle_event_rsvps').insert({
          'event_id': eventId,
          'user_id': user.id,
        });
        return true;
      }
    } catch (e) {
      debugPrint('Error toggling RSVP: $e');
      return false;
    }
  }

  /// Check if the user is RSVP'd
  bool isUserRsvpd(Map<String, dynamic> event, String? userId) {
    if (userId == null) return false;
    final rsvps = event['huddle_event_rsvps'] as List?;
    if (rsvps == null) return false;
    return rsvps.any((r) => r['user_id'] == userId);
  }
}
