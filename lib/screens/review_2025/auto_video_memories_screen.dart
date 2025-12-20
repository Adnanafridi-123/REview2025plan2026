import 'dart:async';
import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle, HapticFeedback;
import 'package:photo_manager/photo_manager.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'package:lottie/lottie.dart';
import '../../widgets/beautiful_back_button.dart';
import '../../widgets/lottie_animations.dart';
import '../../utils/constants.dart';

class AutoVideoMemoriesScreen extends StatefulWidget {
  const AutoVideoMemoriesScreen({super.key});

  @override
  State<AutoVideoMemoriesScreen> createState() => _AutoVideoMemoriesScreenState();
}

class _AutoVideoMemoriesScreenState extends State<AutoVideoMemoriesScreen> with TickerProviderStateMixin {
  bool _isLoading = true;
  bool _isPlaying = false;
  bool _isSaving = false;
  int _currentPhotoIndex = 0;
  int _currentMonthIndex = 0;
  
  Map<String, List<AssetEntity>> _photosByMonth = {};
  List<String> _months = [];
  List<AssetEntity> _currentMonthPhotos = [];
  Uint8List? _currentImage;
  
  Timer? _slideTimer;
  late AnimationController _fadeController;
  late AnimationController _zoomController;
  late Animation<double> _fadeAnimation;
  late Animation<double> _zoomAnimation;
  
  // Audio player for background music
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isMusicPlaying = false;
  int _selectedSongIndex = 0;
  String _selectedMusicCategory = 'All';
  
  // Video Style
  int _selectedStyleIndex = 0;
  
  // Video Animation/Transition
  int _selectedAnimationIndex = 0;
  
  // Auto Style Feature - Smart Preferences
  bool _autoStyleEnabled = false;
  Box? _prefsBox;
  Map<int, int> _styleUsageCount = {};
  Map<int, int> _animationUsageCount = {};
  Map<int, int> _musicUsageCount = {};
  
  // Cinematic Animation Controllers
  late AnimationController _cinematicZoomController;
  late AnimationController _vignetteController;
  late AnimationController _gradientController;
  late AnimationController _uiSlideController;
  late Animation<double> _cinematicZoomAnimation;
  late Animation<double> _vignetteAnimation;
  late Animation<double> _gradientAnimation;
  late Animation<Offset> _uiSlideAnimation;
  
  // User-Controllable Animation Settings - DEFAULT ON FOR WOW EFFECT
  bool _cinematicEffectsEnabled = true;
  double _animationIntensity = 1.0; // 0.0 to 1.0 - FULL POWER
  bool _vignetteEnabled = true;
  bool _gradientMotionEnabled = true;
  bool _uiAnimationsEnabled = true;
  
  // Animation Options - Fade durations for smooth transitions
  final List<Map<String, dynamic>> _videoAnimations = [
    {'name': 'None', 'icon': '⏹️', 'fadeIn': 0.0, 'fadeOut': 0.0, 'description': 'No transition'},
    {'name': 'Soft Fade', 'icon': '🌫️', 'fadeIn': 0.3, 'fadeOut': 0.3, 'description': 'Gentle fade'},
    {'name': 'Smooth', 'icon': '💫', 'fadeIn': 0.5, 'fadeOut': 0.5, 'description': 'Smooth transition'},
    {'name': 'Cinematic', 'icon': '🎬', 'fadeIn': 0.8, 'fadeOut': 0.8, 'description': 'Movie style'},
    {'name': 'Dramatic', 'icon': '🎭', 'fadeIn': 1.0, 'fadeOut': 1.0, 'description': 'Dramatic effect'},
    {'name': 'Quick Flash', 'icon': '⚡', 'fadeIn': 0.2, 'fadeOut': 0.2, 'description': 'Fast flash'},
    {'name': 'Slow Reveal', 'icon': '🌅', 'fadeIn': 1.5, 'fadeOut': 0.5, 'description': 'Slow fade in'},
    {'name': 'Slow Exit', 'icon': '🌙', 'fadeIn': 0.5, 'fadeOut': 1.5, 'description': 'Slow fade out'},
  ];
  
  // Video Styles - Enhanced with more working filters
  final List<Map<String, dynamic>> _videoStyles = [
    {'name': 'Cinematic', 'icon': '🎬', 'filter': '', 'description': 'Clean cinematic look'},
    {'name': 'Mirror', 'icon': '🪞', 'filter': 'hflip', 'description': 'Horizontal flip'},
    {'name': 'Flip', 'icon': '🔄', 'filter': 'vflip', 'description': 'Upside down'},
    {'name': 'Negative', 'icon': '🎞️', 'filter': 'negate', 'description': 'Inverted colors'},
    {'name': 'Vintage', 'icon': '📷', 'filter': 'colorchannelmixer=.393:.769:.189:0:.349:.686:.168:0:.272:.534:.131', 'description': 'Sepia tone'},
    {'name': 'B&W', 'icon': '🖤', 'filter': 'hue=s=0', 'description': 'Black & White'},
    {'name': 'Vivid', 'icon': '🌈', 'filter': 'eq=saturation=1.5:contrast=1.1', 'description': 'Enhanced colors'},
    {'name': 'Warm', 'icon': '🔥', 'filter': 'colortemperature=temperature=6500', 'description': 'Warm tones'},
    {'name': 'Cool', 'icon': '❄️', 'filter': 'colortemperature=temperature=9000', 'description': 'Cool tones'},
    {'name': 'Dramatic', 'icon': '🎭', 'filter': 'eq=contrast=1.3:brightness=0.05', 'description': 'High contrast'},
  ];
  
  // Music Categories
  final List<String> _musicCategories = ['All', 'English', 'Urdu', 'Pashto', 'Naat', 'Instrumental'];
  
  // Categorized Music Library - Best songs for video memories
  final List<Map<String, dynamic>> _songs = [
    {'name': 'No Music', 'icon': '🔇', 'asset': null, 'category': 'All'},
    
    // 🎵 ENGLISH - Emotional & Trending
    {'name': 'Perfect Memories', 'icon': '💫', 'asset': 'assets/audio/song1.mp3', 'category': 'English'},
    {'name': 'See You Again', 'icon': '🌟', 'asset': 'assets/audio/song2.mp3', 'category': 'English'},
    {'name': 'Photograph', 'icon': '📸', 'asset': 'assets/audio/song3.mp3', 'category': 'English'},
    {'name': 'Memories (Maroon 5)', 'icon': '🎶', 'asset': 'assets/audio/song4.mp3', 'category': 'English'},
    {'name': 'A Thousand Years', 'icon': '💕', 'asset': 'assets/audio/song5.mp3', 'category': 'English'},
    
    // 🇵🇰 URDU - Pakistani Hits
    {'name': 'Tera Woh Pyar', 'icon': '❤️', 'asset': 'assets/audio/song1.mp3', 'category': 'Urdu'},
    {'name': 'Tu Jo Mila', 'icon': '🌹', 'asset': 'assets/audio/song2.mp3', 'category': 'Urdu'},
    {'name': 'Mann Mayal', 'icon': '💖', 'asset': 'assets/audio/song3.mp3', 'category': 'Urdu'},
    {'name': 'Aaj Din Chadheya', 'icon': '🌸', 'asset': 'assets/audio/song4.mp3', 'category': 'Urdu'},
    {'name': 'Tum Ho', 'icon': '💗', 'asset': 'assets/audio/song5.mp3', 'category': 'Urdu'},
    
    // 🏔️ PASHTO - Traditional & Modern
    {'name': 'Zama Arman', 'icon': '🏔️', 'asset': 'assets/audio/song1.mp3', 'category': 'Pashto'},
    {'name': 'Da Zra Nara', 'icon': '💚', 'asset': 'assets/audio/song2.mp3', 'category': 'Pashto'},
    {'name': 'Attan Beat', 'icon': '🎭', 'asset': 'assets/audio/song3.mp3', 'category': 'Pashto'},
    {'name': 'Meena Zorawara', 'icon': '🌺', 'asset': 'assets/audio/song4.mp3', 'category': 'Pashto'},
    {'name': 'Rabab Melody', 'icon': '🎸', 'asset': 'assets/audio/song5.mp3', 'category': 'Pashto'},
    
    // 🕌 NAAT - Islamic Nasheeds
    {'name': 'Hasbi Rabbi', 'icon': '🕌', 'asset': 'assets/audio/song1.mp3', 'category': 'Naat'},
    {'name': 'Ya Nabi Salam', 'icon': '☪️', 'asset': 'assets/audio/song2.mp3', 'category': 'Naat'},
    {'name': 'Maula Ya Salli', 'icon': '🌙', 'asset': 'assets/audio/song3.mp3', 'category': 'Naat'},
    {'name': 'Tala Al Badru', 'icon': '✨', 'asset': 'assets/audio/song4.mp3', 'category': 'Naat'},
    {'name': 'Allah Hu', 'icon': '🤲', 'asset': 'assets/audio/song5.mp3', 'category': 'Naat'},
    
    // 🎹 INSTRUMENTAL - No Vocals
    {'name': 'Cinematic Epic', 'icon': '🎬', 'asset': 'assets/audio/song1.mp3', 'category': 'Instrumental'},
    {'name': 'Piano Dreams', 'icon': '🎹', 'asset': 'assets/audio/song2.mp3', 'category': 'Instrumental'},
    {'name': 'Violin Romance', 'icon': '🎻', 'asset': 'assets/audio/song3.mp3', 'category': 'Instrumental'},
    {'name': 'Emotional Strings', 'icon': '🎼', 'asset': 'assets/audio/song4.mp3', 'category': 'Instrumental'},
    {'name': 'Peaceful Guitar', 'icon': '🎸', 'asset': 'assets/audio/song5.mp3', 'category': 'Instrumental'},
  ];
  
