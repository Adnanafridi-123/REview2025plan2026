import 'dart:async';
import 'package:flutter/material.dart';
import '../../services/smart_alarm_service.dart';
import '../../widgets/beautiful_back_button.dart';

/// ═══════════════════════════════════════════════════════════════════════════════
/// 🚀 SMART REMINDER SCREEN - WOW STANDARD UI
/// ═══════════════════════════════════════════════════════════════════════════════
/// 
/// Features:
/// ✅ Beautiful gradient UI
/// ✅ Toggle switches for all reminder types
/// ✅ Time pickers with AM/PM
/// ✅ Real-time countdown display
/// ✅ Test notification buttons
/// ✅ Quick presets (Morning Person, Night Owl, etc.)
/// ═══════════════════════════════════════════════════════════════════════════════

class SmartReminderScreen extends StatefulWidget {
  const SmartReminderScreen({super.key});

  @override
  State<SmartReminderScreen> createState() => _SmartReminderScreenState();
}

class _SmartReminderScreenState extends State<SmartReminderScreen> with TickerProviderStateMixin {
  final SmartAlarmService _alarmService = SmartAlarmService();
  Timer? _refreshTimer;
  int _pendingCount = 0;

  // Toggle States
  bool _waterReminders = false;
  bool _exerciseReminder = false;
  bool _sleepReminder = false;
  bool _weeklyBudget = false;
  bool _monthlySavings = false;
  bool _dailyMotivation = false;

  // Time Settings
  TimeOfDay _exerciseTime = const TimeOfDay(hour: 7, minute: 0);
  TimeOfDay _bedtime = const TimeOfDay(hour: 22, minute: 30);
  TimeOfDay _motivationTime = const TimeOfDay(hour: 8, minute: 0);
  TimeOfDay _budgetTime = const TimeOfDay(hour: 10, minute: 0);
  int _budgetDay = DateTime.sunday;

  // Animation
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _loadPendingCount();
    
