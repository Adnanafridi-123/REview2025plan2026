import 'dart:async';
import 'package:flutter/material.dart';
import '../../services/notification_helper.dart';
import '../../widgets/beautiful_back_button.dart';

/// Custom Reminder Model
class CustomReminder {
  final String id;
  final String title;
  final DateTime dateTime;
  final bool isActive;

  CustomReminder({
    required this.id,
    required this.title,
    required this.dateTime,
    this.isActive = true,
  });
}

class ReminderSettingsScreen extends StatefulWidget {
  const ReminderSettingsScreen({super.key});

  @override
  State<ReminderSettingsScreen> createState() => _ReminderSettingsScreenState();
}

class _ReminderSettingsScreenState extends State<ReminderSettingsScreen> {
  final NotificationHelper _notificationHelper = NotificationHelper();
  final List<CustomReminder> _reminders = [];
  int _pendingCount = 0;
  Timer? _countdownTimer;

  @override
  void initState() {
    super.initState();
    _loadPendingCount();
    // Update countdown every second
    _countdownTimer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() {});
    });
  }

  @override
  void dispose() {
    _countdownTimer?.cancel();
    super.dispose();
  }

  Future<void> _loadPendingCount() async {
    final count = await _notificationHelper.getPendingCount();
    if (mounted) setState(() => _pendingCount = count);
  }

  String _formatDateTime(DateTime dt) {
    final hour = dt.hour > 12 ? dt.hour - 12 : (dt.hour == 0 ? 12 : dt.hour);
    final amPm = dt.hour >= 12 ? 'PM' : 'AM';
    final minute = dt.minute.toString().padLeft(2, '0');
    final day = dt.day.toString().padLeft(2, '0');
    final month = dt.month.toString().padLeft(2, '0');
    return '$day/$month/${dt.year} - $hour:$minute $amPm';
  }

  String _getTimeRemaining(DateTime target) {
    final now = DateTime.now();
    final diff = target.difference(now);
    
    if (diff.isNegative) return 'Passed';
    
    if (diff.inDays > 0) {
      return '${diff.inDays}d ${diff.inHours % 24}h ${diff.inMinutes % 60}m';
    } else if (diff.inHours > 0) {
      return '${diff.inHours}h ${diff.inMinutes % 60}m ${diff.inSeconds % 60}s';
    } else if (diff.inMinutes > 0) {
      return '${diff.inMinutes}m ${diff.inSeconds % 60}s';
    } else {
      return '${diff.inSeconds}s';
    }
  }

  Future<void> _addReminder() async {
    final titleController = TextEditingController();
    DateTime selectedDate = DateTime.now().add(const Duration(minutes: 5));
    TimeOfDay selectedTime = TimeOfDay.fromDateTime(selectedDate);

    final result = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          padding: EdgeInsets.only(
            bottom: MediaQuery.of(context).viewInsets.bottom,
          ),
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: [Color(0xFF1a1a2e), Color(0xFF16213e)],
            ),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Header
                Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: Colors.amber.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: const Icon(Icons.alarm_add, color: Colors.amber, size: 28),
                    ),
                    const SizedBox(width: 16),
                    const Expanded(
                      child: Text(
                        'Add New Reminder',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // Title Field
                TextField(
                  controller: titleController,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  decoration: InputDecoration(
                    labelText: 'Reminder Title',
                    labelStyle: const TextStyle(color: Colors.white70),
                    hintText: 'e.g., Take medicine, Meeting, etc.',
                    hintStyle: TextStyle(color: Colors.white.withOpacity(0.3)),
                    prefixIcon: const Icon(Icons.edit, color: Colors.amber),
                    filled: true,
                    fillColor: Colors.white.withOpacity(0.1),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Date Picker
                const Text(
                  '📅 Select Date',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () async {
                    final date = await showDatePicker(
                      context: context,
                      initialDate: selectedDate,
                      firstDate: DateTime.now(),
                      lastDate: DateTime.now().add(const Duration(days: 365)),
                      builder: (context, child) => Theme(
                        data: ThemeData.dark().copyWith(
                          colorScheme: const ColorScheme.dark(
                            primary: Colors.amber,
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
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.amber.withOpacity(0.5)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.calendar_today, color: Colors.amber),
                        const SizedBox(width: 12),
                        Text(
                          '${selectedDate.day}/${selectedDate.month}/${selectedDate.year}',
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const Spacer(),
                        const Icon(Icons.arrow_drop_down, color: Colors.amber),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // Time Picker
                const Text(
                  '⏰ Select Time (AM/PM)',
                  style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                ),
                const SizedBox(height: 8),
                GestureDetector(
                  onTap: () async {
                    final time = await showTimePicker(
                      context: context,
                      initialTime: selectedTime,
                      builder: (context, child) => Theme(
                        data: ThemeData.dark().copyWith(
                          colorScheme: const ColorScheme.dark(
                            primary: Colors.amber,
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
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.amber.withOpacity(0.5)),
                    ),
                    child: Row(
                      children: [
                        const Icon(Icons.access_time, color: Colors.amber),
                        const SizedBox(width: 12),
                        Text(
                          '${selectedTime.hourOfPeriod == 0 ? 12 : selectedTime.hourOfPeriod}:${selectedTime.minute.toString().padLeft(2, '0')} ${selectedTime.period == DayPeriod.am ? 'AM' : 'PM'}',
                          style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: Colors.amber,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            selectedTime.period == DayPeriod.am ? 'AM' : 'PM',
                            style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                // Save Button
                SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton.icon(
                    onPressed: () {
                      if (titleController.text.isEmpty) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(content: Text('Please enter a title'), backgroundColor: Colors.red),
                        );
                        return;
                      }
                      Navigator.pop(context, true);
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amber,
                      foregroundColor: Colors.black,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    ),
                    icon: const Icon(Icons.alarm_add, size: 24),
                    label: const Text('Set Reminder', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );

    if (result == true && titleController.text.isNotEmpty) {
      final id = DateTime.now().millisecondsSinceEpoch.toString();
      final reminder = CustomReminder(
        id: id,
        title: titleController.text,
        dateTime: selectedDate,
      );

      setState(() => _reminders.add(reminder));

      // Schedule notification
      final now = DateTime.now();
      final delay = selectedDate.difference(now);
      
      if (delay.isNegative) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('⚠️ Time already passed!'), backgroundColor: Colors.orange),
        );
        return;
      }

      // Show immediate confirmation
      await _notificationHelper.showNow(
        id: int.parse(id) % 100000,
        title: '✅ Reminder Set!',
        body: '${reminder.title}\n⏰ ${_formatDateTime(reminder.dateTime)}\n⏳ In ${_getTimeRemaining(reminder.dateTime)}',
      );

      // Schedule the actual reminder using a Timer (more reliable for testing)
      Timer(delay, () async {
        await _notificationHelper.showNow(
          id: (int.parse(id) + 1) % 100000,
          title: '🔔 REMINDER: ${reminder.title}',
          body: 'Time to: ${reminder.title}\n⏰ It\'s ${_formatDateTime(DateTime.now())}',
        );
      });

      await _loadPendingCount();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Expanded(child: Text('✅ Reminder set for ${_formatDateTime(selectedDate)}')),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
          ),
        );
      }
    }
  }

  Future<void> _deleteReminder(CustomReminder reminder) async {
    setState(() => _reminders.remove(reminder));
    await _notificationHelper.cancel(int.parse(reminder.id) % 100000);
    await _loadPendingCount();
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
              // Header
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const BeautifulBackButton(),
                    const SizedBox(width: 12),
                    const Expanded(
                      child: Text(
                        'Reminders',
                        style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                      decoration: BoxDecoration(
                        color: Colors.amber.withOpacity(0.2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.alarm, color: Colors.amber, size: 16),
                          const SizedBox(width: 6),
                          Text(
                            '${_reminders.length} active',
                            style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Quick Test Buttons
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                child: Row(
                  children: [
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          await _notificationHelper.showTestNotification();
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('✅ Instant notification sent!'), backgroundColor: Colors.green),
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.green,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        icon: const Icon(Icons.flash_on, size: 18),
                        label: const Text('Instant Test'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          // Show notification after 5 seconds
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content: Text('⏰ Notification coming in 5 seconds...'),
                              backgroundColor: Colors.orange,
                              duration: Duration(seconds: 3),
                            ),
                          );
                          await Future.delayed(const Duration(seconds: 5));
                          await _notificationHelper.showNow(
                            id: 88888,
                            title: '⏰ 5 Second Test!',
                            body: 'This notification came after 5 seconds! ✅',
                          );
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.orange,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        icon: const Icon(Icons.timer, size: 18),
                        label: const Text('5 Sec Test'),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              // Reminders List
              Expanded(
                child: _reminders.isEmpty
                    ? Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.alarm_off, size: 80, color: Colors.white.withOpacity(0.3)),
                            const SizedBox(height: 16),
                            Text(
                              'No reminders yet',
                              style: TextStyle(color: Colors.white.withOpacity(0.5), fontSize: 18),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'Tap + to add a new reminder',
                              style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 14),
                            ),
                          ],
                        ),
                      )
                    : ListView.builder(
                        padding: const EdgeInsets.all(16),
                        itemCount: _reminders.length,
                        itemBuilder: (context, index) {
                          final reminder = _reminders[index];
                          final isPassed = reminder.dateTime.isBefore(DateTime.now());
                          return Container(
                            margin: const EdgeInsets.only(bottom: 12),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: isPassed
                                    ? [Colors.grey.withOpacity(0.3), Colors.grey.withOpacity(0.1)]
                                    : [Colors.amber.withOpacity(0.2), Colors.orange.withOpacity(0.1)],
                              ),
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(
                                color: isPassed ? Colors.grey.withOpacity(0.3) : Colors.amber.withOpacity(0.5),
                              ),
                            ),
                            child: ListTile(
                              contentPadding: const EdgeInsets.all(16),
                              leading: Container(
                                width: 50,
                                height: 50,
                                decoration: BoxDecoration(
                                  color: isPassed ? Colors.grey : Colors.amber,
                                  borderRadius: BorderRadius.circular(12),
                                ),
                                child: Icon(
                                  isPassed ? Icons.alarm_off : Icons.alarm,
                                  color: isPassed ? Colors.white54 : Colors.black,
                                  size: 28,
                                ),
                              ),
                              title: Text(
                                reminder.title,
                                style: TextStyle(
                                  color: isPassed ? Colors.white54 : Colors.white,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 16,
                                  decoration: isPassed ? TextDecoration.lineThrough : null,
                                ),
                              ),
                              subtitle: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  const SizedBox(height: 4),
                                  Text(
                                    _formatDateTime(reminder.dateTime),
                                    style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13),
                                  ),
                                  const SizedBox(height: 4),
                                  Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                    decoration: BoxDecoration(
                                      color: isPassed ? Colors.red.withOpacity(0.3) : Colors.green.withOpacity(0.3),
                                      borderRadius: BorderRadius.circular(8),
                                    ),
                                    child: Text(
                                      isPassed ? '⏱️ Passed' : '⏳ ${_getTimeRemaining(reminder.dateTime)}',
                                      style: TextStyle(
                                        color: isPassed ? Colors.red[300] : Colors.green[300],
                                        fontWeight: FontWeight.bold,
                                        fontSize: 12,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                              trailing: IconButton(
                                icon: const Icon(Icons.delete, color: Colors.red),
                                onPressed: () => _deleteReminder(reminder),
                              ),
                            ),
                          );
                        },
                      ),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _addReminder,
        backgroundColor: Colors.amber,
        icon: const Icon(Icons.add_alarm, color: Colors.black),
        label: const Text('Add Reminder', style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
