import 'dart:async';
import 'dart:typed_data';
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:gal/gal.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ffmpeg_kit_flutter_new/ffmpeg_kit.dart';
import 'package:ffmpeg_kit_flutter_new/return_code.dart';
import 'package:lottie/lottie.dart';
import '../../widgets/beautiful_back_button.dart';
import '../../widgets/lottie_animations.dart';
import '../../utils/constants.dart';

/// Enhanced Auto Video Memories Screen
/// A completely redesigned video creation experience
class EnhancedVideoScreen extends StatefulWidget {
  const EnhancedVideoScreen({super.key});

  @override
  State<EnhancedVideoScreen> createState() => _EnhancedVideoScreenState();
}

class _EnhancedVideoScreenState extends State<EnhancedVideoScreen>
    with TickerProviderStateMixin {
  
  // ═══════════════════════════════════════════════════════════════════════════
  // STATE VARIABLES
  // ═══════════════════════════════════════════════════════════════════════════
  
  // Loading & UI States
  bool _isLoading = true;
  bool _isGenerating = false;
  int _currentStep = 0; // 0: Select, 1: Customize, 2: Preview, 3: Export
  
  // Photo Data
  Map<String, List<AssetEntity>> _photosByMonth = {};
  List<String> _months = [];
  Set<String> _selectedPhotoIds = {};
  List<AssetEntity> _selectedPhotos = [];
  
  // Preview State
  int _previewIndex = 0;
  Uint8List? _previewImage;
  Timer? _previewTimer;
  bool _isPreviewing = false;
  
  // Customization Options
  int _selectedStyleIndex = 0;
  int _selectedTransitionIndex = 1;
  int _selectedMusicIndex = 0;
  int _selectedDurationIndex = 1; // 3 seconds default
  int _selectedQualityIndex = 1; // HD default
  
  // Audio
  final AudioPlayer _audioPlayer = AudioPlayer();
  bool _isMusicPlaying = false;
  
  // Animation Controllers
  late AnimationController _fadeController;
  late AnimationController _scaleController;
  late AnimationController _shimmerController;
  
  // ═══════════════════════════════════════════════════════════════════════════
  // CONFIGURATION DATA
  // ═══════════════════════════════════════════════════════════════════════════
  
  final List<Map<String, dynamic>> _videoStyles = [
    {'name': 'Original', 'icon': '📷', 'filter': '', 'color': Color(0xFF667eea)},
    {'name': 'Cinematic', 'icon': '🎬', 'filter': 'eq=contrast=1.1:brightness=0.05:saturation=1.2', 'color': Color(0xFFf093fb)},
    {'name': 'Vintage', 'icon': '📼', 'filter': 'colorbalance=rs=.3:gs=-.1:bs=-.3:rm=.1:gm=-.05:bm=-.1', 'color': Color(0xFFf5af19)},
    {'name': 'B&W', 'icon': '🖤', 'filter': 'hue=s=0', 'color': Color(0xFF434343)},
    {'name': 'Warm', 'icon': '🌅', 'filter': 'colortemperature=6500', 'color': Color(0xFFf7971e)},
    {'name': 'Cool', 'icon': '❄️', 'filter': 'colortemperature=10000', 'color': Color(0xFF4facfe)},
    {'name': 'Vivid', 'icon': '🌈', 'filter': 'eq=saturation=1.5:contrast=1.1', 'color': Color(0xFFfa709a)},
    {'name': 'Dreamy', 'icon': '✨', 'filter': 'gblur=sigma=1:steps=1', 'color': Color(0xFFa18cd1)},
  ];

  final List<Map<String, dynamic>> _transitions = [
    {'name': 'None', 'icon': '⏹️', 'fadeIn': 0.0, 'fadeOut': 0.0},
    {'name': 'Fade', 'icon': '🌫️', 'fadeIn': 0.5, 'fadeOut': 0.5},
    {'name': 'Smooth', 'icon': '💫', 'fadeIn': 0.8, 'fadeOut': 0.8},
    {'name': 'Cinematic', 'icon': '🎥', 'fadeIn': 1.0, 'fadeOut': 1.0},
    {'name': 'Quick', 'icon': '⚡', 'fadeIn': 0.2, 'fadeOut': 0.2},
    {'name': 'Slow', 'icon': '🌙', 'fadeIn': 1.5, 'fadeOut': 1.5},
  ];

  final List<Map<String, dynamic>> _durations = [
    {'name': '2s', 'seconds': 2, 'label': 'Fast'},
    {'name': '3s', 'seconds': 3, 'label': 'Normal'},
    {'name': '4s', 'seconds': 4, 'label': 'Slow'},
    {'name': '5s', 'seconds': 5, 'label': 'Cinematic'},
  ];

  final List<Map<String, dynamic>> _qualities = [
    {'name': 'HD', 'width': 1080, 'height': 1920, 'label': '1080p'},
    {'name': 'Full HD', 'width': 1440, 'height': 2560, 'label': '1440p'},
    {'name': '4K', 'width': 2160, 'height': 3840, 'label': '4K UHD'},
  ];

  final List<Map<String, dynamic>> _musicTracks = [
    {'name': 'No Music', 'icon': '🔇', 'asset': null, 'category': 'None'},
    {'name': 'Emotional Piano', 'icon': '🎹', 'asset': 'assets/audio/song1.mp3', 'category': 'Instrumental'},
    {'name': 'Upbeat Pop', 'icon': '🎵', 'asset': 'assets/audio/song2.mp3', 'category': 'English'},
    {'name': 'Cinematic Epic', 'icon': '🎬', 'asset': 'assets/audio/song3.mp3', 'category': 'Instrumental'},
    {'name': 'Soft Acoustic', 'icon': '🎸', 'asset': 'assets/audio/song4.mp3', 'category': 'Instrumental'},
    {'name': 'Memories', 'icon': '💫', 'asset': 'assets/audio/song5.mp3', 'category': 'English'},
  ];

  final List<String> _stepTitles = ['Select Photos', 'Customize', 'Preview', 'Export'];

  @override
  void initState() {
    super.initState();
    _initAnimations();
    _loadPhotos();
  }

  void _initAnimations() {
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );
    _scaleController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _shimmerController = AnimationController(
      duration: const Duration(seconds: 2),
      vsync: this,
    )..repeat();
  }

  @override
  void dispose() {
    _previewTimer?.cancel();
    _fadeController.dispose();
    _scaleController.dispose();
    _shimmerController.dispose();
    _audioPlayer.dispose();
    super.dispose();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // DATA LOADING
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> _loadPhotos() async {
    try {
      final permission = await PhotoManager.requestPermissionExtend();
      if (!permission.isAuth) {
        if (mounted) setState(() => _isLoading = false);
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
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final count = await albums.first.assetCountAsync;
      final allAssets = await albums.first.getAssetListRange(start: 0, end: count);

      Map<String, List<AssetEntity>> byMonth = {};
      Set<String> seenIds = {};
      final monthNames = [
        'January', 'February', 'March', 'April', 'May', 'June',
        'July', 'August', 'September', 'October', 'November', 'December'
      ];

      for (final asset in allAssets) {
        if (seenIds.contains(asset.id)) continue;
        seenIds.add(asset.id);

        final date = asset.createDateTime;
        if (date.year == AppConstants.reviewYear) {
          final key = '${monthNames[date.month - 1]} ${AppConstants.reviewYear}';
          byMonth.putIfAbsent(key, () => []);
          byMonth[key]!.add(asset);
        }
      }

      // Sort photos within each month
      for (final month in byMonth.keys) {
        byMonth[month]!.sort((a, b) => a.createDateTime.compareTo(b.createDateTime));
      }

      // Sort months chronologically
      final sortedMonths = byMonth.keys.toList()
        ..sort((a, b) {
          final aIndex = monthNames.indexWhere((m) => a.startsWith(m));
          final bIndex = monthNames.indexWhere((m) => b.startsWith(m));
          return aIndex.compareTo(bIndex);
        });

      if (mounted) {
        setState(() {
          _photosByMonth = byMonth;
          _months = sortedMonths;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PHOTO SELECTION
  // ═══════════════════════════════════════════════════════════════════════════

  void _togglePhotoSelection(AssetEntity photo) {
    HapticFeedback.selectionClick();
    setState(() {
      if (_selectedPhotoIds.contains(photo.id)) {
        _selectedPhotoIds.remove(photo.id);
        _selectedPhotos.removeWhere((p) => p.id == photo.id);
      } else {
        _selectedPhotoIds.add(photo.id);
        _selectedPhotos.add(photo);
      }
    });
  }

  void _selectAllFromMonth(String month) {
    final photos = _photosByMonth[month] ?? [];
    setState(() {
      for (final photo in photos) {
        if (!_selectedPhotoIds.contains(photo.id)) {
          _selectedPhotoIds.add(photo.id);
          _selectedPhotos.add(photo);
        }
      }
    });
    HapticFeedback.mediumImpact();
  }

  void _deselectAllFromMonth(String month) {
    final photos = _photosByMonth[month] ?? [];
    setState(() {
      for (final photo in photos) {
        _selectedPhotoIds.remove(photo.id);
        _selectedPhotos.removeWhere((p) => p.id == photo.id);
      }
    });
    HapticFeedback.lightImpact();
  }

  void _selectAll() {
    setState(() {
      for (final month in _months) {
        for (final photo in _photosByMonth[month] ?? []) {
          if (!_selectedPhotoIds.contains(photo.id)) {
            _selectedPhotoIds.add(photo.id);
            _selectedPhotos.add(photo);
          }
        }
      }
    });
    HapticFeedback.mediumImpact();
  }

  void _clearSelection() {
    setState(() {
      _selectedPhotoIds.clear();
      _selectedPhotos.clear();
    });
    HapticFeedback.lightImpact();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PREVIEW
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> _startPreview() async {
    if (_selectedPhotos.isEmpty) return;
    
    setState(() {
      _isPreviewing = true;
      _previewIndex = 0;
    });
    
    await _loadPreviewImage();
    _previewTimer = Timer.periodic(
      Duration(seconds: _durations[_selectedDurationIndex]['seconds'] as int),
      (_) => _nextPreviewImage(),
    );
    
    if (_selectedMusicIndex > 0) {
      _playMusic();
    }
  }

  void _stopPreview() {
    _previewTimer?.cancel();
    _stopMusic();
    setState(() => _isPreviewing = false);
  }

  Future<void> _loadPreviewImage() async {
    if (_previewIndex >= _selectedPhotos.length) {
      _previewIndex = 0;
    }
    
    final asset = _selectedPhotos[_previewIndex];
    final data = await asset.thumbnailDataWithSize(
      const ThumbnailSize(1080, 1920),
      quality: 90,
    );
    
    if (mounted) {
      _fadeController.reset();
      setState(() => _previewImage = data);
      _fadeController.forward();
    }
  }

  void _nextPreviewImage() {
    setState(() {
      _previewIndex = (_previewIndex + 1) % _selectedPhotos.length;
    });
    _loadPreviewImage();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // MUSIC
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> _playMusic() async {
    if (_selectedMusicIndex == 0) return;
    
    final asset = _musicTracks[_selectedMusicIndex]['asset'];
    if (asset == null) return;
    
    try {
      await _audioPlayer.setReleaseMode(ReleaseMode.loop);
      await _audioPlayer.play(AssetSource(asset.replaceFirst('assets/', '')));
      setState(() => _isMusicPlaying = true);
    } catch (e) {
      debugPrint('Music error: $e');
    }
  }

  Future<void> _stopMusic() async {
    await _audioPlayer.stop();
    setState(() => _isMusicPlaying = false);
  }

  Future<void> _previewMusic(int index) async {
    if (index == 0) {
      await _stopMusic();
      return;
    }
    
    final asset = _musicTracks[index]['asset'];
    if (asset == null) return;
    
    try {
      await _audioPlayer.stop();
      await _audioPlayer.play(AssetSource(asset.replaceFirst('assets/', '')));
      setState(() => _isMusicPlaying = true);
      
      // Stop after 10 seconds preview
      Future.delayed(const Duration(seconds: 10), () {
        if (_isMusicPlaying && mounted) {
          _stopMusic();
        }
      });
    } catch (e) {
      debugPrint('Preview music error: $e');
    }
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // VIDEO GENERATION
  // ═══════════════════════════════════════════════════════════════════════════

  Future<void> _generateVideo() async {
    if (_selectedPhotos.isEmpty) return;
    
    setState(() => _isGenerating = true);
    
    try {
      final tempDir = await getTemporaryDirectory();
      final framesDir = Directory('${tempDir.path}/video_frames');
      
      if (await framesDir.exists()) {
        await framesDir.delete(recursive: true);
      }
      await framesDir.create(recursive: true);
      
      // Process frames
      final quality = _qualities[_selectedQualityIndex];
      for (int i = 0; i < _selectedPhotos.length; i++) {
        final asset = _selectedPhotos[i];
        final data = await asset.thumbnailDataWithSize(
          ThumbnailSize(quality['width'] as int, quality['height'] as int),
          quality: 100,
        );
        if (data != null) {
          final framePath = '${framesDir.path}/frame_${i.toString().padLeft(5, '0')}.jpg';
          await File(framePath).writeAsBytes(data);
        }
      }
      
      // Build FFmpeg command
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final outputPath = '${tempDir.path}/memories_${AppConstants.reviewYear}_$timestamp.mp4';
      
      final args = _buildFFmpegArgs(framesDir.path, outputPath);
      final session = await FFmpegKit.executeWithArguments(args);
      final returnCode = await session.getReturnCode();
      
      if (ReturnCode.isSuccess(returnCode)) {
        await Gal.putVideo(outputPath, album: '${AppConstants.reviewYear} Memories');
        
        // Cleanup
        await framesDir.delete(recursive: true);
        await File(outputPath).delete();
        
        if (mounted) {
          _showSuccessDialog();
        }
      } else {
        throw Exception('Video generation failed');
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: $e'),
            backgroundColor: Colors.redAccent,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => _isGenerating = false);
    }
  }

  List<String> _buildFFmpegArgs(String framesDir, String outputPath) {
    final duration = _durations[_selectedDurationIndex]['seconds'] as int;
    final quality = _qualities[_selectedQualityIndex];
    final style = _videoStyles[_selectedStyleIndex];
    final transition = _transitions[_selectedTransitionIndex];
    
    // Build filter chain
    List<String> filters = [
      'scale=${quality['width']}:${quality['height']}:force_original_aspect_ratio=decrease',
      'pad=${quality['width']}:${quality['height']}:(ow-iw)/2:(oh-ih)/2:black',
      'setsar=1',
    ];
    
    // Add style filter
    final styleFilter = style['filter'] as String;
    if (styleFilter.isNotEmpty) {
      filters.add(styleFilter);
    }
    
    // Add transitions
    final fadeIn = transition['fadeIn'] as double;
    final fadeOut = transition['fadeOut'] as double;
    if (fadeIn > 0) filters.add('fade=t=in:st=0:d=$fadeIn');
    if (fadeOut > 0) filters.add('fade=t=out:st=${duration - fadeOut}:d=$fadeOut');
    
    final filterChain = filters.join(',');
    
    return [
      '-y',
      '-framerate', '1/$duration',
      '-i', '$framesDir/frame_%05d.jpg',
      '-vf', filterChain,
      '-c:v', 'libx264',
      '-r', '30',
      '-pix_fmt', 'yuv420p',
      '-preset', 'slow',
      '-crf', '18',
      '-b:v', '8M',
      '-movflags', '+faststart',
      outputPath,
    ];
  }

  void _showSuccessDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => Dialog(
        backgroundColor: const Color(0xFF1a1a2e),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              LottieWidgets.success(size: 120),
              const SizedBox(height: 16),
              const Text(
                'Video Created! 🎬',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Saved to your gallery in "${AppConstants.reviewYear} Memories" album',
                style: TextStyle(color: Colors.white.withOpacity(0.7)),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        setState(() => _currentStep = 0);
                        _clearSelection();
                      },
                      style: OutlinedButton.styleFrom(
                        side: const BorderSide(color: Colors.white24),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Create Another', style: TextStyle(color: Colors.white)),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: () {
                        Navigator.pop(context);
                        Navigator.pop(context);
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color(0xFF4CD964),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: const Text('Done', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // NAVIGATION
  // ═══════════════════════════════════════════════════════════════════════════

  void _nextStep() {
    if (_currentStep < 3) {
      if (_currentStep == 0 && _selectedPhotos.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Please select at least 1 photo'),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
      setState(() => _currentStep++);
      if (_currentStep == 2) {
        _startPreview();
      }
    } else {
      _generateVideo();
    }
    HapticFeedback.lightImpact();
  }

  void _previousStep() {
    if (_currentStep > 0) {
      if (_currentStep == 2) {
        _stopPreview();
      }
      setState(() => _currentStep--);
    } else {
      Navigator.pop(context);
    }
    HapticFeedback.lightImpact();
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // BUILD METHOD
  // ═══════════════════════════════════════════════════════════════════════════

  @override
  Widget build(BuildContext context) {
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
          child: _isLoading
              ? _buildLoadingState()
              : _months.isEmpty
                  ? _buildEmptyState()
                  : _buildMainContent(),
        ),
      ),
    );
  }

  Widget _buildLoadingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          LottieWidgets.loading(size: 120),
          const SizedBox(height: 24),
          const Text(
            'Loading your memories...',
            style: TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w500,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Scanning ${AppConstants.reviewYear} photos',
            style: TextStyle(color: Colors.white.withOpacity(0.6)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: LottieEmptyState(
            title: 'No Photos Found',
            subtitle: 'We couldn\'t find any photos from ${AppConstants.reviewYear}. Add some photos to your gallery first.',
            buttonText: 'Go Back',
            onButtonPressed: () => Navigator.pop(context),
          ),
        ),
      ],
    );
  }

  Widget _buildMainContent() {
    return Column(
      children: [
        _buildHeader(),
        _buildStepIndicator(),
        Expanded(
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 300),
            child: _buildCurrentStep(),
          ),
        ),
        _buildBottomBar(),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          GestureDetector(
            onTap: _previousStep,
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(
                _currentStep == 0 ? Icons.close : Icons.arrow_back_ios_new,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Create Video',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                    fontSize: 12,
                  ),
                ),
                Text(
                  _stepTitles[_currentStep],
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          if (_currentStep == 0 && _selectedPhotos.isNotEmpty)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '${_selectedPhotos.length} selected',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStepIndicator() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
      child: Row(
        children: List.generate(4, (index) {
          final isActive = index == _currentStep;
          final isCompleted = index < _currentStep;
          return Expanded(
            child: Row(
              children: [
                Expanded(
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    height: 4,
                    decoration: BoxDecoration(
                      color: isCompleted || isActive
                          ? const Color(0xFF667eea)
                          : Colors.white.withOpacity(0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                if (index < 3) const SizedBox(width: 8),
              ],
            ),
          );
        }),
      ),
    );
  }

  Widget _buildCurrentStep() {
    switch (_currentStep) {
      case 0:
        return _buildPhotoSelectionStep();
      case 1:
        return _buildCustomizationStep();
      case 2:
        return _buildPreviewStep();
      case 3:
        return _buildExportStep();
      default:
        return const SizedBox();
    }
  }

  // Step 1: Photo Selection
  Widget _buildPhotoSelectionStep() {
    return Column(
      children: [
        // Quick actions
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              _buildQuickAction('Select All', Icons.select_all, _selectAll),
              const SizedBox(width: 8),
              _buildQuickAction('Clear', Icons.clear_all, _clearSelection),
            ],
          ),
        ),
        // Photo grid by month
        Expanded(
          child: ListView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _months.length,
            itemBuilder: (context, index) => _buildMonthSection(_months[index]),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickAction(String label, IconData icon, VoidCallback onTap) {
    return Expanded(
      child: GestureDetector(
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 12),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.1),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white70, size: 18),
              const SizedBox(width: 8),
              Text(label, style: const TextStyle(color: Colors.white70)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMonthSection(String month) {
    final photos = _photosByMonth[month] ?? [];
    final selectedCount = photos.where((p) => _selectedPhotoIds.contains(p.id)).length;
    final allSelected = selectedCount == photos.length;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Row(
            children: [
              Text(
                month,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Text(
                  '$selectedCount/${photos.length}',
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.7),
                    fontSize: 12,
                  ),
                ),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => allSelected
                    ? _deselectAllFromMonth(month)
                    : _selectAllFromMonth(month),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: allSelected
                        ? const Color(0xFF667eea).withOpacity(0.3)
                        : Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                    border: allSelected
                        ? Border.all(color: const Color(0xFF667eea))
                        : null,
                  ),
                  child: Text(
                    allSelected ? 'Deselect All' : 'Select All',
                    style: TextStyle(
                      color: allSelected ? const Color(0xFF667eea) : Colors.white70,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        GridView.builder(
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 4,
            crossAxisSpacing: 4,
            mainAxisSpacing: 4,
          ),
          itemCount: photos.length,
          itemBuilder: (context, index) => _buildPhotoTile(photos[index]),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildPhotoTile(AssetEntity photo) {
    final isSelected = _selectedPhotoIds.contains(photo.id);
    
    return GestureDetector(
      onTap: () => _togglePhotoSelection(photo),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: FutureBuilder<Uint8List?>(
              future: photo.thumbnailDataWithSize(const ThumbnailSize.square(200)),
              builder: (context, snapshot) {
                if (snapshot.hasData && snapshot.data != null) {
                  return Image.memory(
                    snapshot.data!,
                    fit: BoxFit.cover,
                    width: double.infinity,
                    height: double.infinity,
                  );
                }
                return Container(
                  color: Colors.white.withOpacity( 0.1),
                  child: const Center(
                    child: CircularProgressIndicator(strokeWidth: 2),
                  ),
                );
              },
            ),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8),
              border: isSelected
                  ? Border.all(color: const Color(0xFF667eea), width: 3)
                  : null,
              color: isSelected
                  ? const Color(0xFF667eea).withOpacity(0.3)
                  : Colors.transparent,
            ),
          ),
          if (isSelected)
            Positioned(
              top: 4,
              right: 4,
              child: Container(
                padding: const EdgeInsets.all(4),
                decoration: const BoxDecoration(
                  color: Color(0xFF667eea),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.check, color: Colors.white, size: 14),
              ),
            ),
        ],
      ),
    );
  }

  // Step 2: Customization
  Widget _buildCustomizationStep() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildOptionSection('Style', _buildStyleSelector()),
          const SizedBox(height: 24),
          _buildOptionSection('Transition', _buildTransitionSelector()),
          const SizedBox(height: 24),
          _buildOptionSection('Duration', _buildDurationSelector()),
          const SizedBox(height: 24),
          _buildOptionSection('Quality', _buildQualitySelector()),
          const SizedBox(height: 24),
          _buildOptionSection('Music', _buildMusicSelector()),
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildOptionSection(String title, Widget child) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 12),
        child,
      ],
    );
  }

  Widget _buildStyleSelector() {
    return SizedBox(
      height: 100,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: _videoStyles.length,
        itemBuilder: (context, index) {
          final style = _videoStyles[index];
          final isSelected = _selectedStyleIndex == index;
          return GestureDetector(
            onTap: () {
              setState(() => _selectedStyleIndex = index);
              HapticFeedback.selectionClick();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 80,
              margin: const EdgeInsets.only(right: 12),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? LinearGradient(colors: [style['color'] as Color, (style['color'] as Color).withOpacity(0.7)])
                    : null,
                color: isSelected ? null : Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(16),
                border: isSelected ? Border.all(color: Colors.white, width: 2) : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(style['icon'] as String, style: const TextStyle(fontSize: 28)),
                  const SizedBox(height: 4),
                  Text(
                    style['name'] as String,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTransitionSelector() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: List.generate(_transitions.length, (index) {
        final transition = _transitions[index];
        final isSelected = _selectedTransitionIndex == index;
        return GestureDetector(
          onTap: () {
            setState(() => _selectedTransitionIndex = index);
            HapticFeedback.selectionClick();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFF667eea) : Colors.white.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
              border: isSelected ? Border.all(color: Colors.white.withOpacity(0.5)) : null,
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(transition['icon'] as String, style: const TextStyle(fontSize: 16)),
                const SizedBox(width: 6),
                Text(
                  transition['name'] as String,
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ],
            ),
          ),
        );
      }),
    );
  }

  Widget _buildDurationSelector() {
    return Row(
      children: List.generate(_durations.length, (index) {
        final duration = _durations[index];
        final isSelected = _selectedDurationIndex == index;
        return Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() => _selectedDurationIndex = index);
              HapticFeedback.selectionClick();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: EdgeInsets.only(right: index < 3 ? 10 : 0),
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF667eea) : Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    duration['name'] as String,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  Text(
                    duration['label'] as String,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildQualitySelector() {
    return Row(
      children: List.generate(_qualities.length, (index) {
        final quality = _qualities[index];
        final isSelected = _selectedQualityIndex == index;
        return Expanded(
          child: GestureDetector(
            onTap: () {
              setState(() => _selectedQualityIndex = index);
              HapticFeedback.selectionClick();
            },
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              margin: EdgeInsets.only(right: index < 2 ? 10 : 0),
              padding: const EdgeInsets.symmetric(vertical: 14),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF4CD964) : Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Column(
                children: [
                  Text(
                    quality['name'] as String,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 16,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  Text(
                    quality['label'] as String,
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.6),
                      fontSize: 11,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }),
    );
  }

  Widget _buildMusicSelector() {
    return Column(
      children: List.generate(_musicTracks.length, (index) {
        final track = _musicTracks[index];
        final isSelected = _selectedMusicIndex == index;
        return GestureDetector(
          onTap: () {
            setState(() => _selectedMusicIndex = index);
            _previewMusic(index);
            HapticFeedback.selectionClick();
          },
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 200),
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isSelected ? const Color(0xFFf093fb).withOpacity(0.3) : Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
              border: isSelected ? Border.all(color: const Color(0xFFf093fb)) : null,
            ),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(10),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFFf093fb) : Colors.white.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Text(track['icon'] as String, style: const TextStyle(fontSize: 20)),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        track['name'] as String,
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                        ),
                      ),
                      if (track['category'] != 'None')
                        Text(
                          track['category'] as String,
                          style: TextStyle(
                            color: Colors.white.withOpacity(0.5),
                            fontSize: 12,
                          ),
                        ),
                    ],
                  ),
                ),
                if (isSelected && index > 0)
                  Icon(
                    _isMusicPlaying ? Icons.pause_circle : Icons.play_circle,
                    color: const Color(0xFFf093fb),
                    size: 28,
                  ),
                if (isSelected)
                  const Icon(Icons.check_circle, color: Color(0xFFf093fb)),
              ],
            ),
          ),
        );
      }),
    );
  }

  // Step 3: Preview
  Widget _buildPreviewStep() {
    return Stack(
      children: [
        // Preview Image
        if (_previewImage != null)
          Positioned.fill(
            child: FadeTransition(
              opacity: _fadeController,
              child: Image.memory(
                _previewImage!,
                fit: BoxFit.cover,
              ),
            ),
          ),
        
        // Overlay gradient
        Positioned.fill(
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.black.withOpacity(0.3),
                  Colors.transparent,
                  Colors.transparent,
                  Colors.black.withOpacity(0.7),
                ],
              ),
            ),
          ),
        ),
        
        // Preview controls
        Positioned(
          left: 0,
          right: 0,
          bottom: 120,
          child: Column(
            children: [
              // Progress
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Column(
                  children: [
                    Text(
                      '${_previewIndex + 1} / ${_selectedPhotos.length}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 8),
                    LinearProgressIndicator(
                      value: (_previewIndex + 1) / _selectedPhotos.length,
                      backgroundColor: Colors.white24,
                      valueColor: const AlwaysStoppedAnimation(Color(0xFF667eea)),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
              
              // Play/Pause
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _buildPreviewButton(Icons.skip_previous, () {
                    setState(() {
                      _previewIndex = (_previewIndex - 1 + _selectedPhotos.length) % _selectedPhotos.length;
                    });
                    _loadPreviewImage();
                  }),
                  const SizedBox(width: 20),
                  GestureDetector(
                    onTap: () {
                      if (_isPreviewing) {
                        _stopPreview();
                      } else {
                        _startPreview();
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                        ),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFF667eea).withOpacity(0.5),
                            blurRadius: 20,
                          ),
                        ],
                      ),
                      child: Icon(
                        _isPreviewing ? Icons.pause : Icons.play_arrow,
                        color: Colors.white,
                        size: 32,
                      ),
                    ),
                  ),
                  const SizedBox(width: 20),
                  _buildPreviewButton(Icons.skip_next, () {
                    _nextPreviewImage();
                  }),
                ],
              ),
            ],
          ),
        ),
        
        // Settings summary
        Positioned(
          left: 16,
          right: 16,
          bottom: 20,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.5),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                _buildSettingChip(_videoStyles[_selectedStyleIndex]['icon'] as String, _videoStyles[_selectedStyleIndex]['name'] as String),
                _buildSettingChip(_transitions[_selectedTransitionIndex]['icon'] as String, _transitions[_selectedTransitionIndex]['name'] as String),
                _buildSettingChip('⏱️', _durations[_selectedDurationIndex]['name'] as String),
                _buildSettingChip(_musicTracks[_selectedMusicIndex]['icon'] as String, _selectedMusicIndex == 0 ? 'None' : '♪'),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPreviewButton(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.2),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: Colors.white, size: 24),
      ),
    );
  }

  Widget _buildSettingChip(String icon, String label) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(icon, style: const TextStyle(fontSize: 18)),
        const SizedBox(height: 2),
        Text(
          label,
          style: const TextStyle(color: Colors.white70, fontSize: 10),
        ),
      ],
    );
  }

  // Step 4: Export
  Widget _buildExportStep() {
    return _isGenerating ? _buildGeneratingState() : _buildExportOptions();
  }

  Widget _buildGeneratingState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          LottieWidgets.rocket(size: 150),
          const SizedBox(height: 24),
          const Text(
            'Creating Your Video...',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'This may take a few moments',
            style: TextStyle(color: Colors.white.withOpacity(0.6)),
          ),
          const SizedBox(height: 32),
          SizedBox(
            width: 200,
            child: LinearProgressIndicator(
              backgroundColor: Colors.white24,
              valueColor: const AlwaysStoppedAnimation(Color(0xFF667eea)),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExportOptions() {
    final estimatedDuration = _selectedPhotos.length * (_durations[_selectedDurationIndex]['seconds'] as int);
    final quality = _qualities[_selectedQualityIndex];
    
    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Summary Card
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [
                  const Color(0xFF667eea).withOpacity(0.3),
                  const Color(0xFF764ba2).withOpacity(0.2),
                ],
              ),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: const Color(0xFF667eea).withOpacity(0.5)),
            ),
            child: Column(
              children: [
                const Text(
                  '🎬 Video Summary',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 20),
                _buildSummaryRow('📸 Photos', '${_selectedPhotos.length}'),
                _buildSummaryRow('⏱️ Duration', '~${estimatedDuration}s'),
                _buildSummaryRow('🎨 Style', _videoStyles[_selectedStyleIndex]['name'] as String),
                _buildSummaryRow('✨ Transition', _transitions[_selectedTransitionIndex]['name'] as String),
                _buildSummaryRow('📐 Quality', quality['label'] as String),
                _buildSummaryRow('🎵 Music', _musicTracks[_selectedMusicIndex]['name'] as String),
              ],
            ),
          ),
          
          const SizedBox(height: 32),
          
          // Export Info
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.05),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Row(
              children: [
                const Icon(Icons.info_outline, color: Colors.white54),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    'Video will be saved to your gallery in "${AppConstants.reviewYear} Memories" album',
                    style: TextStyle(color: Colors.white.withOpacity(0.7), fontSize: 13),
                  ),
                ),
              ],
            ),
          ),
          
          const SizedBox(height: 100),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: TextStyle(color: Colors.white.withOpacity(0.7))),
          Text(
            value,
            style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBar() {
    final buttonText = _currentStep == 3 ? 'Create Video' : 'Next';
    final buttonIcon = _currentStep == 3 ? Icons.movie_creation : Icons.arrow_forward;
    
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            const Color(0xFF0f0c29).withOpacity(0.9),
            const Color(0xFF0f0c29),
          ],
        ),
      ),
      child: SafeArea(
        top: false,
        child: ElevatedButton(
          onPressed: _isGenerating ? null : _nextStep,
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF667eea),
            padding: const EdgeInsets.symmetric(vertical: 18),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            elevation: 8,
            shadowColor: const Color(0xFF667eea).withOpacity(0.5),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                buttonText,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 8),
              Icon(buttonIcon, color: Colors.white),
            ],
          ),
        ),
      ),
    );
  }
}