    // Refresh every second for countdown
    _refreshTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });

    // Pulse animation for active reminders
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    
    _pulseAnimation = Tween<double>(begin: 1.0, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _refreshTimer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  Future<void> _loadPendingCount() async {
    final count = await _alarmService.getPendingCount();
    if (mounted) setState(() => _pendingCount = count);
  }

  String _formatTime(TimeOfDay time) {
    final hour = time.hourOfPeriod == 0 ? 12 : time.hourOfPeriod;
    final minute = time.minute.toString().padLeft(2, '0');
    final period = time.period == DayPeriod.am ? 'AM' : 'PM';
    return '$hour:$minute $period';
  }

  String _getDayName(int day) {
    const days = ['', 'Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return days[day];
  }

  Future<void> _pickTime(TimeOfDay initial, Function(TimeOfDay) onPicked) async {
    final time = await showTimePicker(
      context: context,
      initialTime: initial,
      builder: (context, child) => Theme(
        data: ThemeData.dark().copyWith(
          colorScheme: const ColorScheme.dark(
            primary: Color(0xFF8B5CF6),
            surface: Color(0xFF1a1a2e),
          ),
        ),
        child: MediaQuery(
          data: MediaQuery.of(context).copyWith(alwaysUse24HourFormat: false),
          child: child!,
        ),
      ),
    );
    if (time != null) {
      onPicked(time);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1a1a2e), Color(0xFF16213e), Color(0xFF0f3460)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      _buildQuickActions(),
                      const SizedBox(height: 24),
                      _buildHealthSection(),
                      const SizedBox(height: 24),
                      _buildFinanceSection(),
                      const SizedBox(height: 24),
                      _buildMotivationSection(),
                      const SizedBox(height: 24),
                      _buildPresetsSection(),
                      const SizedBox(height: 100),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const BeautifulBackButton(),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  '🚀 Smart Reminders',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'WOW Standard • Background Alarms',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ),
          _buildPendingBadge(),
        ],
      ),
    );
  }

  Widget _buildPendingBadge() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF8B5CF6).withOpacity(0.3),
            const Color(0xFF6366F1).withOpacity(0.3),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF8B5CF6).withOpacity(0.5)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Icon(Icons.alarm, color: Color(0xFF8B5CF6), size: 16),
          const SizedBox(width: 6),
          Text(
            '$_pendingCount active',
            style: const TextStyle(
              color: Color(0xFF8B5CF6),
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickActions() {
    return Row(
      children: [
        Expanded(
          child: _buildQuickButton(
            icon: Icons.notifications_active,
            label: 'Test Now',
            color: const Color(0xFF10B981),
            onTap: () async {
              await _alarmService.testNotification();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('✅ Test notification sent!'),
                    backgroundColor: Color(0xFF10B981),
                  ),
                );
              }
            },
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _buildQuickButton(
            icon: Icons.cancel_outlined,
            label: 'Cancel All',
            color: const Color(0xFFEF4444),
            onTap: () async {
              final confirm = await showDialog<bool>(
                context: context,
                builder: (ctx) => AlertDialog(
                  backgroundColor: const Color(0xFF1a1a2e),
                  title: const Text('Cancel All Alarms?', style: TextStyle(color: Colors.white)),
                  content: const Text(
                    'This will cancel ALL scheduled reminders.',
                    style: TextStyle(color: Colors.white70),
                  ),
                  actions: [
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, false),
                      child: const Text('No', style: TextStyle(color: Colors.white70)),
                    ),
                    TextButton(
                      onPressed: () => Navigator.pop(ctx, true),
                      child: const Text('Yes, Cancel All', style: TextStyle(color: Color(0xFFEF4444))),
                    ),
                  ],
                ),
              );
              
              if (confirm == true) {
                await _alarmService.cancelAllAlarms();
                setState(() {
                  _waterReminders = false;
                  _exerciseReminder = false;
                  _sleepReminder = false;
                  _weeklyBudget = false;
                  _monthlySavings = false;
                  _dailyMotivation = false;
                });
                await _loadPendingCount();
                if (mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text('❌ All alarms cancelled'),
                      backgroundColor: Color(0xFFEF4444),
                    ),
                  );
                }
              }
            },
          ),
        ),
      ],
    );
  }

  Widget _buildQuickButton({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 16),
          decoration: BoxDecoration(
            color: color.withOpacity(0.15),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: color.withOpacity(0.3)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.bold,
                  fontSize: 14,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHealthSection() {
    return _buildSection(
      title: '💪 Health Reminders',
      subtitle: 'Water, Exercise & Sleep tracking',
      color: const Color(0xFF14B8A6),
      children: [
        _buildToggleCard(
          icon: '💧',
          title: 'Water Reminders',
          subtitle: 'Every 2 hours (8 AM - 10 PM)',
          isActive: _waterReminders,
          color: const Color(0xFF06B6D4),
          onChanged: (value) async {
            setState(() => _waterReminders = value);
            if (value) {
              await _alarmService.scheduleHealthReminders(water: true);
              _showSuccess('💧 Water reminders activated!');
            } else {
              await _alarmService.cancelHealthReminders();
            }
            await _loadPendingCount();
          },
        ),
        const SizedBox(height: 12),
        _buildToggleCard(
          icon: '🏃',
          title: 'Exercise Reminder',
          subtitle: 'Daily at ${_formatTime(_exerciseTime)}',
          isActive: _exerciseReminder,
          color: const Color(0xFF10B981),
          trailing: _buildTimeButton(_exerciseTime, (t) {
            setState(() => _exerciseTime = t);
            if (_exerciseReminder) {
              _alarmService.scheduleHealthReminders(
                water: false,
                exercise: true,
                exerciseTime: _exerciseTime,
              );
            }
          }),
          onChanged: (value) async {
            setState(() => _exerciseReminder = value);
            if (value) {
              await _alarmService.scheduleHealthReminders(
                water: false,
                exercise: true,
                exerciseTime: _exerciseTime,
              );
              _showSuccess('🏃 Exercise reminder activated!');
            }
            await _loadPendingCount();
          },
        ),
        const SizedBox(height: 12),
        _buildToggleCard(
          icon: '😴',
          title: 'Sleep Reminder',
          subtitle: '30 min before ${_formatTime(_bedtime)}',
          isActive: _sleepReminder,
          color: const Color(0xFF8B5CF6),
          trailing: _buildTimeButton(_bedtime, (t) {
            setState(() => _bedtime = t);
            if (_sleepReminder) {
              _alarmService.scheduleHealthReminders(
                water: false,
                sleep: true,
                bedtime: _bedtime,
              );
            }
          }),
          onChanged: (value) async {
            setState(() => _sleepReminder = value);
            if (value) {
              await _alarmService.scheduleHealthReminders(
                water: false,
                sleep: true,
                bedtime: _bedtime,
              );
              _showSuccess('😴 Sleep reminder activated!');
            }
            await _loadPendingCount();
          },
        ),
      ],
    );
  }

  Widget _buildFinanceSection() {
    return _buildSection(
      title: '💰 Finance Reminders',
      subtitle: 'Budget & Savings tracking',
      color: const Color(0xFFF59E0B),
      children: [
        _buildToggleCard(
          icon: '📊',
          title: 'Weekly Budget Review',
          subtitle: 'Every ${_getDayName(_budgetDay)} at ${_formatTime(_budgetTime)}',
          isActive: _weeklyBudget,
          color: const Color(0xFFF59E0B),
          trailing: _buildDayButton(),
          onChanged: (value) async {
            setState(() => _weeklyBudget = value);
            if (value) {
              await _alarmService.scheduleFinanceReminders(
                weeklyBudget: true,
                budgetDay: _budgetDay,
                budgetTime: _budgetTime,
                monthlySavings: false,
              );
              _showSuccess('📊 Weekly budget reminder activated!');
            } else {
              await _alarmService.cancelFinanceReminders();
            }
            await _loadPendingCount();
          },
        ),
        const SizedBox(height: 12),
        _buildToggleCard(
          icon: '🏦',
          title: 'Monthly Savings Check',
          subtitle: '1st of every month at 9:00 AM',
          isActive: _monthlySavings,
          color: const Color(0xFF84CC16),
          onChanged: (value) async {
            setState(() => _monthlySavings = value);
            if (value) {
              await _alarmService.scheduleFinanceReminders(
                weeklyBudget: false,
                monthlySavings: true,
              );
              _showSuccess('🏦 Monthly savings reminder activated!');
            }
            await _loadPendingCount();
          },
        ),
      ],
    );
  }

  Widget _buildMotivationSection() {
    return _buildSection(
      title: '⭐ Daily Motivation',
      subtitle: 'Start your day with inspiration',
      color: const Color(0xFFFFD700),
      children: [
        _buildToggleCard(
          icon: '💪',
          title: 'Daily Motivation Quote',
          subtitle: 'Every day at ${_formatTime(_motivationTime)}',
          isActive: _dailyMotivation,
          color: const Color(0xFFFFD700),
          trailing: _buildTimeButton(_motivationTime, (t) {
            setState(() => _motivationTime = t);
            if (_dailyMotivation) {
              _alarmService.scheduleDailyMotivation(time: _motivationTime);
            }
          }),
          onChanged: (value) async {
            setState(() => _dailyMotivation = value);
            if (value) {
              await _alarmService.scheduleDailyMotivation(time: _motivationTime);
              _showSuccess('⭐ Daily motivation activated!');
            } else {
              await _alarmService.cancelDailyMotivation();
            }
            await _loadPendingCount();
          },
        ),
      ],
    );
  }

  Widget _buildPresetsSection() {
    return _buildSection(
      title: '⚡ Quick Presets',
      subtitle: 'One-tap setup for common schedules',
      color: const Color(0xFF6366F1),
      children: [
        Row(
          children: [
            Expanded(child: _buildPresetCard(
              emoji: '🌅',
              title: 'Morning Person',
              description: 'Exercise 6AM\nMotivation 7AM',
              onTap: () => _applyPreset('morning'),
            )),
            const SizedBox(width: 12),
            Expanded(child: _buildPresetCard(
              emoji: '🌙',
              title: 'Night Owl',
              description: 'Exercise 8PM\nMotivation 10AM',
              onTap: () => _applyPreset('night'),
            )),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(child: _buildPresetCard(
              emoji: '💼',
              title: 'Workaholic',
              description: 'Budget every Sun\nSavings on 1st',
              onTap: () => _applyPreset('work'),
            )),
            const SizedBox(width: 12),
            Expanded(child: _buildPresetCard(
              emoji: '🏋️',
              title: 'Fitness First',
              description: 'Water + Exercise\n+ Sleep tracking',
              onTap: () => _applyPreset('fitness'),
            )),
          ],
        ),
      ],
    );
  }

  Widget _buildSection({
    required String title,
    required String subtitle,
    required Color color,
    required List<Widget> children,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Container(
              width: 4,
              height: 40,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: 12),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.5),
                    fontSize: 12,
                  ),
                ),
              ],
            ),
          ],
        ),
        const SizedBox(height: 16),
        ...children,
      ],
    );
  }

  Widget _buildToggleCard({
    required String icon,
    required String title,
    required String subtitle,
    required bool isActive,
    required Color color,
    required ValueChanged<bool> onChanged,
    Widget? trailing,
  }) {
    return AnimatedBuilder(
      animation: _pulseAnimation,
      builder: (context, child) {
        return Transform.scale(
          scale: isActive ? _pulseAnimation.value : 1.0,
          child: Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: isActive
                    ? [color.withOpacity(0.2), color.withOpacity(0.1)]
                    : [Colors.white.withOpacity(0.05), Colors.white.withOpacity(0.02)],
              ),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isActive ? color.withOpacity(0.5) : Colors.white.withOpacity(0.1),
                width: isActive ? 2 : 1,
              ),
              boxShadow: isActive
                  ? [BoxShadow(color: color.withOpacity(0.2), blurRadius: 12, spreadRadius: 2)]
                  : null,
            ),
            child: Row(
              children: [
                Container(
                  width: 48,
                  height: 48,
                  decoration: BoxDecoration(
                    color: isActive ? color.withOpacity(0.2) : Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Center(
                    child: Text(icon, style: const TextStyle(fontSize: 24)),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: TextStyle(
                          color: isActive ? color : Colors.white,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.5),
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                if (trailing != null) ...[
                  trailing,
                  const SizedBox(width: 12),
                ],
                Switch.adaptive(
                  value: isActive,
                  onChanged: onChanged,
                  activeColor: color,
                  activeTrackColor: color.withOpacity(0.3),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildTimeButton(TimeOfDay time, Function(TimeOfDay) onChanged) {
    return GestureDetector(
      onTap: () => _pickTime(time, onChanged),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.access_time, color: Colors.white.withOpacity(0.7), size: 16),
            const SizedBox(width: 4),
            Text(
              _formatTime(time),
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDayButton() {
    return GestureDetector(
      onTap: () async {
        final days = [
          (DateTime.monday, 'Monday'),
          (DateTime.tuesday, 'Tuesday'),
          (DateTime.wednesday, 'Wednesday'),
          (DateTime.thursday, 'Thursday'),
          (DateTime.friday, 'Friday'),
          (DateTime.saturday, 'Saturday'),
          (DateTime.sunday, 'Sunday'),
        ];
        
        await showModalBottomSheet(
          context: context,
          backgroundColor: const Color(0xFF1a1a2e),
          shape: const RoundedRectangleBorder(
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          builder: (ctx) => Container(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'Select Day',
                  style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 16),
                ...days.map((d) => ListTile(
                  title: Text(d.$2, style: const TextStyle(color: Colors.white)),
                  trailing: _budgetDay == d.$1 
                      ? const Icon(Icons.check_circle, color: Color(0xFFF59E0B))
                      : null,
                  onTap: () {
                    setState(() => _budgetDay = d.$1);
                    Navigator.pop(ctx);
                  },
                )),
              ],
            ),
          ),
        );
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.1),
          borderRadius: BorderRadius.circular(8),
          border: Border.all(color: Colors.white.withOpacity(0.2)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.calendar_today, color: Colors.white.withOpacity(0.7), size: 16),
            const SizedBox(width: 4),
            Text(
              _getDayName(_budgetDay),
              style: TextStyle(
                color: Colors.white.withOpacity(0.7),
                fontSize: 12,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPresetCard({
    required String emoji,
    required String title,
    required String description,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                const Color(0xFF6366F1).withOpacity(0.15),
                const Color(0xFF8B5CF6).withOpacity(0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFF6366F1).withOpacity(0.3)),
          ),
          child: Column(
            children: [
              Text(emoji, style: const TextStyle(fontSize: 32)),
              const SizedBox(height: 8),
              Text(
                title,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                description,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.5),
                  fontSize: 11,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _applyPreset(String preset) async {
    switch (preset) {
      case 'morning':
        setState(() {
          _exerciseTime = const TimeOfDay(hour: 6, minute: 0);
          _motivationTime = const TimeOfDay(hour: 7, minute: 0);
          _exerciseReminder = true;
          _dailyMotivation = true;
        });
        await _alarmService.scheduleHealthReminders(exercise: true, exerciseTime: _exerciseTime);
        await _alarmService.scheduleDailyMotivation(time: _motivationTime);
        _showSuccess('🌅 Morning Person preset applied!');
        break;
        
      case 'night':
        setState(() {
          _exerciseTime = const TimeOfDay(hour: 20, minute: 0);
          _motivationTime = const TimeOfDay(hour: 10, minute: 0);
          _bedtime = const TimeOfDay(hour: 23, minute: 30);
          _exerciseReminder = true;
          _dailyMotivation = true;
          _sleepReminder = true;
        });
        await _alarmService.scheduleHealthReminders(
          exercise: true, exerciseTime: _exerciseTime,
          sleep: true, bedtime: _bedtime,
        );
        await _alarmService.scheduleDailyMotivation(time: _motivationTime);
        _showSuccess('🌙 Night Owl preset applied!');
        break;
        
      case 'work':
        setState(() {
          _weeklyBudget = true;
          _monthlySavings = true;
          _dailyMotivation = true;
        });
        await _alarmService.scheduleFinanceReminders(weeklyBudget: true, monthlySavings: true);
        await _alarmService.scheduleDailyMotivation(time: _motivationTime);
        _showSuccess('💼 Workaholic preset applied!');
        break;
        
      case 'fitness':
        setState(() {
          _waterReminders = true;
          _exerciseReminder = true;
          _sleepReminder = true;
        });
        await _alarmService.scheduleHealthReminders(
          water: true,
          exercise: true, exerciseTime: _exerciseTime,
          sleep: true, bedtime: _bedtime,
        );
        _showSuccess('🏋️ Fitness First preset applied!');
        break;
    }
    await _loadPendingCount();
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: const Color(0xFF10B981),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
}