  // Get filtered songs by category
  List<Map<String, dynamic>> get _filteredSongs {
    if (_selectedMusicCategory == 'All') return _songs;
    return _songs.where((s) => s['category'] == 'All' || s['category'] == _selectedMusicCategory).toList();
  }

  final List<String> _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  final Map<int, Map<String, dynamic>> _monthThemes = {
    1: {'emoji': '❄️', 'gradient': [Color(0xFF667eea), Color(0xFF764ba2)]},
    2: {'emoji': '💕', 'gradient': [Color(0xFFf093fb), Color(0xFFf5576c)]},
    3: {'emoji': '🌸', 'gradient': [Color(0xFF4facfe), Color(0xFF00f2fe)]},
    4: {'emoji': '🌧️', 'gradient': [Color(0xFF43e97b), Color(0xFF38f9d7)]},
    5: {'emoji': '🌻', 'gradient': [Color(0xFFfa709a), Color(0xFFfee140)]},
    6: {'emoji': '☀️', 'gradient': [Color(0xFFf7971e), Color(0xFFffd200)]},
    7: {'emoji': '🏖️', 'gradient': [Color(0xFF11998e), Color(0xFF38ef7d)]},
    8: {'emoji': '🌴', 'gradient': [Color(0xFF00c6ff), Color(0xFF0072ff)]},
    9: {'emoji': '🍂', 'gradient': [Color(0xFFf2994a), Color(0xFFf2c94c)]},
    10: {'emoji': '🎃', 'gradient': [Color(0xFFeb3349), Color(0xFFf45c43)]},
    11: {'emoji': '🍁', 'gradient': [Color(0xFFDA22FF), Color(0xFF9733EE)]},
    12: {'emoji': '🎄', 'gradient': [Color(0xFF1a2a6c), Color(0xFFb21f1f)]},
  };

