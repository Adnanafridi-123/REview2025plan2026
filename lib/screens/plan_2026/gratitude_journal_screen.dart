import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:intl/intl.dart';
import '../../widgets/beautiful_back_button.dart';
import '../../widgets/lottie_animations.dart';
import '../../utils/app_theme.dart';

/// Gratitude Journal Screen
/// Daily gratitude entries with beautiful UI
class GratitudeJournalScreen extends StatefulWidget {
  const GratitudeJournalScreen({super.key});

  @override
  State<GratitudeJournalScreen> createState() => _GratitudeJournalScreenState();
}

class _GratitudeJournalScreenState extends State<GratitudeJournalScreen>
    with TickerProviderStateMixin {
  bool _isLoading = true;
  List<Map<String, dynamic>> _entries = [];
  Box? _gratitudeBox;
  
  late AnimationController _fabController;
  late Animation<double> _fabAnimation;

  final List<String> _prompts = [
    "What made you smile today? 😊",
    "What are you thankful for right now? 🙏",
    "Who made a positive impact on your day? 💕",
    "What small thing brought you joy? ✨",
    "What achievement are you proud of? 🏆",
    "What beautiful thing did you notice today? 🌸",
    "What challenge helped you grow? 💪",
    "What memory makes you happy? 🎉",
  ];

  final List<String> _moods = ['😊', '😄', '🥰', '😌', '🤗', '💪', '🙏', '✨'];

  @override
  void initState() {
    super.initState();
    _fabController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
    );
    _fabAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _fabController, curve: Curves.easeOut),
    );
    _loadEntries();
  }

  @override
  void dispose() {
    _fabController.dispose();
    super.dispose();
  }

  Future<void> _loadEntries() async {
    try {
      if (!Hive.isBoxOpen('gratitude_journal')) {
        _gratitudeBox = await Hive.openBox('gratitude_journal');
      } else {
        _gratitudeBox = Hive.box('gratitude_journal');
      }

      final List<Map<String, dynamic>> loadedEntries = [];
      for (var key in _gratitudeBox!.keys) {
        final data = _gratitudeBox!.get(key);
        if (data != null) {
          loadedEntries.add(Map<String, dynamic>.from(data));
        }
      }

      // Sort by date (newest first)
      loadedEntries.sort((a, b) {
        final dateA = DateTime.tryParse(a['date'] ?? '') ?? DateTime.now();
        final dateB = DateTime.tryParse(b['date'] ?? '') ?? DateTime.now();
        return dateB.compareTo(dateA);
      });

      if (mounted) {
        setState(() {
          _entries = loadedEntries;
          _isLoading = false;
        });
        _fabController.forward();
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _addEntry() async {
    final result = await showModalBottomSheet<Map<String, dynamic>>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => _AddEntrySheet(prompts: _prompts, moods: _moods),
    );

    if (result != null && _gratitudeBox != null) {
      final id = DateTime.now().millisecondsSinceEpoch.toString();
      final entry = {
        'id': id,
        'date': DateTime.now().toIso8601String(),
        'entries': result['entries'],
        'mood': result['mood'],
      };

      await _gratitudeBox!.put(id, entry);
      _loadEntries();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.favorite, color: Colors.white),
                SizedBox(width: 12),
                Text('Gratitude saved! 🙏'),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    }
  }

  Future<void> _deleteEntry(String id) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF2E2A67),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Delete Entry?', style: TextStyle(color: Colors.white)),
        content: const Text(
          'This gratitude entry will be permanently deleted.',
          style: TextStyle(color: Colors.white70),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white70)),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.redAccent),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirm == true && _gratitudeBox != null) {
      await _gratitudeBox!.delete(id);
      _loadEntries();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: GradientBackground(
        child: SafeArea(
          child: Column(
            children: [
              _buildHeader(),
              _buildStats(),
              Expanded(
                child: _isLoading
                    ? Center(child: LottieWidgets.loading(size: 100))
                    : _entries.isEmpty
                        ? _buildEmpty()
                        : _buildEntryList(),
              ),
            ],
          ),
        ),
      ),
      floatingActionButton: ScaleTransition(
        scale: _fabAnimation,
        child: FloatingActionButton.extended(
          onPressed: _addEntry,
          backgroundColor: const Color(0xFFf093fb),
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text('Add Gratitude', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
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
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Gratitude Journal',
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
                Text(
                  'What are you thankful for today?',
                  style: TextStyle(color: Colors.white.withOpacity( 0.7), fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStats() {
    final today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final hasToday = _entries.any((e) {
      final date = DateTime.tryParse(e['date'] ?? '');
      return date != null && DateFormat('yyyy-MM-dd').format(date) == today;
    });

    // Calculate streak
    int streak = 0;
    DateTime checkDate = DateTime.now();
    for (int i = 0; i < 365; i++) {
      final dateStr = DateFormat('yyyy-MM-dd').format(checkDate);
      final hasEntry = _entries.any((e) {
        final date = DateTime.tryParse(e['date'] ?? '');
        return date != null && DateFormat('yyyy-MM-dd').format(date) == dateStr;
      });
      if (hasEntry) {
        streak++;
        checkDate = checkDate.subtract(const Duration(days: 1));
      } else if (i > 0) {
        break;
      } else {
        checkDate = checkDate.subtract(const Duration(days: 1));
      }
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFFf093fb).withOpacity( 0.3),
            const Color(0xFFf5576c).withOpacity( 0.2),
          ],
        ),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFf093fb).withOpacity( 0.5)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _buildStatItem('📝', '${_entries.length}', 'Total'),
          Container(width: 1, height: 40, color: Colors.white24),
          _buildStatItem('🔥', '$streak', 'Streak'),
          Container(width: 1, height: 40, color: Colors.white24),
          _buildStatItem(hasToday ? '✅' : '⭕', hasToday ? 'Done' : 'Pending', 'Today'),
        ],
      ),
    );
  }

  Widget _buildStatItem(String emoji, String value, String label) {
    return Column(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 24)),
        const SizedBox(height: 4),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(color: Colors.white60, fontSize: 12)),
      ],
    );
  }

  Widget _buildEmpty() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          LottieWidgets.emptyState(size: 150),
          const SizedBox(height: 24),
          const Text(
            'No gratitude entries yet',
            style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Text(
            'Start your gratitude journey today!',
            style: TextStyle(color: Colors.white.withOpacity( 0.7)),
          ),
        ],
      ),
    );
  }

  Widget _buildEntryList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _entries.length,
      itemBuilder: (context, index) {
        final entry = _entries[index];
        return _buildEntryCard(entry);
      },
    );
  }

  Widget _buildEntryCard(Map<String, dynamic> entry) {
    final date = DateTime.tryParse(entry['date'] ?? '') ?? DateTime.now();
    final entries = (entry['entries'] as List?)?.cast<String>() ?? [];
    final mood = entry['mood'] ?? '😊';

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity( 0.1),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.white.withOpacity( 0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFFf093fb).withOpacity( 0.3),
                  const Color(0xFFf5576c).withOpacity( 0.1),
                ],
              ),
              borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
            ),
            child: Row(
              children: [
                Text(mood, style: const TextStyle(fontSize: 28)),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        DateFormat('EEEE, MMM d').format(date),
                        style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                      ),
                      Text(
                        DateFormat('yyyy').format(date),
                        style: TextStyle(color: Colors.white.withOpacity( 0.7), fontSize: 12),
                      ),
                    ],
                  ),
                ),
                IconButton(
                  onPressed: () => _deleteEntry(entry['id']),
                  icon: Icon(Icons.delete_outline, color: Colors.white.withOpacity( 0.5)),
                ),
              ],
            ),
          ),
          // Entries
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: entries.asMap().entries.map((e) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('${e.key + 1}.', style: const TextStyle(color: Color(0xFFf093fb), fontWeight: FontWeight.bold)),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          e.value,
                          style: const TextStyle(color: Colors.white, fontSize: 15, height: 1.4),
                        ),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom sheet for adding new gratitude entry
