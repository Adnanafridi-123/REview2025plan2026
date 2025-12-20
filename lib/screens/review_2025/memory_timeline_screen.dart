import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';
import '../../widgets/beautiful_back_button.dart';
import '../../widgets/lottie_animations.dart';
import '../../utils/constants.dart';

/// Memory Timeline Screen
/// Interactive timeline view of your year's memories
class MemoryTimelineScreen extends StatefulWidget {
  const MemoryTimelineScreen({super.key});

  @override
  State<MemoryTimelineScreen> createState() => _MemoryTimelineScreenState();
}

class _MemoryTimelineScreenState extends State<MemoryTimelineScreen>
    with TickerProviderStateMixin {
  bool _isLoading = true;
  Map<String, List<AssetEntity>> _photosByMonth = {};
  List<String> _months = [];
  int _selectedMonthIndex = 0;
  AssetEntity? _selectedPhoto;
  Uint8List? _selectedPhotoData;
  
  late ScrollController _timelineScrollController;
  late AnimationController _fadeController;
  late Animation<double> _fadeAnimation;

  final List<String> _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  final Map<int, Map<String, dynamic>> _monthData = {
    1: {'emoji': '❄️', 'color': Color(0xFF667eea), 'season': 'Winter'},
    2: {'emoji': '💕', 'color': Color(0xFFf093fb), 'season': 'Winter'},
    3: {'emoji': '🌸', 'color': Color(0xFF4facfe), 'season': 'Spring'},
    4: {'emoji': '🌧️', 'color': Color(0xFF43e97b), 'season': 'Spring'},
    5: {'emoji': '🌻', 'color': Color(0xFFfa709a), 'season': 'Spring'},
    6: {'emoji': '☀️', 'color': Color(0xFFf7971e), 'season': 'Summer'},
    7: {'emoji': '🏖️', 'color': Color(0xFF11998e), 'season': 'Summer'},
    8: {'emoji': '🌴', 'color': Color(0xFF00c6ff), 'season': 'Summer'},
    9: {'emoji': '🍂', 'color': Color(0xFFf2994a), 'season': 'Autumn'},
    10: {'emoji': '🎃', 'color': Color(0xFFeb3349), 'season': 'Autumn'},
    11: {'emoji': '🍁', 'color': Color(0xFFDA22FF), 'season': 'Autumn'},
    12: {'emoji': '🎄', 'color': Color(0xFF1a2a6c), 'season': 'Winter'},
  };

  @override
  void initState() {
    super.initState();
    _timelineScrollController = ScrollController();
    _fadeController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _fadeController, curve: Curves.easeInOut),
    );
    _loadPhotos();
  }

  @override
  void dispose() {
    _timelineScrollController.dispose();
    _fadeController.dispose();
    super.dispose();
  }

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
      final assets = await albums.first.getAssetListRange(start: 0, end: count);

      Map<String, List<AssetEntity>> byMonth = {};
      Set<String> seenIds = {};

      for (final asset in assets) {
        if (seenIds.contains(asset.id)) continue;
        seenIds.add(asset.id);

        final date = asset.createDateTime;
        if (date.year == AppConstants.reviewYear) {
          final key = '${_monthNames[date.month - 1]}';
          byMonth.putIfAbsent(key, () => []);
          byMonth[key]!.add(asset);
        }
      }

      // Sort photos within each month
      for (final month in byMonth.keys) {
        byMonth[month]!.sort((a, b) => a.createDateTime.compareTo(b.createDateTime));
      }

      // Get sorted months
      final sortedMonths = byMonth.keys.toList()
        ..sort((a, b) => _monthNames.indexOf(a).compareTo(_monthNames.indexOf(b)));

      if (mounted) {
        setState(() {
          _photosByMonth = byMonth;
          _months = sortedMonths;
          _isLoading = false;
        });
        
        // Select first photo of first month
        if (_months.isNotEmpty && _photosByMonth[_months[0]]!.isNotEmpty) {
          _selectPhoto(_photosByMonth[_months[0]]![0]);
        }
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _selectPhoto(AssetEntity photo) async {
    _fadeController.reset();
    
    final data = await photo.thumbnailDataWithSize(
      const ThumbnailSize(1080, 1920),
      quality: 90,
    );
    
    if (mounted) {
      setState(() {
        _selectedPhoto = photo;
        _selectedPhotoData = data;
      });
      _fadeController.forward();
    }
  }

  void _scrollToMonth(int index) {
    setState(() => _selectedMonthIndex = index);
    
    // Select first photo of month
    if (_months.isNotEmpty && index < _months.length) {
      final monthPhotos = _photosByMonth[_months[index]] ?? [];
      if (monthPhotos.isNotEmpty) {
        _selectPhoto(monthPhotos[0]);
      }
    }
    HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0f0c29), Color(0xFF302b63), Color(0xFF24243e)],
          ),
        ),
        child: SafeArea(
          child: _isLoading
              ? _buildLoading()
              : _months.isEmpty
                  ? _buildEmpty()
                  : _buildContent(),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          LottieWidgets.loading(size: 120),
          const SizedBox(height: 24),
          const Text(
            'Building your timeline...',
            style: TextStyle(color: Colors.white, fontSize: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: LottieEmptyState(
            title: 'No Memories Found',
            subtitle: 'No photos from ${AppConstants.reviewYear}',
            buttonText: 'Go Back',
            onButtonPressed: () => Navigator.pop(context),
          ),
        ),
      ],
    );
  }

  Widget _buildContent() {
    return Column(
      children: [
        _buildHeader(),
        _buildMonthTabs(),
        Expanded(child: _buildTimelineView()),
      ],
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
                Text(
                  '${AppConstants.reviewYear} Timeline',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  '${_getTotalPhotos()} memories across ${_months.length} months',
                  style: const TextStyle(color: Colors.white60, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  int _getTotalPhotos() {
    int total = 0;
    for (final photos in _photosByMonth.values) {
      total += photos.length;
    }
    return total;
  }

  Widget _buildMonthTabs() {
    return Container(
      height: 90,
      margin: const EdgeInsets.only(bottom: 8),
      child: ListView.builder(
        controller: _timelineScrollController,
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: 12,
        itemBuilder: (context, index) {
          final monthName = _monthNames[index];
          final hasPhotos = _photosByMonth.containsKey(monthName);
          final photoCount = _photosByMonth[monthName]?.length ?? 0;
          final isSelected = _months.isNotEmpty && 
              _selectedMonthIndex < _months.length && 
              _months[_selectedMonthIndex] == monthName;
          final data = _monthData[index + 1]!;
          
          return GestureDetector(
            onTap: hasPhotos ? () {
              final actualIndex = _months.indexOf(monthName);
              if (actualIndex >= 0) _scrollToMonth(actualIndex);
            } : null,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 70,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? LinearGradient(colors: [data['color'] as Color, (data['color'] as Color).withOpacity( 0.7)])
                    : null,
                color: hasPhotos && !isSelected ? Colors.white.withOpacity( 0.1) : Colors.white.withOpacity( 0.03),
                borderRadius: BorderRadius.circular(16),
                border: isSelected ? Border.all(color: Colors.white, width: 2) : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(data['emoji'] as String, style: const TextStyle(fontSize: 22)),
                  const SizedBox(height: 4),
                  Text(
                    monthName.substring(0, 3),
                    style: TextStyle(
                      color: hasPhotos ? Colors.white : Colors.white30,
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                  if (hasPhotos)
                    Text(
                      '$photoCount',
                      style: TextStyle(
                        color: isSelected ? Colors.white : Colors.white54,
                        fontSize: 10,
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

  Widget _buildTimelineView() {
    if (_months.isEmpty || _selectedMonthIndex >= _months.length) {
      return const Center(
        child: Text('No photos', style: TextStyle(color: Colors.white54)),
      );
    }

    final currentMonth = _months[_selectedMonthIndex];
    final photos = _photosByMonth[currentMonth] ?? [];
    final monthIndex = _monthNames.indexOf(currentMonth) + 1;
    final data = _monthData[monthIndex]!;

    return Column(
      children: [
        // Month Header
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
          child: Row(
            children: [
              Text(data['emoji'] as String, style: const TextStyle(fontSize: 32)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$currentMonth ${AppConstants.reviewYear}',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      '${photos.length} memories • ${data['season']}',
                      style: const TextStyle(color: Colors.white60, fontSize: 13),
                    ),
                  ],
                ),
              ),
              // Navigation arrows
              Row(
                children: [
                  IconButton(
                    onPressed: _selectedMonthIndex > 0
                        ? () => _scrollToMonth(_selectedMonthIndex - 1)
                        : null,
                    icon: Icon(
                      Icons.arrow_back_ios,
                      color: _selectedMonthIndex > 0 ? Colors.white : Colors.white24,
                      size: 20,
                    ),
                  ),
                  IconButton(
                    onPressed: _selectedMonthIndex < _months.length - 1
                        ? () => _scrollToMonth(_selectedMonthIndex + 1)
                        : null,
                    icon: Icon(
                      Icons.arrow_forward_ios,
                      color: _selectedMonthIndex < _months.length - 1 ? Colors.white : Colors.white24,
                      size: 20,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        
        // Main photo view
        Expanded(
          flex: 3,
          child: Container(
            margin: const EdgeInsets.symmetric(horizontal: 20),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: (data['color'] as Color).withOpacity( 0.3),
                  blurRadius: 20,
                  spreadRadius: 2,
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_selectedPhotoData != null)
                    FadeTransition(
                      opacity: _fadeAnimation,
                      child: Image.memory(
                        _selectedPhotoData!,
                        fit: BoxFit.cover,
                      ),
                    )
                  else
                    Container(
                      color: Colors.black26,
                      child: const Center(
                        child: CircularProgressIndicator(color: Colors.white54),
                      ),
                    ),
                  
                  // Date overlay
                  if (_selectedPhoto != null)
                    Positioned(
                      bottom: 0,
                      left: 0,
                      right: 0,
                      child: Container(
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withOpacity( 0.7),
                            ],
                          ),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.calendar_today, color: Colors.white70, size: 16),
                            const SizedBox(width: 8),
                            Text(
                              _formatDate(_selectedPhoto!.createDateTime),
                              style: const TextStyle(color: Colors.white, fontSize: 14),
                            ),
                            const Spacer(),
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity( 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                _getTimeAgo(_selectedPhoto!.createDateTime),
                                style: const TextStyle(color: Colors.white70, fontSize: 12),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                ],
              ),
            ),
          ),
        ),
        
        const SizedBox(height: 16),
        
        // Photo strip
        SizedBox(
          height: 80,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 20),
            itemCount: photos.length,
            itemBuilder: (context, index) {
              final photo = photos[index];
              final isSelected = _selectedPhoto?.id == photo.id;
              
              return GestureDetector(
                onTap: () => _selectPhoto(photo),
                child: FutureBuilder<Uint8List?>(
                  future: photo.thumbnailDataWithSize(const ThumbnailSize.square(150)),
                  builder: (context, snapshot) {
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 70,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: isSelected
                            ? Border.all(color: data['color'] as Color, width: 3)
                            : null,
                        boxShadow: isSelected
                            ? [BoxShadow(color: (data['color'] as Color).withOpacity( 0.5), blurRadius: 8)]
                            : null,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(isSelected ? 7 : 10),
                        child: snapshot.hasData && snapshot.data != null
                            ? Image.memory(
                                snapshot.data!,
                                fit: BoxFit.cover,
                              )
                            : Container(
                                color: Colors.white.withOpacity( 0.1),
                                child: const Center(
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
        
        const SizedBox(height: 16),
      ],
    );
  }

  String _formatDate(DateTime date) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    return '${weekdays[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String _getTimeAgo(DateTime date) {
    final now = DateTime.now();
    final diff = now.difference(date);
    
    if (diff.inDays > 365) {
      final years = (diff.inDays / 365).floor();
      return '$years year${years > 1 ? 's' : ''} ago';
    } else if (diff.inDays > 30) {
      final months = (diff.inDays / 30).floor();
      return '$months month${months > 1 ? 's' : ''} ago';
    } else if (diff.inDays > 0) {
      return '${diff.inDays} day${diff.inDays > 1 ? 's' : ''} ago';
    } else if (diff.inHours > 0) {
      return '${diff.inHours} hour${diff.inHours > 1 ? 's' : ''} ago';
    } else {
      return 'Just now';
    }
  }
}
