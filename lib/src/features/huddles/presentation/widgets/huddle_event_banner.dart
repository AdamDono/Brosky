import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:bro_app/src/features/huddles/data/huddle_event_service.dart';

class HuddleEventBanner extends StatefulWidget {
  final String huddleId;
  final VoidCallback? onDropEventRequested;

  const HuddleEventBanner({
    super.key,
    required this.huddleId,
    this.onDropEventRequested,
  });

  @override
  State<HuddleEventBanner> createState() => HuddleEventBannerState();
}

class HuddleEventBannerState extends State<HuddleEventBanner> {
  final HuddleEventService _service = HuddleEventService();
  Map<String, dynamic>? _event;
  bool _isLoading = true;
  bool _isToggling = false;

  @override
  void initState() {
    super.initState();
    refreshEvent();
  }

  Future<void> refreshEvent() async {
    final event = await _service.getPinnedEvent(widget.huddleId);
    if (mounted) {
      setState(() {
        _event = event;
        _isLoading = false;
      });
    }
  }

  Future<void> _handleRsvpToggle() async {
    if (_event == null || _isToggling) return;

    setState(() => _isToggling = true);
    final eventId = _event!['id'] as String;
    await _service.toggleRsvp(eventId: eventId);
    await refreshEvent();
    if (mounted) {
      setState(() => _isToggling = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox.shrink();
    }

    if (_event == null) {
      // No active pinned event: show subtle schedule trigger bar
      return Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFF1F5F9)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Row(
              children: [
                Text('📅', style: TextStyle(fontSize: 14)),
                SizedBox(width: 8),
                Text(
                  'No active squad event',
                  style: TextStyle(
                    fontFamily: '.SF Pro Display',
                    fontSize: 12,
                    color: Color(0xFF64748B),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            InkWell(
              onTap: widget.onDropEventRequested,
              child: const Text(
                '+ DROP EVENT',
                style: TextStyle(
                  fontFamily: '.SF Pro Display',
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                  color: Color(0xFF14B8A6),
                  letterSpacing: 0.5,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final currentUserId = Supabase.instance.client.auth.currentUser?.id;
    final isRsvpd = _service.isUserRsvpd(_event!, currentUserId);
    final rsvps = (_event!['huddle_event_rsvps'] as List?) ?? [];
    final rsvpCount = rsvps.length;

    DateTime? eventTime;
    try {
      eventTime = DateTime.parse(_event!['event_time'] as String).toLocal();
    } catch (_) {}

    const weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    const months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final hour = eventTime != null ? (eventTime.hour % 12 == 0 ? 12 : eventTime.hour % 12) : 0;
    final ampm = eventTime != null ? (eventTime.hour >= 12 ? 'PM' : 'AM') : '';
    final minute = eventTime != null ? eventTime.minute.toString().padLeft(2, '0') : '00';
    final formattedDate = eventTime != null
        ? '${weekdays[eventTime.weekday - 1]}, ${months[eventTime.month - 1]} ${eventTime.day} • $hour:$minute $ampm'
        : 'Upcoming';

    final location = _event!['location'] as String?;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A), // Premium dark obsidian
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tag & Time Header
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFF14B8A6).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Text('🛰️', style: TextStyle(fontSize: 12)),
                    SizedBox(width: 4),
                    Text(
                      'PINNED EVENT',
                      style: TextStyle(
                        fontFamily: '.SF Pro Display',
                        fontSize: 10,
                        fontWeight: FontWeight.w900,
                        color: Color(0xFF14B8A6),
                        letterSpacing: 0.6,
                      ),
                    ),
                  ],
                ),
              ),
              Row(
                children: [
                  const Icon(Icons.access_time_rounded, size: 13, color: Colors.white70),
                  const SizedBox(width: 4),
                  Text(
                    formattedDate,
                    style: const TextStyle(
                      fontFamily: '.SF Pro Display',
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ],
          ),
          const SizedBox(height: 10),

          // Event Title
          Text(
            _event!['title'] as String,
            style: const TextStyle(
              fontFamily: '.SF Pro Display',
              fontSize: 16,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: -0.3,
            ),
          ),

          if (location != null && location.isNotEmpty) ...[
            const SizedBox(height: 4),
            Row(
              children: [
                const Icon(Icons.location_on_outlined, size: 14, color: Color(0xFF14B8A6)),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    location,
                    style: TextStyle(
                      fontFamily: '.SF Pro Display',
                      fontSize: 12,
                      color: Colors.white.withOpacity(0.7),
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ],
          const SizedBox(height: 12),

          // Bottom Bar: Attendees + "I'm In" Button
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              // RSVP Avatars & Count
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.08),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text(
                      '$rsvpCount Bros Enlisted 👊',
                      style: const TextStyle(
                        fontFamily: '.SF Pro Display',
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),

              // "I'm In" RSVP Action Button
              InkWell(
                onTap: _isToggling ? null : _handleRsvpToggle,
                borderRadius: BorderRadius.circular(12),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
                  decoration: BoxDecoration(
                    color: isRsvpd ? const Color(0xFF14B8A6) : Colors.white.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: isRsvpd ? const Color(0xFF14B8A6) : Colors.white.withOpacity(0.2),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      if (_isToggling)
                        const SizedBox(
                          width: 14,
                          height: 14,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      else ...[
                        Text(isRsvpd ? '✓' : '👊', style: const TextStyle(fontSize: 13, color: Colors.white)),
                        const SizedBox(width: 6),
                        Text(
                          isRsvpd ? "I'M IN" : "RSVP (I'M IN)",
                          style: const TextStyle(
                            fontFamily: '.SF Pro Display',
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.5,
                            color: Colors.white,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