class _AddEntrySheet extends StatefulWidget {
  final List<String> prompts;
  final List<String> moods;

  const _AddEntrySheet({required this.prompts, required this.moods});

  @override
  State<_AddEntrySheet> createState() => _AddEntrySheetState();
}

class _AddEntrySheetState extends State<_AddEntrySheet> {
  final List<TextEditingController> _controllers = [
    TextEditingController(),
    TextEditingController(),
    TextEditingController(),
  ];
  String _selectedMood = '😊';
  int _currentPromptIndex = 0;

  @override
  void dispose() {
    for (var c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _nextPrompt() {
    setState(() {
      _currentPromptIndex = (_currentPromptIndex + 1) % widget.prompts.length;
    });
  }

  void _submit() {
    final entries = _controllers
        .map((c) => c.text.trim())
        .where((t) => t.isNotEmpty)
        .toList();

    if (entries.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please write at least one thing you\'re grateful for')),
      );
      return;
    }

    Navigator.pop(context, {'entries': entries, 'mood': _selectedMood});
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFF1a1a2e),
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 20,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  const Text('🙏', style: TextStyle(fontSize: 28)),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Today\'s Gratitude',
                      style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white54),
                  ),
                ],
              ),
              const SizedBox(height: 16),

              // Prompt
              GestureDetector(
                onTap: _nextPrompt,
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFFf093fb), Color(0xFFf5576c)],
                    ),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          widget.prompts[_currentPromptIndex],
                          style: const TextStyle(color: Colors.white, fontSize: 16),
                        ),
                      ),
                      const Icon(Icons.refresh, color: Colors.white70, size: 20),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 20),

              // Mood selector
              const Text('How are you feeling?', style: TextStyle(color: Colors.white70, fontSize: 14)),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                children: widget.moods.map((mood) {
                  final isSelected = _selectedMood == mood;
                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedMood = mood);
                      HapticFeedback.selectionClick();
                    },
                    child: Container(
                      padding: const EdgeInsets.all(10),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFf093fb) : Colors.white.withOpacity( 0.1),
                        borderRadius: BorderRadius.circular(12),
                        border: isSelected ? Border.all(color: Colors.white, width: 2) : null,
                      ),
                      child: Text(mood, style: const TextStyle(fontSize: 24)),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 20),

              // Entry fields
              const Text('I am grateful for...', style: TextStyle(color: Colors.white70, fontSize: 14)),
              const SizedBox(height: 8),
              ...List.generate(3, (index) {
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: TextField(
                    controller: _controllers[index],
                    style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(
                      hintText: '${index + 1}. ${index == 0 ? "Something that made me happy..." : index == 1 ? "Someone who helped me..." : "A small blessing..."}',
                      hintStyle: TextStyle(color: Colors.white.withOpacity( 0.4)),
                      filled: true,
                      fillColor: Colors.white.withOpacity( 0.1),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      prefixIcon: Text('${index + 1}.', style: const TextStyle(color: Color(0xFFf093fb))),
                      prefixIconConstraints: const BoxConstraints(minWidth: 40),
                    ),
                    maxLines: 2,
                  ),
                );
              }),
              const SizedBox(height: 16),

              // Submit button
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFf093fb),
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: const Text(
                    'Save Gratitude 🙏',
                    style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
