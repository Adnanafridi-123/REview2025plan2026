import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:hive_flutter/hive_flutter.dart';
import '../../services/smart_alarm_service.dart';
import '../../widgets/beautiful_back_button.dart';
import '../../utils/ux_helpers.dart';

/// ═══════════════════════════════════════════════════════════════════════════════
/// 🚀 SMART REMINDER SCREEN - FULLY FIXED & ENHANCED
/// ═══════════════════════════════════════════════════════════════════════════════
/// 
/// Features:
/// ✅ Beautiful gradient UI with ScreenUtil responsive
/// ✅ Custom reminder creation with date/time picker
/// ✅ View all active reminders list
/// ✅ Edit/Delete individual reminders
/// ✅ Toggle switches for preset reminder types
/// ✅ Time pickers with AM/PM
/// ✅ Real-time countdown to next reminder
/// ✅ Test notification buttons
/// ✅ Quick presets (Morning Person, Night Owl, etc.)
/// ✅ Proper notification scheduling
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
  Box? _reminderBox;
  Box? _customRemindersBox;
  bool _isLoading = true;
  List<Map<String, dynamic>> _customReminders = [];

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
  
  // Sound Settings
  String _healthSoundId = 'song1';

  // Animation
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _loadSettings();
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

  Future<void> _loadSettings() async {
    try {
      _reminderBox = await Hive.openBox('smart_reminder_settings');
      _customRemindersBox = await Hive.openBox('custom_reminders');
      
      // Load custom reminders
      final customList = _customRemindersBox?.get('reminders', defaultValue: <dynamic>[]) ?? <dynamic>[];
      _customReminders = List<Map<String, dynamic>>.from(
        customList.map((e) => Map<String, dynamic>.from(e as Map)),
      );
      
      setState(() {
        _waterReminders = _reminderBox?.get('waterReminders', defaultValue: false) ?? false;
        _exerciseReminder = _reminderBox?.get('exerciseReminder', defaultValue: false) ?? false;
        _sleepReminder = _reminderBox?.get('sleepReminder', defaultValue: false) ?? false;
        _weeklyBudget = _reminderBox?.get('weeklyBudget', defaultValue: false) ?? false;
        _monthlySavings = _reminderBox?.get('monthlySavings', defaultValue: false) ?? false;
        _dailyMotivation = _reminderBox?.get('dailyMotivation', defaultValue: false) ?? false;
        
        // Load times
        final exH = _reminderBox?.get('exerciseTimeHour', defaultValue: 7) ?? 7;
        final exM = _reminderBox?.get('exerciseTimeMin', defaultValue: 0) ?? 0;
        _exerciseTime = TimeOfDay(hour: exH, minute: exM);
        
        final bedH = _reminderBox?.get('bedtimeHour', defaultValue: 22) ?? 22;
        final bedM = _reminderBox?.get('bedtimeMin', defaultValue: 30) ?? 30;
        _bedtime = TimeOfDay(hour: bedH, minute: bedM);
        
        final motH = _reminderBox?.get('motivationTimeHour', defaultValue: 8) ?? 8;
        final motM = _reminderBox?.get('motivationTimeMin', defaultValue: 0) ?? 0;
        _motivationTime = TimeOfDay(hour: motH, minute: motM);
        
        final budH = _reminderBox?.get('budgetTimeHour', defaultValue: 10) ?? 10;
        final budM = _reminderBox?.get('budgetTimeMin', defaultValue: 0) ?? 0;
        _budgetTime = TimeOfDay(hour: budH, minute: budM);
        
        _budgetDay = _reminderBox?.get('budgetDay', defaultValue: DateTime.sunday) ?? DateTime.sunday;
        
        _isLoading = false;
      });
    } catch (e) {
      debugPrint('Error loading reminder settings: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }
  
  Future<void> _saveCustomReminders() async {
    await _customRemindersBox?.put('reminders', _customReminders);
  }

  Future<void> _saveSettings() async {
    await _reminderBox?.put('waterReminders', _waterReminders);
    await _reminderBox?.put('exerciseReminder', _exerciseReminder);
    await _reminderBox?.put('sleepReminder', _sleepReminder);
    await _reminderBox?.put('weeklyBudget', _weeklyBudget);
    await _reminderBox?.put('monthlySavings', _monthlySavings);
    await _reminderBox?.put('dailyMotivation', _dailyMotivation);
    
    await _reminderBox?.put('exerciseTimeHour', _exerciseTime.hour);
    await _reminderBox?.put('exerciseTimeMin', _exerciseTime.minute);
    await _reminderBox?.put('bedtimeHour', _bedtime.hour);
    await _reminderBox?.put('bedtimeMin', _bedtime.minute);
    await _reminderBox?.put('motivationTimeHour', _motivationTime.hour);
    await _reminderBox?.put('motivationTimeMin', _motivationTime.minute);
    await _reminderBox?.put('budgetTimeHour', _budgetTime.hour);
    await _reminderBox?.put('budgetTimeMin', _budgetTime.minute);
    await _reminderBox?.put('budgetDay', _budgetDay);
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
    if (_isLoading) {
      return Scaffold(
        body: Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [Color(0xFF1a1a2e), Color(0xFF16213e), Color(0xFF0f3460)],
            ),
          ),
          child: const Center(
            child: CircularProgressIndicator(color: Color(0xFF8B5CF6)),
          ),
        ),
      );
    }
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
                      _buildCustomRemindersSection(),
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
      subtitle: 'Water, Exercise & Sleep tracking with alarm sounds',
      color: const Color(0xFF14B8A6),
      children: [
        // Sound Selection for Health Reminders
        Container(
          padding: EdgeInsets.all(16.w),
          margin: EdgeInsets.only(bottom: 16.h),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                const Color(0xFF667eea).withOpacity(0.15),
                const Color(0xFF764ba2).withOpacity(0.1),
              ],
            ),
            borderRadius: BorderRadius.circular(16.r),
            border: Border.all(color: const Color(0xFF667eea).withOpacity(0.3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Icon(Icons.music_note, color: const Color(0xFF667eea), size: 20.sp),
                  SizedBox(width: 8.w),
                  Text(
                    'Alarm Sound',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () => _showHealthSoundPicker(),
                    child: Container(
                      padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 6.h),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                        ),
                        borderRadius: BorderRadius.circular(20.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.audiotrack, color: Colors.white, size: 16.sp),
                          SizedBox(width: 6.w),
                          Text(
                            AlarmSounds.getSoundName(_healthSoundId),
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12.sp,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        
        _buildToggleCard(
          icon: '💧',
          title: 'Water Reminders',
          subtitle: 'Every 2 hours (8 AM - 10 PM)',
          isActive: _waterReminders,
          color: const Color(0xFF06B6D4),
          onChanged: (value) async {
            setState(() => _waterReminders = value);
            if (value) {
              await _alarmService.scheduleHealthReminders(water: true, soundId: _healthSoundId);
              _showSuccess('💧 Water reminders activated!');
            } else {
              await _alarmService.cancelHealthReminders();
            }
            await _saveSettings();
            await _loadPendingCount();
          },
        ),
        SizedBox(height: 12.h),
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
                soundId: _healthSoundId,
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
                soundId: _healthSoundId,
              );
              _showSuccess('🏃 Exercise reminder activated!');
            }
            await _saveSettings();
            await _loadPendingCount();
          },
        ),
        SizedBox(height: 12.h),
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
                soundId: _healthSoundId,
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
                soundId: _healthSoundId,
              );
              _showSuccess('😴 Sleep reminder activated!');
            }
            await _saveSettings();
            await _loadPendingCount();
          },
        ),
      ],
    );
  }
  
  void _showHealthSoundPicker() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1a1a2e),
      isScrollControlled: true,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.r)),
      ),
      builder: (ctx) => Container(
        padding: EdgeInsets.all(20.w),
        constraints: BoxConstraints(maxHeight: MediaQuery.of(context).size.height * 0.7),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Center(
              child: Container(
                width: 50.w,
                height: 5.h,
                decoration: BoxDecoration(
                  gradient: const LinearGradient(
                    colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                  ),
                  borderRadius: BorderRadius.circular(10.r),
                ),
              ),
            ),
            SizedBox(height: 20.h),
            Text(
              '🔊 Select Alarm Sound',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 8.h),
            Text(
              'This sound will be used for all health reminders',
              style: TextStyle(color: Colors.white54, fontSize: 13.sp),
            ),
            SizedBox(height: 16.h),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  children: AlarmSounds.sounds.map((sound) {
                    final isSelected = _healthSoundId == sound['id'];
                    return GestureDetector(
                      onTap: () {
                        setState(() => _healthSoundId = sound['id']!);
                        HapticFeedback.selectionClick();
                        Navigator.pop(ctx);
                      },
                      child: Container(
                        margin: EdgeInsets.only(bottom: 8.h),
                        padding: EdgeInsets.all(16.w),
                        decoration: BoxDecoration(
                          gradient: isSelected ? const LinearGradient(
                            colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                          ) : null,
                          color: isSelected ? null : Colors.white.withOpacity(0.05),
                          borderRadius: BorderRadius.circular(12.r),
                          border: Border.all(
                            color: isSelected ? Colors.transparent : Colors.white.withOpacity(0.1),
                          ),
                        ),
                        child: Row(
                          children: [
                            Container(
                              width: 40.w,
                              height: 40.w,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: isSelected ? Colors.white : const Color(0xFF667eea).withOpacity(0.2),
                              ),
                              child: Icon(
                                Icons.music_note,
                                color: isSelected ? const Color(0xFF667eea) : Colors.white54,
                                size: 20.sp,
                              ),
                            ),
                            SizedBox(width: 14.w),
                            Expanded(
                              child: Text(
                                sound['name']!,
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 16.sp,
                                  fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                ),
                              ),
                            ),
                            if (isSelected)
                              Icon(Icons.check_circle, color: Colors.white, size: 24.sp),
                          ],
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
          ],
        ),
      ),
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
            await _saveSettings();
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
            await _saveSettings();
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
            await _saveSettings();
            await _loadPendingCount();
          },
        ),
      ],
    );
  }

  Widget _buildCustomRemindersSection() {
    return _buildSection(
      title: '📝 Custom Reminders',
      subtitle: 'Create your own reminders with date & time',
      color: const Color(0xFF667eea),
      children: [
        // Add New Reminder Button
        TapScaleButton(
          onTap: () => _showAddReminderDialog(),
          child: Container(
            width: double.infinity,
            padding: EdgeInsets.all(16.w),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF667eea), Color(0xFF764ba2)],
              ),
              borderRadius: BorderRadius.circular(16.r),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF667eea).withOpacity(0.4),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(Icons.add_alarm, color: Colors.white, size: 24.sp),
                SizedBox(width: 12.w),
                Text(
                  '+ Add Custom Reminder',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
        if (_customReminders.isNotEmpty) ...[
          SizedBox(height: 16.h),
          ..._customReminders.asMap().entries.map((entry) {
            final index = entry.key;
            final reminder = entry.value;
            final dateTime = DateTime.parse(reminder['dateTime'] as String);
            final isPast = dateTime.isBefore(DateTime.now());
            
            return Padding(
              padding: EdgeInsets.only(bottom: 12.h),
              child: _buildCustomReminderCard(
                title: reminder['title'] as String,
                dateTime: dateTime,
                isPast: isPast,
                onDelete: () => _deleteCustomReminder(index),
                onEdit: () => _editCustomReminder(index),
              ),
            );
          }),
        ] else ...[
          SizedBox(height: 16.h),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(20.w),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(16.r),
              border: Border.all(color: Colors.white.withOpacity(0.1)),
            ),
            child: Column(
              children: [
                Text('📭', style: TextStyle(fontSize: 40.sp)),
                SizedBox(height: 8.h),
                Text(
                  'No custom reminders yet',
                  style: TextStyle(color: Colors.white54, fontSize: 14.sp),
                ),
                Text(
                  'Tap the button above to create one!',
                  style: TextStyle(color: Colors.white38, fontSize: 12.sp),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildCustomReminderCard({
    required String title,
    required DateTime dateTime,
    required bool isPast,
    required VoidCallback onDelete,
    required VoidCallback onEdit,
  }) {
    final timeStr = '${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    final dateStr = '${dateTime.day}/${dateTime.month}/${dateTime.year}';
    final countdown = _getCountdown(dateTime);
    
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: isPast
              ? [Colors.grey.withOpacity(0.2), Colors.grey.withOpacity(0.1)]
              : [const Color(0xFF667eea).withOpacity(0.2), const Color(0xFF764ba2).withOpacity(0.15)],
        ),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isPast ? Colors.grey.withOpacity(0.3) : const Color(0xFF667eea).withOpacity(0.5),
          width: isPast ? 1 : 1.5,
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 50.w,
            height: 50.w,
            decoration: BoxDecoration(
              gradient: isPast ? null : const LinearGradient(
                colors: [Color(0xFF667eea), Color(0xFF764ba2)],
              ),
              color: isPast ? Colors.grey.withOpacity(0.2) : null,
              borderRadius: BorderRadius.circular(12.r),
            ),
            child: Center(
              child: Icon(
                isPast ? Icons.check_circle : Icons.alarm,
                color: isPast ? Colors.grey : Colors.white,
                size: 24.sp,
              ),
            ),
          ),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: isPast ? Colors.grey : Colors.white,
                    fontSize: 15.sp,
                    fontWeight: FontWeight.bold,
                    decoration: isPast ? TextDecoration.lineThrough : null,
                  ),
                ),
                SizedBox(height: 4.h),
                Row(
                  children: [
                    Icon(Icons.calendar_today, size: 12.sp, color: Colors.white54),
                    SizedBox(width: 4.w),
                    Text(dateStr, style: TextStyle(color: Colors.white54, fontSize: 12.sp)),
                    SizedBox(width: 12.w),
                    Icon(Icons.access_time, size: 12.sp, color: Colors.white54),
                    SizedBox(width: 4.w),
                    Text(timeStr, style: TextStyle(color: Colors.white54, fontSize: 12.sp)),
                  ],
                ),
                if (!isPast) ...[
                  SizedBox(height: 4.h),
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 8.w, vertical: 2.h),
                    decoration: BoxDecoration(
                      color: const Color(0xFF667eea).withOpacity(0.2),
                      borderRadius: BorderRadius.circular(8.r),
                    ),
                    child: Text(
                      '⏱ $countdown',
                      style: TextStyle(
                        color: const Color(0xFF667eea),
                        fontSize: 11.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
          IconButton(
            icon: Icon(Icons.edit, color: Colors.white54, size: 20.sp),
            onPressed: onEdit,
          ),
          IconButton(
            icon: Icon(Icons.delete_outline, color: Colors.redAccent, size: 20.sp),
            onPressed: onDelete,
          ),
        ],
      ),
    );
  }

  String _getCountdown(DateTime target) {
    final now = DateTime.now();
    if (target.isBefore(now)) return 'Completed';
    
    final diff = target.difference(now);
    if (diff.inDays > 0) {
      return 'In ${diff.inDays}d ${diff.inHours % 24}h';
    } else if (diff.inHours > 0) {
      return 'In ${diff.inHours}h ${diff.inMinutes % 60}m';
    } else if (diff.inMinutes > 0) {
      return 'In ${diff.inMinutes}m';
    } else {
      return 'In ${diff.inSeconds}s';
    }
  }

  Future<void> _showAddReminderDialog({int? editIndex}) async {
    final isEditing = editIndex != null;
    final titleController = TextEditingController(
      text: isEditing ? _customReminders[editIndex]['title'] as String : '',
    );
    DateTime selectedDate = isEditing 
        ? DateTime.parse(_customReminders[editIndex]['dateTime'] as String)
        : DateTime.now().add(const Duration(hours: 1));
    TimeOfDay selectedTime = TimeOfDay.fromDateTime(selectedDate);
    String selectedSoundId = isEditing 
        ? (_customReminders[editIndex]['soundId'] as String?) ?? 'song1'
        : 'song1';

    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => StatefulBuilder(
        builder: (modalContext, setModalState) {
          return Container(
            margin: EdgeInsets.only(top: 60.h),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [Color(0xFF1a1a2e), Color(0xFF16213e)],
              ),
              borderRadius: BorderRadius.vertical(top: Radius.circular(28.r)),
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFF667eea).withOpacity(0.3),
                  blurRadius: 20,
                  offset: const Offset(0, -5),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                // Drag Handle
                Container(
                  margin: EdgeInsets.only(top: 12.h),
                  width: 50.w,
                  height: 5.h,
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                    ),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                ),
                
                // Header with Gradient
                Container(
                  padding: EdgeInsets.all(20.w),
                  child: Row(
                    children: [
                      Container(
                        padding: EdgeInsets.all(12.w),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                          ),
                          borderRadius: BorderRadius.circular(16.r),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF667eea).withOpacity(0.4),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: Icon(
                          isEditing ? Icons.edit_notifications : Icons.notification_add,
                          color: Colors.white,
                          size: 28.sp,
                        ),
                      ),
                      SizedBox(width: 16.w),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isEditing ? 'Edit Reminder' : 'New Reminder',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 24.sp,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text(
                              isEditing ? 'Update your reminder details' : 'Set a custom alarm with sound',
                              style: TextStyle(
                                color: Colors.white54,
                                fontSize: 13.sp,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                
                // Scrollable Content
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.symmetric(horizontal: 20.w),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title Input with Glow
                        Container(
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16.r),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFF667eea).withOpacity(0.2),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: TextField(
                            controller: titleController,
                            style: TextStyle(color: Colors.white, fontSize: 16.sp),
                            decoration: InputDecoration(
                              labelText: '📝 Reminder Title',
                              labelStyle: TextStyle(color: const Color(0xFF667eea), fontSize: 14.sp),
                              hintText: 'e.g., Doctor Appointment, Meeting...',
                              hintStyle: TextStyle(color: Colors.white30, fontSize: 14.sp),
                              filled: true,
                              fillColor: Colors.white.withOpacity(0.08),
                              border: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16.r),
                                borderSide: BorderSide(color: const Color(0xFF667eea).withOpacity(0.3)),
                              ),
                              enabledBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16.r),
                                borderSide: BorderSide(color: const Color(0xFF667eea).withOpacity(0.3)),
                              ),
                              focusedBorder: OutlineInputBorder(
                                borderRadius: BorderRadius.circular(16.r),
                                borderSide: const BorderSide(color: Color(0xFF667eea), width: 2),
                              ),
                              prefixIcon: const Icon(Icons.edit_note, color: Color(0xFF667eea)),
                            ),
                          ),
                        ),
                        SizedBox(height: 20.h),
                        
                        // Date & Time Section
                        Text(
                          '📅 Date & Time',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        Row(
                          children: [
                            // Date Picker
                            Expanded(
                              child: GestureDetector(
                                onTap: () async {
                                  final date = await showDatePicker(
                                    context: modalContext,
                                    initialDate: selectedDate,
                                    firstDate: DateTime.now(),
                                    lastDate: DateTime.now().add(const Duration(days: 365)),
                                    builder: (context, child) => Theme(
                                      data: ThemeData.dark().copyWith(
                                        colorScheme: const ColorScheme.dark(
                                          primary: Color(0xFF667eea),
                                          surface: Color(0xFF1a1a2e),
                                        ),
                                      ),
                                      child: child!,
                                    ),
                                  );
                                  if (date != null) {
                                    setModalState(() {
                                      selectedDate = DateTime(
                                        date.year, date.month, date.day,
                                        selectedTime.hour, selectedTime.minute,
                                      );
                                    });
                                  }
                                },
                                child: Container(
                                  padding: EdgeInsets.all(16.w),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        const Color(0xFF667eea).withOpacity(0.2),
                                        const Color(0xFF764ba2).withOpacity(0.1),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(16.r),
                                    border: Border.all(color: const Color(0xFF667eea).withOpacity(0.4)),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.calendar_month, color: const Color(0xFF667eea), size: 22.sp),
                                      SizedBox(width: 8.w),
                                      Text(
                                        '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                                        style: TextStyle(color: Colors.white, fontSize: 15.sp, fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                            SizedBox(width: 12.w),
                            // Time Picker
                            Expanded(
                              child: GestureDetector(
                                onTap: () async {
                                  final time = await showTimePicker(
                                    context: modalContext,
                                    initialTime: selectedTime,
                                    builder: (context, child) => Theme(
                                      data: ThemeData.dark().copyWith(
                                        colorScheme: const ColorScheme.dark(
                                          primary: Color(0xFF764ba2),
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
                                    setModalState(() {
                                      selectedTime = time;
                                      selectedDate = DateTime(
                                        selectedDate.year, selectedDate.month, selectedDate.day,
                                        time.hour, time.minute,
                                      );
                                    });
                                  }
                                },
                                child: Container(
                                  padding: EdgeInsets.all(16.w),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        const Color(0xFF764ba2).withOpacity(0.2),
                                        const Color(0xFFf093fb).withOpacity(0.1),
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(16.r),
                                    border: Border.all(color: const Color(0xFF764ba2).withOpacity(0.4)),
                                  ),
                                  child: Row(
                                    mainAxisAlignment: MainAxisAlignment.center,
                                    children: [
                                      Icon(Icons.access_time_filled, color: const Color(0xFF764ba2), size: 22.sp),
                                      SizedBox(width: 8.w),
                                      Text(
                                        _formatTime(selectedTime),
                                        style: TextStyle(color: Colors.white, fontSize: 15.sp, fontWeight: FontWeight.w600),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(height: 20.h),
                        
                        // Sound Selection
                        Text(
                          '🔊 Alarm Sound',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        SizedBox(height: 12.h),
                        Container(
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.05),
                            borderRadius: BorderRadius.circular(16.r),
                            border: Border.all(color: const Color(0xFF667eea).withOpacity(0.2)),
                          ),
                          child: Column(
                            children: AlarmSounds.sounds.map((sound) {
                              final isSelected = selectedSoundId == sound['id'];
                              return GestureDetector(
                                onTap: () {
                                  setModalState(() => selectedSoundId = sound['id']!);
                                  HapticFeedback.selectionClick();
                                },
                                child: Container(
                                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
                                  decoration: BoxDecoration(
                                    gradient: isSelected ? const LinearGradient(
                                      colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                                    ) : null,
                                    borderRadius: BorderRadius.circular(12.r),
                                  ),
                                  child: Row(
                                    children: [
                                      Container(
                                        width: 28.w,
                                        height: 28.w,
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: isSelected ? Colors.white : Colors.white.withOpacity(0.1),
                                          border: Border.all(
                                            color: isSelected ? Colors.white : Colors.white30,
                                            width: 2,
                                          ),
                                        ),
                                        child: isSelected 
                                            ? Icon(Icons.music_note, color: const Color(0xFF667eea), size: 16.sp)
                                            : null,
                                      ),
                                      SizedBox(width: 14.w),
                                      Expanded(
                                        child: Text(
                                          sound['name']!,
                                          style: TextStyle(
                                            color: Colors.white,
                                            fontSize: 15.sp,
                                            fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                          ),
                                        ),
                                      ),
                                      if (isSelected)
                                        Icon(Icons.check_circle, color: Colors.white, size: 22.sp),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                        SizedBox(height: 24.h),
                      ],
                    ),
                  ),
                ),
                
                // Save Button - Fixed at bottom
                Container(
                  padding: EdgeInsets.all(20.w),
                  decoration: BoxDecoration(
                    color: const Color(0xFF1a1a2e),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 10,
                        offset: const Offset(0, -5),
                      ),
                    ],
                  ),
                  child: SafeArea(
                    child: GestureDetector(
                      onTap: () {
                        final title = titleController.text.trim();
                        if (title.isEmpty) {
                          UXHelpers.showErrorSnackBar(modalContext, 'Please enter a title');
                          return;
                        }
                        if (selectedDate.isBefore(DateTime.now())) {
                          UXHelpers.showErrorSnackBar(modalContext, 'Please select a future date/time');
                          return;
                        }
                        HapticFeedback.mediumImpact();
                        Navigator.pop(modalContext, {
                          'title': title,
                          'dateTime': selectedDate.toIso8601String(),
                          'soundId': selectedSoundId,
                        });
                      },
                      child: Container(
                        width: double.infinity,
                        padding: EdgeInsets.symmetric(vertical: 18.h),
                        decoration: BoxDecoration(
                          gradient: const LinearGradient(
                            colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                          ),
                          borderRadius: BorderRadius.circular(16.r),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFF667eea).withOpacity(0.5),
                              blurRadius: 15,
                              offset: const Offset(0, 5),
                            ),
                          ],
                        ),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              isEditing ? Icons.save : Icons.alarm_add,
                              color: Colors.white,
                              size: 24.sp,
                            ),
                            SizedBox(width: 10.w),
                            Text(
                              isEditing ? 'UPDATE REMINDER' : 'CREATE REMINDER',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 17.sp,
                                fontWeight: FontWeight.bold,
                                letterSpacing: 1,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );

    // Handle the result
    if (result != null) {
      final reminder = {
        'title': result['title'],
        'dateTime': result['dateTime'],
        'id': isEditing 
            ? _customReminders[editIndex]['id'] 
            : DateTime.now().millisecondsSinceEpoch,
        'soundId': result['soundId'],
      };
      
      if (isEditing) {
        // Cancel old alarm first
        await _alarmService.cancelCustomReminder(_customReminders[editIndex]['id'].toString());
        _customReminders[editIndex] = reminder;
      } else {
        _customReminders.add(reminder);
      }
      
      await _saveCustomReminders();
      
      // Schedule the alarm with sound
      await _alarmService.scheduleCustomReminder(
        id: reminder['id'].toString(),
        title: reminder['title'] as String,
        body: '🔔 Reminder: ${reminder['title']}',
        dateTime: DateTime.parse(reminder['dateTime'] as String),
        soundId: reminder['soundId'] as String,
      );
      
      await _loadPendingCount();
      setState(() {});
      
      if (mounted) {
        UXHelpers.showSuccessSnackBar(
          context,
          isEditing ? 'Reminder updated! ✅' : 'Reminder created! ⏰',
        );
      }
    }
  }

  Future<void> _deleteCustomReminder(int index) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16.r)),
        title: Text('Delete Reminder?', style: TextStyle(color: Colors.white, fontSize: 18.sp)),
        content: Text(
          'This will delete "${_customReminders[index]['title']}" permanently.',
          style: TextStyle(color: Colors.white70, fontSize: 14.sp),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text('Cancel', style: TextStyle(color: Colors.white54, fontSize: 14.sp)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text('Delete', style: TextStyle(color: Colors.redAccent, fontSize: 14.sp)),
          ),
        ],
      ),
    );
    
    if (confirm == true) {
      final id = _customReminders[index]['id'].toString();
      await _alarmService.cancelCustomReminder(id);
      _customReminders.removeAt(index);
      await _saveCustomReminders();
      await _loadPendingCount();
      setState(() {});
      if (mounted) {
        UXHelpers.showInfoSnackBar(context, 'Reminder deleted');
      }
    }
  }

  void _editCustomReminder(int index) {
    _showAddReminderDialog(editIndex: index);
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
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.6,
            ),
            padding: const EdgeInsets.all(20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.3),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                  const Text(
                    'Select Day for Budget Review',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  ...days.map((d) => Container(
                    margin: const EdgeInsets.only(bottom: 8),
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      tileColor: _budgetDay == d.$1 
                          ? const Color(0xFFF59E0B).withOpacity(0.2)
                          : Colors.white.withOpacity(0.05),
                      title: Text(
                        d.$2, 
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500),
                      ),
                      trailing: _budgetDay == d.$1 
                          ? const Icon(Icons.check_circle, color: Color(0xFFF59E0B))
                          : const Icon(Icons.radio_button_unchecked, color: Colors.white24),
                      onTap: () {
                        setState(() => _budgetDay = d.$1);
                        Navigator.pop(ctx);
                      },
                    ),
                  )),
                  const SizedBox(height: 10),
                ],
              ),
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