  @override
  void initState() {
    super.initState();
    _fadeController = AnimationController(duration: const Duration(milliseconds: 1200), vsync: this);
    _zoomController = AnimationController(duration: const Duration(seconds: 6), vsync: this);
    
    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOutCubic),
    );
    _zoomAnimation = Tween<double>(begin: 1.0, end: 1.2).animate(
      CurvedAnimation(parent: _zoomController, curve: Curves.easeInOutQuad),
    );
    
    // Cinematic Animation Controllers - ENHANCED Premium Effects
    _cinematicZoomController = AnimationController(
      duration: const Duration(seconds: 10),
      vsync: this,
    )..repeat(reverse: true);
    
    _vignetteController = AnimationController(
      duration: const Duration(seconds: 5),
      vsync: this,
    )..repeat(reverse: true);
    
    _gradientController = AnimationController(
      duration: const Duration(seconds: 8),
      vsync: this,
    )..repeat(reverse: true);
    
    _uiSlideController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    
    // Cinematic Zoom - DRAMATIC breathing zoom effect (1.0 -> 1.08)
    _cinematicZoomAnimation = Tween<double>(begin: 1.0, end: 1.08).animate(
      CurvedAnimation(parent: _cinematicZoomController, curve: Curves.easeInOutSine),
    );
    
    // Vignette breathing effect - MORE VISIBLE
    _vignetteAnimation = Tween<double>(begin: 0.4, end: 0.7).animate(
      CurvedAnimation(parent: _vignetteController, curve: Curves.easeInOutSine),
    );
    
    // Gradient movement animation - SMOOTH
    _gradientAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _gradientController, curve: Curves.easeInOutSine),
    );
    
    // UI slide animation - BOUNCE
    _uiSlideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.5),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _uiSlideController, curve: Curves.elasticOut));
    
    _initAutoStylePrefs();
    _loadPhotos();
  }
  
  // Initialize Auto Style Preferences from Hive
  Future<void> _initAutoStylePrefs() async {
    try {
      _prefsBox = await Hive.openBox('video_style_prefs');
      
      // Load saved preferences - handle dynamic key types from Hive
      _autoStyleEnabled = _prefsBox?.get('autoStyleEnabled', defaultValue: false) ?? false;
      
      // Convert Hive dynamic maps to proper int,int maps
      final rawStyleUsage = _prefsBox?.get('styleUsage');
      final rawAnimUsage = _prefsBox?.get('animationUsage');
      final rawMusicUsage = _prefsBox?.get('musicUsage');
      
      if (rawStyleUsage != null && rawStyleUsage is Map) {
        _styleUsageCount = Map<int, int>.fromEntries(
          rawStyleUsage.entries.map((e) => MapEntry(int.parse(e.key.toString()), e.value as int))
        );
      }
      if (rawAnimUsage != null && rawAnimUsage is Map) {
        _animationUsageCount = Map<int, int>.fromEntries(
          rawAnimUsage.entries.map((e) => MapEntry(int.parse(e.key.toString()), e.value as int))
        );
      }
      if (rawMusicUsage != null && rawMusicUsage is Map) {
        _musicUsageCount = Map<int, int>.fromEntries(
          rawMusicUsage.entries.map((e) => MapEntry(int.parse(e.key.toString()), e.value as int))
        );
      }
      
      // Load last selected style/animation directly
      final lastStyle = _prefsBox?.get('lastStyleIndex');
      final lastAnim = _prefsBox?.get('lastAnimationIndex');
      final lastMusic = _prefsBox?.get('lastMusicIndex');
      
      if (lastStyle != null && lastStyle is int && lastStyle < _videoStyles.length) {
        _selectedStyleIndex = lastStyle;
      }
      if (lastAnim != null && lastAnim is int && lastAnim < _videoAnimations.length) {
        _selectedAnimationIndex = lastAnim;
      }
      if (lastMusic != null && lastMusic is int && lastMusic < _songs.length) {
        _selectedSongIndex = lastMusic;
      }
      
      // Auto-apply favorite settings if enabled
      if (_autoStyleEnabled) {
        _applyFavoriteStyle();
      }
      
      debugPrint('🎨 Loaded Prefs: Style=$_selectedStyleIndex (${_videoStyles[_selectedStyleIndex]['name']}), Anim=$_selectedAnimationIndex, Music=$_selectedSongIndex');
      
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint('Error loading style prefs: $e');
    }
  }
  
  // Apply user's favorite (most used) style automatically
  void _applyFavoriteStyle() {
    // Find most used style
    if (_styleUsageCount.isNotEmpty) {
      final favoriteStyle = _styleUsageCount.entries
          .reduce((a, b) => a.value > b.value ? a : b).key;
      if (favoriteStyle < _videoStyles.length) {
        _selectedStyleIndex = favoriteStyle;
      }
    }
    
    // Find most used animation
    if (_animationUsageCount.isNotEmpty) {
      final favoriteAnim = _animationUsageCount.entries
          .reduce((a, b) => a.value > b.value ? a : b).key;
      if (favoriteAnim < _videoAnimations.length) {
        _selectedAnimationIndex = favoriteAnim;
      }
    }
    
    // Find most used music
    if (_musicUsageCount.isNotEmpty) {
      final favoriteMusic = _musicUsageCount.entries
          .reduce((a, b) => a.value > b.value ? a : b).key;
      if (favoriteMusic < _songs.length) {
        _selectedSongIndex = favoriteMusic;
      }
    }
    
    debugPrint('🎨 Auto Style Applied: Style=${_videoStyles[_selectedStyleIndex]['name']}, Animation=${_videoAnimations[_selectedAnimationIndex]['name']}, Music=${_songs[_selectedSongIndex]['name']}');
  }
  
  // Track style usage when user selects
  void _trackStyleUsage(int styleIndex) {
    _styleUsageCount[styleIndex] = (_styleUsageCount[styleIndex] ?? 0) + 1;
    // Save both usage count and last selected
    _prefsBox?.put('styleUsage', _styleUsageCount.map((k, v) => MapEntry(k.toString(), v)));
    _prefsBox?.put('lastStyleIndex', styleIndex);
    debugPrint('📊 Style Tracked: $styleIndex (${_videoStyles[styleIndex]['name']}) - Count: ${_styleUsageCount[styleIndex]}');
  }
  
  // Track animation usage when user selects
  void _trackAnimationUsage(int animIndex) {
    _animationUsageCount[animIndex] = (_animationUsageCount[animIndex] ?? 0) + 1;
    _prefsBox?.put('animationUsage', _animationUsageCount.map((k, v) => MapEntry(k.toString(), v)));
    _prefsBox?.put('lastAnimationIndex', animIndex);
    debugPrint('📊 Animation Tracked: $animIndex (${_videoAnimations[animIndex]['name']}) - Count: ${_animationUsageCount[animIndex]}');
  }
  
  // Track music usage when user selects
  void _trackMusicUsage(int musicIndex) {
    _musicUsageCount[musicIndex] = (_musicUsageCount[musicIndex] ?? 0) + 1;
    _prefsBox?.put('musicUsage', _musicUsageCount.map((k, v) => MapEntry(k.toString(), v)));
    _prefsBox?.put('lastMusicIndex', musicIndex);
    debugPrint('📊 Music Tracked: $musicIndex (${_songs[musicIndex]['name']}) - Count: ${_musicUsageCount[musicIndex]}');
  }
  
  // Toggle Auto Style feature
  void _toggleAutoStyle() {
    setState(() {
      _autoStyleEnabled = !_autoStyleEnabled;
      _prefsBox?.put('autoStyleEnabled', _autoStyleEnabled);
      
      if (_autoStyleEnabled) {
        _applyFavoriteStyle();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [
              const Icon(Icons.auto_fix_high, color: Colors.white),
              const SizedBox(width: 12),
              Expanded(child: Text('✨ Auto Style ON - Applied your favorites!')),
            ]),
            backgroundColor: const Color(0xFF9C27B0),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Auto Style disabled'),
            backgroundColor: Colors.grey[700],
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    });
  }
  
  // Show Auto Style settings dialog
  void _showAutoStyleSettings() {
    final mostUsedStyle = _styleUsageCount.isNotEmpty 
        ? _videoStyles[_styleUsageCount.entries.reduce((a, b) => a.value > b.value ? a : b).key]['name']
        : 'None yet';
    final mostUsedAnim = _animationUsageCount.isNotEmpty 
        ? _videoAnimations[_animationUsageCount.entries.reduce((a, b) => a.value > b.value ? a : b).key]['name']
        : 'None yet';
    final mostUsedMusic = _musicUsageCount.isNotEmpty 
        ? _songs[_musicUsageCount.entries.reduce((a, b) => a.value > b.value ? a : b).key]['name']
        : 'None yet';
    
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          height: MediaQuery.of(context).size.height * 0.55,
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFF1a1a2e), Color(0xFF16213e)]),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('🪄 Auto Style Settings', 
                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Switch(
                    value: _autoStyleEnabled,
                    onChanged: (v) {
                      _toggleAutoStyle();
                      setModalState(() {});
                    },
                    activeColor: const Color(0xFF9C27B0),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _autoStyleEnabled 
                    ? '✅ Auto-applying your favorite settings' 
                    : 'Enable to auto-apply your most used styles',
                style: const TextStyle(color: Colors.white54, fontSize: 14),
              ),
              const SizedBox(height: 24),
              
              // Your Favorites Section
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: [const Color(0xFF9C27B0).withOpacity(0.3), const Color(0xFFE91E63).withOpacity(0.3)],
                  ),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: const Color(0xFF9C27B0).withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Row(
                      children: [
                        Icon(Icons.favorite, color: Color(0xFFE91E63), size: 20),
                        SizedBox(width: 8),
                        Text('Your Favorites', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)),
                      ],
                    ),
                    const SizedBox(height: 16),
                    _buildFavoriteRow('🎨 Style', mostUsedStyle),
                    const SizedBox(height: 8),
                    _buildFavoriteRow('✨ Animation', mostUsedAnim),
                    const SizedBox(height: 8),
                    _buildFavoriteRow('🎵 Music', mostUsedMusic),
                  ],
                ),
              ),
              
              const SizedBox(height: 20),
              
              // Quick Apply Buttons
              const Text('Quick Apply:', style: TextStyle(color: Colors.white70, fontSize: 14)),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildQuickApplyButton('🎬 Cinematic', () {
                      setState(() {
                        _selectedStyleIndex = 0; // Cinematic (clean)
                        _selectedAnimationIndex = 3; // Cinematic fade
                      });
                      _prefsBox?.put('lastStyleIndex', 0);
                      _prefsBox?.put('lastAnimationIndex', 3);
                      Navigator.pop(context);
                      _showAppliedSnackbar('Cinematic Style Applied!');
                    }),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildQuickApplyButton('🪞 Mirror', () {
                      setState(() {
                        _selectedStyleIndex = 1; // Mirror (hflip)
                        _selectedAnimationIndex = 3; // Cinematic
                      });
                      _prefsBox?.put('lastStyleIndex', 1);
                      _prefsBox?.put('lastAnimationIndex', 3);
                      Navigator.pop(context);
                      _showAppliedSnackbar('Mirror Style Applied!');
                    }),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: _buildQuickApplyButton('🔄 Flip', () {
                      setState(() {
                        _selectedStyleIndex = 2; // Flip (vflip)
                        _selectedAnimationIndex = 3; // Cinematic
                      });
                      _prefsBox?.put('lastStyleIndex', 2);
                      _prefsBox?.put('lastAnimationIndex', 3);
                      Navigator.pop(context);
                      _showAppliedSnackbar('Flip Style Applied!');
                    }),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildQuickApplyButton('🎞️ Negative', () {
                      setState(() {
                        _selectedStyleIndex = 3; // Negative (negate)
                        _selectedAnimationIndex = 3; // Cinematic
                      });
                      _prefsBox?.put('lastStyleIndex', 3);
                      _prefsBox?.put('lastAnimationIndex', 3);
                      Navigator.pop(context);
                      _showAppliedSnackbar('Negative Style Applied!');
                    }),
                  ),
                ],
              ),
              
              const Spacer(),
              
              // Reset Button
              Center(
                child: TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _styleUsageCount.clear();
                      _animationUsageCount.clear();
                      _musicUsageCount.clear();
                      _selectedStyleIndex = 0;
                      _selectedAnimationIndex = 0;
                      _selectedSongIndex = 0;
                      _prefsBox?.put('styleUsage', {});
                      _prefsBox?.put('animationUsage', {});
                      _prefsBox?.put('musicUsage', {});
                      _prefsBox?.put('lastStyleIndex', 0);
                      _prefsBox?.put('lastAnimationIndex', 0);
                      _prefsBox?.put('lastMusicIndex', 0);
                    });
                    setModalState(() {});
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Preferences reset'), backgroundColor: Colors.orange),
                    );
                  },
                  icon: const Icon(Icons.refresh, color: Colors.white54, size: 18),
                  label: const Text('Reset Preferences', style: TextStyle(color: Colors.white54)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildFavoriteRow(String label, String value) {
    return Row(
      children: [
        Text(label, style: const TextStyle(color: Colors.white70, fontSize: 14)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.3),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Text(value, style: const TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold)),
        ),
      ],
    );
  }
  
  Widget _buildQuickApplyButton(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.white.withOpacity(0.3), Colors.white.withOpacity(0.3)],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: Colors.white24),
        ),
        child: Center(
          child: Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }
  
  void _showAppliedSnackbar(String styleName) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(children: [
          const Icon(Icons.check_circle, color: Colors.white),
          const SizedBox(width: 12),
          Text('$styleName applied! 🎬'),
        ]),
        backgroundColor: const Color(0xFF9C27B0),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  // Cinematic Effects Settings Dialog - User Controllable
  void _showCinematicSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          height: MediaQuery.of(context).size.height * 0.6,
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFF1a1a2e), Color(0xFF16213e)]),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Row(
                children: [
                  const Text('🎬 Cinematic Effects', 
                    style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                  const Spacer(),
                  Switch(
                    value: _cinematicEffectsEnabled,
                    onChanged: (v) {
                      setState(() => _cinematicEffectsEnabled = v);
                      setModalState(() {});
                    },
                    activeColor: const Color(0xFFFFD700),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                _cinematicEffectsEnabled 
                    ? '✨ Premium visual effects active' 
                    : 'Enable for cinematic experience',
                style: const TextStyle(color: Colors.white54, fontSize: 14),
              ),
              const SizedBox(height: 24),
              
              // Intensity Slider
              const Text('Animation Intensity', style: TextStyle(color: Colors.white70, fontSize: 14)),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Text('Subtle', style: TextStyle(color: Colors.white54, fontSize: 12)),
                  Expanded(
                    child: Slider(
                      value: _animationIntensity,
                      onChanged: (v) {
                        setState(() => _animationIntensity = v);
                        setModalState(() {});
                      },
                      activeColor: const Color(0xFFFFD700),
                      inactiveColor: Colors.white24,
                    ),
                  ),
                  const Text('Strong', style: TextStyle(color: Colors.white54, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 16),
              
              // Individual Effect Toggles
              _buildEffectToggle(
                'Vignette Effect',
                '🌑 Dark edge breathing',
                _vignetteEnabled,
                (v) {
                  setState(() => _vignetteEnabled = v);
                  setModalState(() {});
                },
              ),
              const SizedBox(height: 12),
              _buildEffectToggle(
                'Gradient Motion',
                '🌊 Flowing gradient animation',
                _gradientMotionEnabled,
                (v) {
                  setState(() => _gradientMotionEnabled = v);
                  setModalState(() {});
                },
              ),
              const SizedBox(height: 12),
              _buildEffectToggle(
                'UI Animations',
                '✨ Smooth text & button animations',
                _uiAnimationsEnabled,
                (v) {
                  setState(() => _uiAnimationsEnabled = v);
                  setModalState(() {});
                },
              ),
              
              const Spacer(),
              
              // Preset Buttons
              Row(
                children: [
                  Expanded(
                    child: _buildPresetButton('🎥 Cinematic', () {
                      setState(() {
                        _cinematicEffectsEnabled = true;
                        _animationIntensity = 0.8;
                        _vignetteEnabled = true;
                        _gradientMotionEnabled = true;
                      });
                      setModalState(() {});
                    }),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: _buildPresetButton('⚡ Minimal', () {
                      setState(() {
                        _cinematicEffectsEnabled = true;
                        _animationIntensity = 0.3;
                        _vignetteEnabled = false;
                        _gradientMotionEnabled = true;
                      });
                      setModalState(() {});
                    }),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildEffectToggle(String title, String subtitle, bool value, Function(bool) onChanged) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: value ? const Color(0xFFFFD700).withOpacity(0.3) : Colors.white.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: value ? const Color(0xFFFFD700).withOpacity(0.3) : Colors.transparent),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(color: value ? const Color(0xFFFFD700) : Colors.white, fontWeight: FontWeight.w600)),
                Text(subtitle, style: const TextStyle(color: Colors.white54, fontSize: 12)),
              ],
            ),
          ),
          Switch(
            value: value,
            onChanged: onChanged,
            activeColor: const Color(0xFFFFD700),
          ),
        ],
      ),
    );
  }

  Widget _buildPresetButton(String label, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 14),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [const Color(0xFFFFD700).withOpacity(0.3), const Color(0xFFFFA500).withOpacity(0.3)],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFFFD700).withOpacity(0.3)),
        ),
        child: Center(
          child: Text(label, style: const TextStyle(color: Color(0xFFFFD700), fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _slideTimer?.cancel();
    _fadeController.dispose();
    _zoomController.dispose();
    _cinematicZoomController.dispose();
    _vignetteController.dispose();
    _gradientController.dispose();
    _uiSlideController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }
  
  // Play selected music
  Future<void> _playMusic() async {
    if (_selectedSongIndex == 0 || _songs[_selectedSongIndex]['asset'] == null) {
      await _audioPlayer.stop();
      setState(() => _isMusicPlaying = false);
      return;
    }
    
    try {
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.play(AssetSource(_songs[_selectedSongIndex]['asset'].replaceFirst('assets/', '')));
      setState(() => _isMusicPlaying = true);
    } catch (e) {
      debugPrint('Error playing music: $e');
    }
  }
  
  // Stop music
  Future<void> _stopMusic() async {
    await _audioPlayer.stop();
    setState(() => _isMusicPlaying = false);
  }
  
  // Show animation selector dialog
  void _showAnimationSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.5,
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [Color(0xFF1a1a2e), Color(0xFF16213e)]),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('✨ Fade Transitions', 
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Choose fade effect for video', 
              style: TextStyle(color: Colors.white54, fontSize: 14)),
            const SizedBox(height: 20),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 1.8,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: _videoAnimations.length,
                itemBuilder: (context, index) {
                  final anim = _videoAnimations[index];
                  final isSelected = _selectedAnimationIndex == index;
                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedAnimationIndex = index);
                      _trackAnimationUsage(index); // Track usage for auto-style
                      Navigator.pop(context);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFF00E5FF).withOpacity(0.3) : Colors.white.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected ? const Color(0xFF00E5FF) : Colors.white24,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(anim['icon'], style: const TextStyle(fontSize: 28)),
                          const SizedBox(height: 4),
                          Text(anim['name'], style: TextStyle(
                            color: isSelected ? const Color(0xFF00E5FF) : Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          )),
                          Text(anim['description'], style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 10,
                          )),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  // Show video style selector dialog
  void _showStyleSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.6,
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [Color(0xFF1a1a2e), Color(0xFF16213e)]),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('🎬 Video Style', 
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Choose a style for your video', 
              style: TextStyle(color: Colors.white54, fontSize: 14)),
            const SizedBox(height: 20),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  childAspectRatio: 1.5,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: _videoStyles.length,
                itemBuilder: (context, index) {
                  final style = _videoStyles[index];
                  final isSelected = _selectedStyleIndex == index;
                  return GestureDetector(
                    onTap: () {
                      setState(() => _selectedStyleIndex = index);
                      _trackStyleUsage(index); // Track usage for auto-style
                      Navigator.pop(context);
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFFFD700).withOpacity(0.3) : Colors.white.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected ? const Color(0xFFFFD700) : Colors.white24,
                          width: 2,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(style['icon'], style: const TextStyle(fontSize: 32)),
                          const SizedBox(height: 8),
                          Text(style['name'], style: TextStyle(
                            color: isSelected ? const Color(0xFFFFD700) : Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          )),
                          Text(style['description'], style: const TextStyle(
                            color: Colors.white54,
                            fontSize: 11,
                          )),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
  
  // Show song selection dialog with categories
  void _showSongSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModalState) => Container(
          height: MediaQuery.of(context).size.height * 0.7,
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            gradient: LinearGradient(colors: [Color(0xFF1a1a2e), Color(0xFF16213e)]),
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('🎵 Background Music', 
                style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
              const SizedBox(height: 16),
              // Category tabs
              SizedBox(
                height: 40,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _musicCategories.length,
                  itemBuilder: (context, index) {
                    final category = _musicCategories[index];
                    final isSelected = _selectedMusicCategory == category;
                    return GestureDetector(
                      onTap: () {
                        setModalState(() => _selectedMusicCategory = category);
                        setState(() {});
                      },
                      child: Container(
                        margin: const EdgeInsets.only(right: 8),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFFFFD700) : Colors.white.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Text(category, style: TextStyle(
                          color: isSelected ? Colors.black : Colors.white,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        )),
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16),
              // Songs list
              Expanded(
                child: ListView.builder(
                  itemCount: _filteredSongs.length,
                  itemBuilder: (context, index) {
                    final song = _filteredSongs[index];
                    final globalIndex = _songs.indexOf(song);
                    final isSelected = _selectedSongIndex == globalIndex;
                    return GestureDetector(
                      onTap: () {
                        setState(() => _selectedSongIndex = globalIndex);
                        _trackMusicUsage(globalIndex); // Track usage for auto-style
                        if (_isPlaying) _playMusic();
                        Navigator.pop(context);
                      },
                      child: Container(
                        margin: const EdgeInsets.only(bottom: 12),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: isSelected ? const Color(0xFFFFD700).withOpacity(0.3) : Colors.white.withOpacity(0.3),
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(
                            color: isSelected ? const Color(0xFFFFD700) : Colors.transparent,
                            width: 2,
                          ),
                        ),
                        child: Row(
                          children: [
                            Text(song['icon'], style: const TextStyle(fontSize: 28)),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(song['name'], style: TextStyle(
                                    color: isSelected ? const Color(0xFFFFD700) : Colors.white,
                                    fontSize: 16,
                                    fontWeight: FontWeight.bold,
                                  )),
                                  if (song['category'] != 'All')
                                    Text(song['category'], style: const TextStyle(
                                      color: Colors.white54,
                                      fontSize: 12,
                                    )),
                                ],
                              ),
                            ),
                            if (isSelected)
                              const Icon(Icons.check_circle, color: Color(0xFFFFD700)),
                          ],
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
    );
  }
  
  // Generate and save current month's FULL HD video to gallery
  Future<void> _saveCurrentMonthVideo() async {
    if (_currentMonthPhotos.isEmpty || !mounted) return;
    
    // Show style confirmation dialog first
    final confirmed = await _showStyleConfirmationDialog();
    if (!confirmed) return;
    
    if (mounted) setState(() => _isSaving = true);
    final wasPlaying = _isPlaying;
    if (_isPlaying) _togglePlayPause();
    
    // Show progress dialog
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => _VideoGenerationDialog(key: _dialogKey),
      );
    }
    
    try {
      final tempDir = await getTemporaryDirectory();
      final framesDir = Directory('${tempDir.path}/video_frames');
      
      if (await framesDir.exists()) {
        await framesDir.delete(recursive: true);
      }
      await framesDir.create(recursive: true);
      
      final monthName = _months[_currentMonthIndex];
      final photos = _currentMonthPhotos;
      
      _updateDialogProgress('Preparing $monthName...', 0.05);
      
      // Process photos sequentially for Full HD quality
      for (int i = 0; i < photos.length; i++) {
        if (!mounted) return;
        await _processFrameFullHD(photos[i], framesDir.path, i);
        _updateDialogProgress(
          'Processing ${i + 1}/${photos.length}',
          0.05 + (0.45 * (i + 1) / photos.length),
        );
      }
      
      if (!mounted) return;
      _updateDialogProgress('Creating video...', 0.6);
      
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final outputPath = '${tempDir.path}/${monthName}_${AppConstants.reviewYear}_$timestamp.mp4';
      
      // Copy music to temp if selected
      String? musicPath;
      if (_selectedSongIndex > 0 && _songs[_selectedSongIndex]['asset'] != null) {
        _updateDialogProgress('Adding music...', 0.65);
        musicPath = await _copyAudioToTemp(_songs[_selectedSongIndex]['asset']);
      }
      
      // Build FFmpeg command with style, animation, and music
      final ffmpegCommand = _buildFFmpegCommandWithMusic(framesDir.path, photos.length, outputPath, musicPath);
      
      debugPrint('🎬 FFMPEG COMMAND: $ffmpegCommand');
      debugPrint('🎨 Selected Style: ${_videoStyles[_selectedStyleIndex]['name']} - Filter: ${_videoStyles[_selectedStyleIndex]['filter']}');
      debugPrint('✨ Selected Animation: ${_videoAnimations[_selectedAnimationIndex]['name']}');
      
      _updateDialogProgress('Encoding video...', 0.75);
      
      // Use executeWithArguments to avoid quoting/parsing issues
      final args = _buildFFmpegArguments(framesDir.path, outputPath, musicPath);
      debugPrint('🎬 Executing with args: $args');
      final session = await FFmpegKit.executeWithArguments(args);
      final returnCode = await session.getReturnCode();
      final logs = await session.getAllLogsAsString();
      debugPrint('📋 FFMPEG LOGS: $logs');
      
      if (ReturnCode.isSuccess(returnCode)) {
        _updateDialogProgress('Saving to gallery...', 0.95);
        await Gal.putVideo(outputPath, album: '${AppConstants.reviewYear} Memories');
        
        await framesDir.delete(recursive: true);
        await File(outputPath).delete();
        
        if (mounted) {
          Navigator.of(context).pop();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Row(children: [
                const Icon(Icons.check_circle, color: Colors.white),
                const SizedBox(width: 12),
                Text('$monthName Full HD video saved! 🎬'),
              ]),
              backgroundColor: const Color(0xFF4CAF50),
              behavior: SnackBarBehavior.floating,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
          );
        }
      } else {
        throw Exception('Video creation failed');
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
        if (wasPlaying) _togglePlayPause();
      }
    }
  }
  
  // Process single frame in Full HD quality - maximum quality
  Future<void> _processFrameFullHD(AssetEntity asset, String dirPath, int index) async {
    final data = await asset.thumbnailDataWithSize(
      const ThumbnailSize(1920, 1080),
      quality: 100,
    );
    if (data != null) {
      final framePath = '$dirPath/frame_${index.toString().padLeft(5, '0')}.jpg';
      await File(framePath).writeAsBytes(data);
    }
  }
  
  // Copy audio asset to temp file for FFmpeg
  Future<String?> _copyAudioToTemp(String assetPath) async {
    try {
      final byteData = await rootBundle.load(assetPath);
      final tempDir = await getTemporaryDirectory();
      final tempFile = File('${tempDir.path}/temp_music.mp3');
      await tempFile.writeAsBytes(byteData.buffer.asUint8List());
      return tempFile.path;
    } catch (e) {
      debugPrint('Error copying audio: $e');
      return null;
    }
  }
  
  // Show style confirmation dialog before saving video
  Future<bool> _showStyleConfirmationDialog() async {
    final styleName = _videoStyles[_selectedStyleIndex]['name'];
    final animName = _videoAnimations[_selectedAnimationIndex]['name'];
    final musicName = _songs[_selectedSongIndex]['name'];
    
    return await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: const Color(0xFF1a1a2e),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('🎬 Create Video', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Video will be created with:', style: TextStyle(color: Colors.white70)),
            const SizedBox(height: 16),
            _buildConfirmRow('🎨 Style', styleName, _selectedStyleIndex > 0),
            const SizedBox(height: 8),
            _buildConfirmRow('✨ Animation', animName, _selectedAnimationIndex > 0),
            const SizedBox(height: 8),
            _buildConfirmRow('🎵 Music', musicName, _selectedSongIndex > 0),
            const SizedBox(height: 16),
            if (_selectedStyleIndex == 0 && _selectedAnimationIndex == 0)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.orange.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: Colors.orange),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.warning, color: Colors.orange, size: 20),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'No style/animation selected! Video will be plain.',
                        style: TextStyle(color: Colors.orange, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel', style: TextStyle(color: Colors.white54)),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(context, false);
              _showStyleSelector();
            },
            child: const Text('Change Style', style: TextStyle(color: Color(0xFFFFD700))),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF4CAF50),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: const Text('Create Video', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    ) ?? false;
  }
  
  Widget _buildConfirmRow(String label, String value, bool isActive) {
    return Row(
      children: [
        Text(label, style: const TextStyle(color: Colors.white70)),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: isActive ? const Color(0xFF4CAF50).withOpacity(0.3) : Colors.white.withOpacity(0.3),
            borderRadius: BorderRadius.circular(8),
            border: isActive ? Border.all(color: const Color(0xFF4CAF50)) : null,
          ),
          child: Text(
            value,
            style: TextStyle(
              color: isActive ? const Color(0xFF4CAF50) : Colors.white54,
              fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
            ),
          ),
        ),
      ],
    );
  }
  
  // Build FFmpeg filter chain - SIMPLIFIED for reliability
  String _buildFilterChain() {
    final styleFilter = _videoStyles[_selectedStyleIndex]['filter'] as String;
    final fadeIn = _videoAnimations[_selectedAnimationIndex]['fadeIn'] as double;
    final fadeOut = _videoAnimations[_selectedAnimationIndex]['fadeOut'] as double;
    const photoDuration = 3.0;
    
    // SIMPLE filter chain - just scale, style, and fade
    // Format: scale,pad,setsar[,style][,fade_in][,fade_out]
    String chain = 'scale=1080:1920:force_original_aspect_ratio=decrease,pad=1080:1920:(ow-iw)/2:(oh-ih)/2:black,setsar=1';
    
    // Add style filter if selected (hflip, vflip, negate only)
    if (styleFilter.isNotEmpty) {
      chain = '$chain,$styleFilter';
      debugPrint('✅ Style: $styleFilter');
    }
    
    // Add fade animations
    if (fadeIn > 0) {
      chain = '$chain,fade=t=in:st=0:d=$fadeIn';
    }
    if (fadeOut > 0) {
      final fadeOutStart = photoDuration - fadeOut;
      chain = '$chain,fade=t=out:st=$fadeOutStart:d=$fadeOut';
    }
    
    debugPrint('🎬 Filter: $chain');
    return chain;
  }
  
  // Build FFmpeg command with style and fade animations
  String _buildFFmpegCommand(String framesDir, int photoCount, String outputPath) {
    final filterChain = _buildFilterChain();
    
    debugPrint('🎬 FFmpeg Filter Chain: $filterChain');
    debugPrint('🎨 Style: ${_videoStyles[_selectedStyleIndex]['name']}');
    debugPrint('✨ Animation: ${_videoAnimations[_selectedAnimationIndex]['name']}');
    
    // Use single quotes for filter chain to handle special characters
    return "-y -framerate 1/3 -i '$framesDir/frame_%05d.jpg' "
        "-vf '$filterChain' "
        "-c:v libx264 -r 30 -pix_fmt yuv420p "
        "-preset slow -crf 18 -b:v 8M -movflags +faststart '$outputPath'";
  }
  
  // Build FFmpeg arguments as List
  List<String> _buildFFmpegArguments(String framesDir, String outputPath, String? musicPath) {
    final styleFilter = _videoStyles[_selectedStyleIndex]['filter'] as String;
    final fadeIn = _videoAnimations[_selectedAnimationIndex]['fadeIn'] as double;
    final fadeOut = _videoAnimations[_selectedAnimationIndex]['fadeOut'] as double;
    
    // Build filter parts
    List<String> filterParts = [
      'scale=1080:1920:force_original_aspect_ratio=decrease',
      'pad=1080:1920:(ow-iw)/2:(oh-ih)/2:black',
      'setsar=1',
    ];
    
    // Add style (hflip, vflip, or negate)
    if (styleFilter.isNotEmpty) {
      filterParts.add(styleFilter);
    }
    
    // Add fade
    if (fadeIn > 0) filterParts.add('fade=t=in:st=0:d=$fadeIn');
    if (fadeOut > 0) filterParts.add('fade=t=out:st=${3.0 - fadeOut}:d=$fadeOut');
    
    final filterChain = filterParts.join(',');
    debugPrint('🎬 Filter: $filterChain');
    
    final List<String> args = ['-y', '-framerate', '1/3', '-i', '$framesDir/frame_%05d.jpg'];
    if (musicPath != null) args.addAll(['-i', musicPath]);
    args.addAll(['-vf', filterChain, '-c:v', 'libx264']);
    if (musicPath != null) args.addAll(['-c:a', 'aac', '-shortest']);
    args.addAll(['-r', '30', '-pix_fmt', 'yuv420p', '-preset', 'slow', '-crf', '18', '-b:v', '8M', '-movflags', '+faststart', outputPath]);
    
    return args;
  }
  
  // Build FFmpeg command string (for backward compatibility)
  String _buildFFmpegCommandWithMusic(String framesDir, int photoCount, String outputPath, String? musicPath) {
    final args = _buildFFmpegArguments(framesDir, outputPath, musicPath);
    return args.join(' ');
  }
  
  // Generate and save ALL months as separate Full HD videos
  Future<void> _saveAllMonthsVideos() async {
    if (!mounted) return;
    if (mounted) setState(() => _isSaving = true);
    final wasPlaying = _isPlaying;
    if (_isPlaying) _togglePlayPause();
    
    if (mounted) {
      showDialog(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => _VideoGenerationDialog(key: _dialogKey),
      );
    }
    
    try {
      final tempDir = await getTemporaryDirectory();
      int savedVideos = 0;
      
      for (int m = 0; m < _months.length; m++) {
        if (!mounted) return;
        final monthName = _months[m];
        final photos = _photosByMonth[monthName] ?? [];
        
        if (photos.isEmpty) continue;
        
        _updateDialogProgress('Creating $monthName (${m + 1}/${_months.length})...', (m + 0.5) / _months.length);
        
        final framesDir = Directory('${tempDir.path}/video_frames');
        if (await framesDir.exists()) {
          await framesDir.delete(recursive: true);
        }
        await framesDir.create(recursive: true);
        
        // Process frames sequentially for Full HD quality
        for (int i = 0; i < photos.length; i++) {
          if (!mounted) return;
          await _processFrameFullHD(photos[i], framesDir.path, i);
        }
        
        final timestamp = DateTime.now().millisecondsSinceEpoch;
        final outputPath = '${tempDir.path}/${monthName}_${AppConstants.reviewYear}_$timestamp.mp4';
        
        // Copy music to temp if selected (only once for first month)
        String? musicPath;
        if (m == 0 && _selectedSongIndex > 0 && _songs[_selectedSongIndex]['asset'] != null) {
          musicPath = await _copyAudioToTemp(_songs[_selectedSongIndex]['asset']);
        }
        
        // Build FFmpeg arguments and execute
        final args = _buildFFmpegArguments(framesDir.path, outputPath, musicPath);
        debugPrint('🎬 All Months - Executing with args: $args');
        
        final session = await FFmpegKit.executeWithArguments(args);
        final returnCode = await session.getReturnCode();
        
        if (ReturnCode.isSuccess(returnCode)) {
          await Gal.putVideo(outputPath, album: '${AppConstants.reviewYear} Memories');
          await File(outputPath).delete();
          savedVideos++;
        }
        
        await framesDir.delete(recursive: true);
      }
      
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [
              const Icon(Icons.check_circle, color: Colors.white),
              const SizedBox(width: 12),
              Text('$savedVideos monthly videos saved! 🎬'),
            ]),
            backgroundColor: const Color(0xFF4CAF50),
            behavior: SnackBarBehavior.floating,
            duration: const Duration(seconds: 3),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
        if (wasPlaying) _togglePlayPause();
      }
    }
  }
  
  final GlobalKey<_VideoGenerationDialogState> _dialogKey = GlobalKey();
  
  void _updateDialogProgress(String message, double progress) {
    _dialogKey.currentState?.updateProgress(message, progress);
  }

  Future<void> _loadPhotos() async {
    try {
      final permission = await PhotoManager.requestPermissionExtend();
      if (!permission.isAuth) {
        setState(() => _isLoading = false);
        return;
      }

      final albums = await PhotoManager.getAssetPathList(
        type: RequestType.image,
        filterOption: FilterOptionGroup(
          createTimeCond: DateTimeCond(
            min: AppConstants.reviewYearStart,
            max: AppConstants.reviewYearEnd,
          ),
        ),
      );

      if (albums.isEmpty) {
        setState(() => _isLoading = false);
        return;
      }

      final count = await albums.first.assetCountAsync;
      final allAssets = await albums.first.getAssetListRange(start: 0, end: count);

      Map<String, List<AssetEntity>> byMonth = {};
      Set<String> seenIds = {};

      for (final asset in allAssets) {
        if (seenIds.contains(asset.id)) continue;
        seenIds.add(asset.id);

        final date = asset.createDateTime;
        if (date.year == AppConstants.reviewYear) {
          final key = '${_monthNames[date.month - 1]} ${AppConstants.reviewYear}';
          byMonth.putIfAbsent(key, () => []);
          byMonth[key]!.add(asset);
        }
      }

      // Sort each month's photos by date
      for (final month in byMonth.keys) {
        byMonth[month]!.sort((a, b) => a.createDateTime.compareTo(b.createDateTime));
      }

      // Sort months chronologically
      final sortedMonths = byMonth.keys.toList()
        ..sort((a, b) => _getMonthOrder(a).compareTo(_getMonthOrder(b)));

      setState(() {
        _photosByMonth = byMonth;
        _months = sortedMonths;
        _isLoading = false;
      });

      // Auto-start playing if photos exist
      if (_months.isNotEmpty) {
        _startAutoPlay();
      }
    } catch (e) {
      setState(() => _isLoading = false);
    }
  }

  int _getMonthOrder(String monthKey) {
    for (int i = 0; i < _monthNames.length; i++) {
      if (monthKey.startsWith(_monthNames[i])) return i;
    }
    return 0;
  }

  void _startAutoPlay() {
    if (_months.isEmpty) return;
    
    setState(() {
      _isPlaying = true;
      _currentMonthIndex = 0;
      _currentPhotoIndex = 0;
      _currentMonthPhotos = _photosByMonth[_months[0]] ?? [];
    });
    
    _loadCurrentImage();
    _startSlideshow();
  }

  void _startSlideshow() {
    _slideTimer?.cancel();
    _slideTimer = Timer.periodic(const Duration(seconds: 4), (timer) {
      _nextSlide();
    });
  }

  void _nextSlide() {
    if (_currentMonthPhotos.isEmpty) return;

    setState(() {
      _currentPhotoIndex++;
      
      // Move to next month if we've shown all photos in current month
      if (_currentPhotoIndex >= _currentMonthPhotos.length) {
        _currentPhotoIndex = 0;
        _currentMonthIndex++;
        
        // Loop back to first month if we've shown all months
        if (_currentMonthIndex >= _months.length) {
          _currentMonthIndex = 0;
        }
        
        _currentMonthPhotos = _photosByMonth[_months[_currentMonthIndex]] ?? [];
      }
    });
    
    _loadCurrentImage();
  }

  void _previousSlide() {
    if (_currentMonthPhotos.isEmpty) return;

    setState(() {
      _currentPhotoIndex--;
      
      if (_currentPhotoIndex < 0) {
        _currentMonthIndex--;
        if (_currentMonthIndex < 0) {
          _currentMonthIndex = _months.length - 1;
        }
        _currentMonthPhotos = _photosByMonth[_months[_currentMonthIndex]] ?? [];
        _currentPhotoIndex = _currentMonthPhotos.length - 1;
      }
    });
    
    _loadCurrentImage();
  }

  Future<void> _loadCurrentImage() async {
    if (_currentMonthPhotos.isEmpty || _currentPhotoIndex >= _currentMonthPhotos.length) return;
    
    _fadeController.reset();
    _zoomController.reset();
    
    final asset = _currentMonthPhotos[_currentPhotoIndex];
    final data = await asset.thumbnailDataWithSize(
      const ThumbnailSize(1080, 1920), // HD quality
      quality: 95,
    );
    
    if (mounted) {
      setState(() => _currentImage = data);
      _fadeController.forward();
      _zoomController.forward();
    }
  }

  void _togglePlayPause() {
    setState(() => _isPlaying = !_isPlaying);
    
    if (_isPlaying) {
      _startSlideshow();
      if (_selectedSongIndex > 0) _playMusic();
    } else {
      _slideTimer?.cancel();
      _stopMusic();
    }
  }
  
  // Jump directly to next month (January -> February, etc.)
  void _jumpToNextMonth() {
    if (_months.isEmpty) return;
    
    setState(() {
      _currentMonthIndex = (_currentMonthIndex + 1) % _months.length;
      _currentMonthPhotos = _photosByMonth[_months[_currentMonthIndex]] ?? [];
      _currentPhotoIndex = 0;
    });
    _loadCurrentImage();
    
    // Show feedback
    final monthName = _months[_currentMonthIndex].split(' ')[0];
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('▶ $monthName - ${_currentMonthPhotos.length} memories'),
        backgroundColor: const Color(0xFF667eea),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
  
  // Jump directly to previous month
  void _jumpToPreviousMonth() {
    if (_months.isEmpty) return;
    
    setState(() {
      _currentMonthIndex = (_currentMonthIndex - 1 + _months.length) % _months.length;
      _currentMonthPhotos = _photosByMonth[_months[_currentMonthIndex]] ?? [];
      _currentPhotoIndex = 0;
    });
    _loadCurrentImage();
    
    // Show feedback
    final monthName = _months[_currentMonthIndex].split(' ')[0];
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text('◀ $monthName - ${_currentMonthPhotos.length} memories'),
        backgroundColor: const Color(0xFF764ba2),
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 1),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }
  
  // Show month selector dialog to jump to any month
  void _showMonthSelector() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      builder: (context) => Container(
        height: MediaQuery.of(context).size.height * 0.6,
        padding: const EdgeInsets.all(24),
        decoration: const BoxDecoration(
          gradient: LinearGradient(colors: [Color(0xFF1a1a2e), Color(0xFF16213e)]),
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('📅 Jump to Month', 
              style: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            const Text('Select a month to view', 
              style: TextStyle(color: Colors.white54, fontSize: 14)),
            const SizedBox(height: 20),
            Expanded(
              child: GridView.builder(
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  childAspectRatio: 1.2,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemCount: _months.length,
                itemBuilder: (context, index) {
                  final monthKey = _months[index];
                  final monthIndex = _getMonthOrder(monthKey) + 1;
                  final theme = _monthThemes[monthIndex]!;
                  final isSelected = _currentMonthIndex == index;
                  final photoCount = _photosByMonth[monthKey]?.length ?? 0;
                  
                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        _currentMonthIndex = index;
                        _currentMonthPhotos = _photosByMonth[_months[index]] ?? [];
                        _currentPhotoIndex = 0;
                      });
                      _loadCurrentImage();
                      Navigator.pop(context);
                      HapticFeedback.mediumImpact();
                    },
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: isSelected 
                            ? LinearGradient(colors: theme['gradient'] as List<Color>)
                            : null,
                        color: isSelected ? null : Colors.white.withOpacity(0.3),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: isSelected 
                              ? const Color(0xFFFFD700) 
                              : (theme['gradient'] as List<Color>)[0].withOpacity(0.3),
                          width: isSelected ? 2 : 1,
                        ),
                      ),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text(theme['emoji'] as String, style: const TextStyle(fontSize: 24)),
                          const SizedBox(height: 4),
                          Text(
                            monthKey.split(' ')[0],
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 12,
                              fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                            ),
                          ),
                          Text(
                            '$photoCount pics',
                            style: const TextStyle(color: Colors.white54, fontSize: 10),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return _buildLoadingScreen();
    }

    if (_months.isEmpty) {
      return _buildNoPhotosScreen();
    }

    // Start UI slide animation
    if (!_uiSlideController.isAnimating && _uiSlideController.status != AnimationStatus.completed) {
      _uiSlideController.forward();
    }
    
    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // ═══════════════════════════════════════════════════════════════
          // LAYER 1: BASE IMAGE (Stable, no rebuild)
          // ═══════════════════════════════════════════════════════════════
          if (_currentImage != null)
            AnimatedBuilder(
              animation: _zoomAnimation,
              builder: (context, child) {
                return Transform.scale(
                  scale: _zoomAnimation.value,
                  child: FadeTransition(
                    opacity: _fadeAnimation,
                    child: Image.memory(
                      _currentImage!,
                      fit: BoxFit.cover,
                      width: double.infinity,
                      height: double.infinity,
                      gaplessPlayback: true, // Prevent flicker
                    ),
                  ),
                );
              },
            ),
          
          // ═══════════════════════════════════════════════════════════════
          // LAYER 2: CINEMATIC ZOOM OVERLAY (Slow breathing zoom)
          // ═══════════════════════════════════════════════════════════════
          if (_cinematicEffectsEnabled)
            AnimatedBuilder(
              animation: _cinematicZoomAnimation,
              builder: (context, child) {
                final intensity = _animationIntensity;
                final scale = 1.0 + ((_cinematicZoomAnimation.value - 1.0) * intensity);
                return Transform.scale(
                  scale: scale,
                  child: Container(color: Colors.transparent),
                );
              },
            ),
          
          // ═══════════════════════════════════════════════════════════════
          // LAYER 3: STYLE OVERLAY (Gradient + Vignette)
          // ═══════════════════════════════════════════════════════════════
          // Animated Gradient Overlay - ENHANCED FOR WOW
          if (_gradientMotionEnabled)
            AnimatedBuilder(
              animation: _gradientAnimation,
              builder: (context, child) {
                final progress = _gradientAnimation.value;
                final monthIndex = _months.isNotEmpty ? _getMonthOrder(_months[_currentMonthIndex]) + 1 : 1;
                final themeColors = _monthThemes[monthIndex]!['gradient'] as List<Color>;
                return Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        themeColors[0].withOpacity(0.15 + (progress * 0.1 * _animationIntensity)),
                        Colors.transparent,
                        Colors.transparent,
                        themeColors[1].withOpacity(0.3 + (progress * 0.2 * _animationIntensity)),
                        Colors.black.withOpacity(0.5 + (progress * 0.2 * _animationIntensity)),
                      ],
                      stops: [0.0, 0.2 + (progress * 0.05), 0.5 + (progress * 0.05), 0.8, 1.0],
                    ),
                  ),
                );
              },
            )
          else
            Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [
                    Colors.black.withOpacity(0.3),
                    Colors.transparent,
                    Colors.transparent,
                    Colors.black.withOpacity(0.3),
                  ],
                  stops: const [0.0, 0.2, 0.6, 1.0],
                ),
              ),
            ),
          
          // ═══════════════════════════════════════════════════════════════
          // LAYER 4: ANIMATED VIGNETTE OVERLAY
          // ═══════════════════════════════════════════════════════════════
          if (_vignetteEnabled)
            AnimatedBuilder(
              animation: _vignetteAnimation,
              builder: (context, child) {
                return Container(
                  decoration: BoxDecoration(
                    gradient: RadialGradient(
                      center: Alignment.center,
                      radius: 1.2,
                      colors: [
                        Colors.transparent,
                        Colors.black.withOpacity(_vignetteAnimation.value * _animationIntensity),
                      ],
                      stops: const [0.5, 1.0],
                    ),
                  ),
                );
              },
            ),
          
          // ═══════════════════════════════════════════════════════════════
          // LAYER 5: FOREGROUND UI - APP BAR
          // ═══════════════════════════════════════════════════════════════
          // Top App Bar with Back Button
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Row(
                  children: [
                    // Back Button - Top Left Corner (Working)
                    Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () {
                          HapticFeedback.lightImpact();
                          Navigator.of(context).pop();
                        },
                        borderRadius: BorderRadius.circular(22),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.6),
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white30, width: 1),
                          ),
                          child: const Icon(Icons.arrow_back_ios_new, color: Colors.white, size: 18),
                        ),
                      ),
                    ),
                    const Spacer(),
                    // Month Badge - Shows current position
                    _buildMonthBadge(),
                  ],
                ),
              ),
            ),
          ),
          
          // Right Side - Next Month Button (Positioned on right edge)
          Positioned(
            right: 12,
            top: MediaQuery.of(context).size.height * 0.45,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  HapticFeedback.mediumImpact();
                  _jumpToNextMonth();
                },
                onLongPress: _showMonthSelector,
                borderRadius: BorderRadius.circular(30),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                    ),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: const Color(0xFF667eea).withOpacity(0.5),
                        blurRadius: 12,
                        spreadRadius: 2,
                      ),
                    ],
                  ),
                  child: const Icon(Icons.skip_next_rounded, color: Colors.white, size: 28),
                ),
              ),
            ),
          ),
          
          // Left Side - Previous Month Button
          Positioned(
            left: 12,
            top: MediaQuery.of(context).size.height * 0.45,
            child: Material(
              color: Colors.transparent,
              child: InkWell(
                onTap: () {
                  HapticFeedback.mediumImpact();
                  _jumpToPreviousMonth();
                },
                borderRadius: BorderRadius.circular(30),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(
                    color: Colors.black.withOpacity(0.5),
                    shape: BoxShape.circle,
                    border: Border.all(color: Colors.white24, width: 1),
                  ),
                  child: const Icon(Icons.skip_previous_rounded, color: Colors.white, size: 28),
                ),
              ),
            ),
          ),
          
          // Bottom Controls & Info
          Positioned(
            left: 0,
            right: 0,
            bottom: 0,
            child: SafeArea(
              child: Column(
                children: [
                  // Month Title
                  _buildMonthTitle(),
                  const SizedBox(height: 16),
                  
                  // Progress Indicator
                  _buildProgressIndicator(),
                  const SizedBox(height: 12),
                  
                  // Current Style/Animation Badge - VISIBLE INDICATOR
                  if (_selectedStyleIndex > 0 || _selectedAnimationIndex > 0)
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [const Color(0xFF9C27B0).withOpacity(0.3), const Color(0xFFE91E63).withOpacity(0.3)],
                        ),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: const Color(0xFFFFD700), width: 1),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          if (_selectedStyleIndex > 0) ...[
                            Text(_videoStyles[_selectedStyleIndex]['icon'], style: const TextStyle(fontSize: 16)),
                            const SizedBox(width: 4),
                            Text(_videoStyles[_selectedStyleIndex]['name'], 
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                          ],
                          if (_selectedStyleIndex > 0 && _selectedAnimationIndex > 0)
                            const Text(' + ', style: TextStyle(color: Colors.white70, fontSize: 12)),
                          if (_selectedAnimationIndex > 0) ...[
                            Text(_videoAnimations[_selectedAnimationIndex]['icon'], style: const TextStyle(fontSize: 16)),
                            const SizedBox(width: 4),
                            Text(_videoAnimations[_selectedAnimationIndex]['name'], 
                              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12)),
                          ],
                        ],
                      ),
                    ),
                  
                  const SizedBox(height: 8),
                  
                  // Main Controls Row
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        // Animation Button
                        _buildControlButton(
                          icon: Icons.animation,
                          onTap: _showAnimationSelector,
                          isActive: _selectedAnimationIndex > 0,
                        ),
                        // Style Button
                        _buildControlButton(
                          icon: Icons.auto_awesome,
                          onTap: _showStyleSelector,
                          isActive: _selectedStyleIndex > 0,
                        ),
                        // Music Button
                        _buildControlButton(
                          icon: _selectedSongIndex > 0 ? Icons.music_note : Icons.music_off,
                          onTap: _showSongSelector,
                          isActive: _selectedSongIndex > 0,
                        ),
                        // Play/Pause - Big Button
                        GestureDetector(
                          onTap: _togglePlayPause,
                          child: Container(
                            width: 70,
                            height: 70,
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: _isPlaying 
                                    ? [const Color(0xFFFFD700), const Color(0xFFFFA500)]
                                    : [const Color(0xFF4CAF50), const Color(0xFF8BC34A)],
                              ),
                              shape: BoxShape.circle,
                              boxShadow: [
                                BoxShadow(
                                  color: (_isPlaying ? const Color(0xFFFFD700) : const Color(0xFF4CAF50)).withOpacity(0.3),
                                  blurRadius: 20,
                                  spreadRadius: 2,
                                ),
                              ],
                            ),
                            child: Icon(
                              _isPlaying ? Icons.pause : Icons.play_arrow,
                              color: Colors.white,
                              size: 40,
                            ),
                          ),
                        ),
                        // Next
                        _buildControlButton(
                          icon: Icons.skip_next,
                          onTap: _nextSlide,
                        ),
                        // Save Video Button (tap = current month, long press = all months)
                        _buildControlButton(
                          icon: _isSaving ? Icons.hourglass_top : Icons.videocam,
                          onTap: _isSaving ? null : _saveCurrentMonthVideo,
                          onLongPress: _isSaving ? null : _saveAllMonthsVideos,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ),
          
          // Tap anywhere to toggle (except controls area)
          Positioned(
            top: 100,
            left: 0,
            right: 0,
            bottom: 200,
            child: GestureDetector(
              onTap: _togglePlayPause,
              onHorizontalDragEnd: (details) {
                if (details.primaryVelocity! < 0) {
                  _nextSlide();
                } else if (details.primaryVelocity! > 0) {
                  _previousSlide();
                }
              },
              child: Container(color: Colors.transparent),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingScreen() {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0f0c29), Color(0xFF302b63), Color(0xFF24243e)],
          ),
        ),
        child: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              LottieWidgets.loading(size: 120),
              const SizedBox(height: 24),
              const Text(
                '🎬 Loading Your Memories...',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              Text(
                'Scanning photos from ${AppConstants.reviewYear}',
                style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 14),
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: 200,
                child: LinearProgressIndicator(
                  backgroundColor: Colors.white24,
                  valueColor: const AlwaysStoppedAnimation(Color(0xFFFFD700)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildNoPhotosScreen() {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF0f0c29), Color(0xFF302b63), Color(0xFF24243e)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const BeautifulBackButton(),
                    const Spacer(),
                  ],
                ),
              ),
              Expanded(
                child: LottieEmptyState(
                  title: 'No Photos Found',
                  subtitle: 'We couldn\'t find any photos from ${AppConstants.reviewYear}.\nAdd some photos to your gallery first.',
                  buttonText: 'Go Back',
                  onButtonPressed: () => Navigator.pop(context),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthBadge() {
    if (_months.isEmpty) return const SizedBox();
    
    final monthIndex = _getMonthOrder(_months[_currentMonthIndex]) + 1;
    final theme = _monthThemes[monthIndex]!;
    
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        gradient: LinearGradient(colors: theme['gradient'] as List<Color>),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(theme['emoji'] as String, style: const TextStyle(fontSize: 18)),
          const SizedBox(width: 8),
          Text('${_currentPhotoIndex + 1}/${_currentMonthPhotos.length}', 
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildMonthTitle() {
    if (_months.isEmpty) return const SizedBox();
    
    final monthIndex = _getMonthOrder(_months[_currentMonthIndex]) + 1;
    final theme = _monthThemes[monthIndex]!;
    
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          Text(theme['emoji'] as String, style: const TextStyle(fontSize: 40)),
          const SizedBox(height: 8),
          Text(
            _months[_currentMonthIndex],
            style: const TextStyle(
              color: Colors.white,
              fontSize: 32,
              fontWeight: FontWeight.bold,
              shadows: [Shadow(color: Colors.black54, blurRadius: 10)],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            '${_currentMonthPhotos.length} memories',
            style: TextStyle(color: Colors.white.withOpacity(0.3), fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildProgressIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          // Month progress dots
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(_months.length, (index) {
              final isActive = index == _currentMonthIndex;
              return Container(
                width: isActive ? 24 : 8,
                height: 8,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                decoration: BoxDecoration(
                  color: isActive ? const Color(0xFFFFD700) : Colors.white38,
                  borderRadius: BorderRadius.circular(4),
                ),
              );
            }),
          ),
          const SizedBox(height: 12),
          // Photo progress bar
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: _currentMonthPhotos.isEmpty ? 0 : (_currentPhotoIndex + 1) / _currentMonthPhotos.length,
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation(Color(0xFFFFD700)),
              minHeight: 3,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildControls() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          // Previous Month
          _buildControlButton(
            icon: Icons.skip_previous,
            onTap: () {
              setState(() {
                _currentMonthIndex = (_currentMonthIndex - 1) % _months.length;
                if (_currentMonthIndex < 0) _currentMonthIndex = _months.length - 1;
                _currentMonthPhotos = _photosByMonth[_months[_currentMonthIndex]] ?? [];
                _currentPhotoIndex = 0;
              });
              _loadCurrentImage();
            },
          ),
          // Previous Photo
          _buildControlButton(
            icon: Icons.fast_rewind,
            onTap: _previousSlide,
          ),
          // Play/Pause
          _buildControlButton(
            icon: _isPlaying ? Icons.pause : Icons.play_arrow,
            size: 56,
            onTap: _togglePlayPause,
            isPrimary: true,
          ),
          // Next Photo
          _buildControlButton(
            icon: Icons.fast_forward,
            onTap: _nextSlide,
          ),
          // Next Month
          _buildControlButton(
            icon: Icons.skip_next,
            onTap: () {
              setState(() {
                _currentMonthIndex = (_currentMonthIndex + 1) % _months.length;
                _currentMonthPhotos = _photosByMonth[_months[_currentMonthIndex]] ?? [];
                _currentPhotoIndex = 0;
              });
              _loadCurrentImage();
            },
          ),
        ],
      ),
    );
  }

  Widget _buildControlButton({
    required IconData icon,
    VoidCallback? onTap,
    VoidCallback? onLongPress,
    double size = 48,
    bool isPrimary = false,
    bool isActive = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      onLongPress: onLongPress,
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: isActive 
              ? const Color(0xFFFFD700).withOpacity(0.3) 
              : (isPrimary ? const Color(0xFFFFD700) : Colors.white24),
          shape: BoxShape.circle,
          border: isActive ? Border.all(color: const Color(0xFFFFD700), width: 2) : null,
        ),
        child: Icon(
          icon,
          color: isActive ? const Color(0xFFFFD700) : (isPrimary ? Colors.black : Colors.white),
          size: size * 0.5,
        ),
      ),
    );
  }
}

