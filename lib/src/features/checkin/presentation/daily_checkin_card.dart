import 'package:flutter/material.dart';
import 'package:bro_app/src/features/checkin/data/checkin_service.dart';

class DailyCheckinCard extends StatefulWidget {
  final VoidCallback? onCheckinUpdated;

  const DailyCheckinCard({super.key, this.onCheckinUpdated});

  @override
  State<DailyCheckinCard> createState() => _DailyCheckinCardState();
}

class _DailyCheckinCardState extends State<DailyCheckinCard> {
  final DailyCheckinService _service = DailyCheckinService();
  bool _isLoading = true;
  bool _isSubmitting = false;
  Map<String, dynamic>? _todayCheckin;
  int _streakCount = 0;
  List<Map<String, dynamic>> _recentCheckins = [];

  final List<Map<String, dynamic>> _categories = [
    {'key': 'gym', 'label': 'GYM', 'emoji': '🏋️‍♂️', 'color': Color(0xFF14B8A6)},
    {'key': 'work', 'label': 'WORK', 'emoji': '💼', 'color': Color(0xFF3B82F6)},
    {'key': 'focus', 'label': 'FOCUS', 'emoji': '🎯', 'color': Color(0xFFF59E0B)},
    {'key': 'rest', 'label': 'REST', 'emoji': '🧘', 'color': Color(0xFF8B5CF6)},
  ];

  @override
  void initState() {
    super.initState();
    _loadCheckinData();
  }

  Future<void> _loadCheckinData() async {
    final today = await _service.getTodayCheckin();
    final streak = await _service.getUserStreak();
    final recent = await _service.getRecentCheckins();

    if (mounted) {
      setState(() {
        _todayCheckin = today;
        _streakCount = streak;
        _recentCheckins = recent;
        _isLoading = false;
      });
    }
  }

  Future<void> _handleCheckin(String category) async {
    setState(() => _isSubmitting = true);
    final res = await _service.submitCheckin(category: category);
    if (res != null) {
      final updatedStreak = await _service.getUserStreak();
      final updatedRecent = await _service.getRecentCheckins();
      if (mounted) {
        setState(() {
          _todayCheckin = res;
          _streakCount = updatedStreak;
          _recentCheckins = updatedRecent;
          _isSubmitting = false;
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF0F172A),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            content: Row(
              children: [
                const Text('🔥', style: TextStyle(fontSize: 20)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Checked in: ${category.toUpperCase()}! $_streakCount Day Streak locked in, Bro.',
                    style: const TextStyle(fontFamily: '.SF Pro Display', fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        );
        widget.onCheckinUpdated?.call();
      }
    } else {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const SizedBox.shrink();
    }

    final hasCheckedIn = _todayCheckin != null;

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFF0F172A), // Premium obsidian dark slate
        borderRadius: BorderRadius.circular(22),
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
          // Header Row
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                    decoration: BoxDecoration(
                      color: const Color(0xFF14B8A6).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Row(
                      children: [
                        const Text('🔥', style: TextStyle(fontSize: 14)),
                        const SizedBox(width: 4),
                        Text(
                          '$_streakCount DAY STREAK',
                          style: const TextStyle(
                            fontFamily: '.SF Pro Display',
                            color: Color(0xFF14B8A6),
                            fontSize: 11,
                            fontWeight: FontWeight.w900,
                            letterSpacing: 0.8,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              if (hasCheckedIn)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.check_circle, color: Color(0xFF14B8A6), size: 14),
                      SizedBox(width: 4),
                      Text(
                        'LOCKED IN',
                        style: TextStyle(
                          fontFamily: '.SF Pro Display',
                          color: Colors.white,
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          letterSpacing: 0.5,
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),

          // Main Title
          Text(
            hasCheckedIn ? 'BROTHERHOOD STREAK ACTIVE' : 'DID YOU GRIND TODAY, BRO?',
            style: const TextStyle(
              fontFamily: '.SF Pro Display',
              color: Colors.white,
              fontSize: 17,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            hasCheckedIn
                ? 'Today\'s focus: ${_todayCheckin!['category'].toString().toUpperCase()}. Rest and conquer tomorrow.'
                : '1-tap check-in to keep your discipline and brotherhood streak alive.',
            style: TextStyle(
              fontFamily: '.SF Pro Display',
              color: Colors.white.withOpacity(0.6),
              fontSize: 13,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 16),

          // 1-Tap Category Grid
          if (_isSubmitting)
            const Center(
              child: Padding(
                padding: EdgeInsets.symmetric(vertical: 8.0),
                child: CircularProgressIndicator(color: Color(0xFF14B8A6), strokeWidth: 2),
              ),
            )
          else
            Row(
              children: _categories.map((cat) {
                final isSelected = hasCheckedIn && _todayCheckin!['category'] == cat['key'];
                return Expanded(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 4.0),
                    child: InkWell(
                      onTap: () => _handleCheckin(cat['key'] as String),
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.symmetric(vertical: 10),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? (cat['color'] as Color).withOpacity(0.25)
                              : Colors.white.withOpacity(0.06),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: isSelected
                                ? (cat['color'] as Color)
                                : Colors.white.withOpacity(0.1),
                            width: isSelected ? 1.5 : 1,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(cat['emoji'] as String, style: const TextStyle(fontSize: 20)),
                            const SizedBox(height: 4),
                            Text(
                              cat['label'] as String,
                              style: TextStyle(
                                fontFamily: '.SF Pro Display',
                                color: isSelected ? Colors.white : Colors.white.withOpacity(0.8),
                                fontSize: 10,
                                fontWeight: isSelected ? FontWeight.w900 : FontWeight.w700,
                                letterSpacing: 0.5,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }).toList(),
            ),

          // 7-Day Dots Indicator
          const SizedBox(height: 14),
          _buildSevenDayDots(),
        ],
      ),
    );
  }

  Widget _buildSevenDayDots() {
    final now = DateTime.now();
    // 7 past days from 6 days ago up to today
    final days = List.generate(7, (i) {
      final date = now.subtract(Duration(days: 6 - i));
      final dateStr = "${date.year.toString().padLeft(4, '0')}-${date.month.toString().padLeft(2, '0')}-${date.day.toString().padLeft(2, '0')}";
      final isCompleted = _recentCheckins.any((c) => c['checkin_date'] == dateStr) ||
          (_todayCheckin != null && _todayCheckin!['checkin_date'] == dateStr);
      final isToday = i == 6;

      const dayNames = ['M', 'T', 'W', 'T', 'F', 'S', 'S'];
      final dayName = dayNames[date.weekday - 1];

      return Expanded(
        child: Column(
          children: [
            Text(
              dayName,
              style: TextStyle(
                fontFamily: '.SF Pro Display',
                fontSize: 9,
                fontWeight: FontWeight.bold,
                color: isToday ? const Color(0xFF14B8A6) : Colors.white.withOpacity(0.4),
              ),
            ),
            const SizedBox(height: 5),
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isCompleted
                    ? const Color(0xFF14B8A6)
                    : Colors.white.withOpacity(0.12),
                border: isToday
                    ? Border.all(color: Colors.white, width: 1.5)
                    : null,
              ),
              child: isCompleted
                  ? const Icon(Icons.check, size: 9, color: Colors.black)
                  : null,
            ),
          ],
        ),
      );
    });

    return Container(
      padding: const EdgeInsets.only(top: 8),
      decoration: BoxDecoration(
        border: Border(top: BorderSide(color: Colors.white.withOpacity(0.08))),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: days,
      ),
    );
  }
}