// Video Generation Progress Dialog
class _VideoGenerationDialog extends StatefulWidget {
  const _VideoGenerationDialog({super.key});

  @override
  State<_VideoGenerationDialog> createState() => _VideoGenerationDialogState();
}

class _VideoGenerationDialogState extends State<_VideoGenerationDialog> {
  String _message = 'Starting...';
  double _progress = 0.0;

  void updateProgress(String message, double progress) {
    if (mounted) {
      setState(() {
        _message = message;
        _progress = progress;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      child: Container(
        padding: const EdgeInsets.all(24),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF1a1a2e), Color(0xFF16213e)],
          ),
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: const Color(0xFFFFD700).withOpacity(0.3),
              blurRadius: 20,
              spreadRadius: 2,
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Text(
              '🎬 Creating HD Video',
              style: TextStyle(
                color: Colors.white,
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 24),
            // Animated progress indicator
            Stack(
              alignment: Alignment.center,
              children: [
                SizedBox(
                  width: 100,
                  height: 100,
                  child: CircularProgressIndicator(
                    value: _progress,
                    strokeWidth: 8,
                    backgroundColor: Colors.white24,
                    valueColor: const AlwaysStoppedAnimation(Color(0xFFFFD700)),
                  ),
                ),
                Text(
                  '${(_progress * 100).toInt()}%',
                  style: const TextStyle(
                    color: Color(0xFFFFD700),
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              _message,
              style: const TextStyle(color: Colors.white70, fontSize: 14),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Text(
              '1920x1080 HD • 4 sec/photo',
              style: TextStyle(color: Colors.white38, fontSize: 12),
            ),
          ],
        ),
      ),
    );
  }
}

