import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';
import '../../widgets/beautiful_back_button.dart';
import '../../widgets/lottie_animations.dart';
import '../../utils/constants.dart';

/// Best Moments Screen
/// Auto-select top photos based on variety and distribution
class BestMomentsScreen extends StatefulWidget {
  const BestMomentsScreen({super.key});

  @override
  State<BestMomentsScreen> createState() => _BestMomentsScreenState();
}

class _BestMomentsScreenState extends State<BestMomentsScreen>
    with TickerProviderStateMixin {
  bool _isLoading = true;
  bool _isSelecting = false;
  List<AssetEntity> _allPhotos = [];
  List<AssetEntity> _bestMoments = [];
  Map<int, List<AssetEntity>> _photosByMonth = {};
  int _momentsCount = 12; // Default: one per month
  int _selectedIndex = 0;
  Uint8List? _selectedPhotoData;
  
  late AnimationController _cardController;
  late Animation<double> _cardAnimation;

  final List<Map<String, dynamic>> _presets = [
    {'name': 'Monthly Highlights', 'count': 12, 'icon': '📅', 'description': 'Best from each month'},
    {'name': 'Top 20', 'count': 20, 'icon': '⭐', 'description': 'Your finest moments'},
    {'name': 'Quarterly', 'count': 4, 'icon': '📊', 'description': 'One per quarter'},
    {'name': 'Weekly Best', 'count': 52, 'icon': '📆', 'description': 'Best of each week'},
    {'name': 'Top 50', 'count': 50, 'icon': '🏆', 'description': 'Expanded selection'},
  ];

  final List<String> _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  @override
  void initState() {
    super.initState();
    _cardController = AnimationController(
      duration: const Duration(milliseconds: 400),
      vsync: this,
    );
    _cardAnimation = CurvedAnimation(
      parent: _cardController,
      curve: Curves.easeOutBack,
    );
    _loadPhotos();
  }

  @override
  void dispose() {
    _cardController.dispose();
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

      Set<String> seenIds = {};
      List<AssetEntity> photos = [];
      Map<int, List<AssetEntity>> byMonth = {};

      for (final asset in assets) {
        if (seenIds.contains(asset.id)) continue;
        if (asset.createDateTime.year != AppConstants.reviewYear) continue;
        seenIds.add(asset.id);
        
        photos.add(asset);
        final month = asset.createDateTime.month;
        byMonth.putIfAbsent(month, () => []);
        byMonth[month]!.add(asset);
      }

      // Sort photos by date
      photos.sort((a, b) => a.createDateTime.compareTo(b.createDateTime));

      if (mounted) {
        setState(() {
          _allPhotos = photos;
          _photosByMonth = byMonth;
          _isLoading = false;
        });
        _selectBestMoments();
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _selectBestMoments() async {
    setState(() => _isSelecting = true);

    List<AssetEntity> selected = [];

    if (_momentsCount == 12) {
      // Monthly highlights - pick one from each month
      for (int month = 1; month <= 12; month++) {
        final monthPhotos = _photosByMonth[month] ?? [];
        if (monthPhotos.isNotEmpty) {
          // Pick middle photo (often more interesting than first/last)
          final middleIndex = monthPhotos.length ~/ 2;
          selected.add(monthPhotos[middleIndex]);
        }
      }
    } else if (_momentsCount == 4) {
      // Quarterly - pick best from each quarter
      for (int q = 0; q < 4; q++) {
        List<AssetEntity> quarterPhotos = [];
        for (int m = q * 3 + 1; m <= (q + 1) * 3; m++) {
          quarterPhotos.addAll(_photosByMonth[m] ?? []);
        }
        if (quarterPhotos.isNotEmpty) {
          final middleIndex = quarterPhotos.length ~/ 2;
          selected.add(quarterPhotos[middleIndex]);
        }
      }
    } else {
      // Distribute evenly across all photos
      if (_allPhotos.length <= _momentsCount) {
        selected = List.from(_allPhotos);
      } else {
        final step = _allPhotos.length / _momentsCount;
        for (int i = 0; i < _momentsCount; i++) {
          final index = (i * step).floor().clamp(0, _allPhotos.length - 1);
          selected.add(_allPhotos[index]);
        }
      }
    }

    // Load first photo
    if (selected.isNotEmpty) {
      final data = await selected[0].thumbnailDataWithSize(
        const ThumbnailSize(1080, 1920),
        quality: 90,
      );
      if (mounted) {
        setState(() {
          _selectedPhotoData = data;
        });
      }
    }

    if (mounted) {
      setState(() {
        _bestMoments = selected;
        _selectedIndex = 0;
        _isSelecting = false;
      });
      _cardController.forward(from: 0);
    }
  }

  Future<void> _selectPhoto(int index) async {
    if (index == _selectedIndex) return;

    final photo = _bestMoments[index];
    final data = await photo.thumbnailDataWithSize(
      const ThumbnailSize(1080, 1920),
      quality: 90,
    );

    if (mounted) {
      setState(() {
        _selectedIndex = index;
        _selectedPhotoData = data;
      });
      _cardController.forward(from: 0);
    }
    HapticFeedback.selectionClick();
  }

  void _changePreset(int count) {
    setState(() => _momentsCount = count);
    _selectBestMoments();
    HapticFeedback.mediumImpact();
  }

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
              ? _buildLoading()
              : _allPhotos.isEmpty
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
          const Text('Finding your best moments...', style: TextStyle(color: Colors.white, fontSize: 18)),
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
            title: 'No Photos Found',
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
        _buildPresetSelector(),
        Expanded(child: _buildMainView()),
        _buildThumbnailStrip(),
        const SizedBox(height: 16),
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
                const Text(
                  'Best Moments',
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
                Text(
                  '${_bestMoments.length} highlights from ${_allPhotos.length} photos',
                  style: const TextStyle(color: Colors.white60, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPresetSelector() {
    return SizedBox(
      height: 80,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _presets.length,
        itemBuilder: (context, index) {
          final preset = _presets[index];
          final isSelected = _momentsCount == preset['count'];
          
          return GestureDetector(
            onTap: () => _changePreset(preset['count'] as int),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 200),
              width: 100,
              margin: const EdgeInsets.only(right: 10),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              decoration: BoxDecoration(
                gradient: isSelected
                    ? const LinearGradient(colors: [Color(0xFFf093fb), Color(0xFFf5576c)])
                    : null,
                color: isSelected ? null : Colors.white.withOpacity(0.1),
                borderRadius: BorderRadius.circular(14),
                border: isSelected ? Border.all(color: Colors.white, width: 2) : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(preset['icon'] as String, style: const TextStyle(fontSize: 20)),
                  const SizedBox(height: 2),
                  Flexible(
                    child: Text(
                      preset['name'] as String,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                      textAlign: TextAlign.center,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  Text(
                    '${preset['count']}',
                    style: TextStyle(
                      color: Colors.white.withOpacity(0.7),
                      fontSize: 9,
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

  Widget _buildMainView() {
    if (_isSelecting || _bestMoments.isEmpty) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFFf093fb)),
      );
    }

    final photo = _bestMoments[_selectedIndex];
    final date = photo.createDateTime;

    return Container(
      margin: const EdgeInsets.all(16),
      child: ScaleTransition(
        scale: _cardAnimation,
        child: Stack(
          fit: StackFit.expand,
          children: [
            // Photo
            ClipRRect(
              borderRadius: BorderRadius.circular(24),
              child: _selectedPhotoData != null
                  ? Image.memory(_selectedPhotoData!, fit: BoxFit.cover)
                  : Container(
                      color: Colors.white.withOpacity(0.1),
                      child: const Center(child: CircularProgressIndicator()),
                    ),
            ),
            // Gradient overlay
            Positioned(
              bottom: 0,
              left: 0,
              right: 0,
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      Colors.transparent,
                      Colors.black.withOpacity(0.8),
                    ],
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: const Color(0xFFf093fb),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            '${_selectedIndex + 1}/${_bestMoments.length}',
                            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                          ),
                        ),
                        const Spacer(),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.2),
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Text(
                            _monthNames[date.month - 1],
                            style: const TextStyle(color: Colors.white, fontSize: 12),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '${date.day} ${_monthNames[date.month - 1]} ${date.year}',
                      style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}',
                      style: const TextStyle(color: Colors.white70, fontSize: 14),
                    ),
                  ],
                ),
              ),
            ),
            // Navigation arrows
            Positioned(
              left: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: _selectedIndex > 0
                    ? GestureDetector(
                        onTap: () => _selectPhoto(_selectedIndex - 1),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.5),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.chevron_left, color: Colors.white, size: 28),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
            Positioned(
              right: 8,
              top: 0,
              bottom: 0,
              child: Center(
                child: _selectedIndex < _bestMoments.length - 1
                    ? GestureDetector(
                        onTap: () => _selectPhoto(_selectedIndex + 1),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: BoxDecoration(
                            color: Colors.black.withOpacity(0.5),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.chevron_right, color: Colors.white, size: 28),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildThumbnailStrip() {
    if (_bestMoments.isEmpty) return const SizedBox.shrink();

    return SizedBox(
      height: 70,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _bestMoments.length,
        itemBuilder: (context, index) {
          final photo = _bestMoments[index];
          final isSelected = index == _selectedIndex;
          
          return GestureDetector(
            onTap: () => _selectPhoto(index),
            child: FutureBuilder<Uint8List?>(
              future: photo.thumbnailDataWithSize(const ThumbnailSize.square(150)),
              builder: (context, snapshot) {
                return AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  width: 60,
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    border: isSelected
                        ? Border.all(color: const Color(0xFFf093fb), width: 3)
                        : null,
                    boxShadow: isSelected
                        ? [BoxShadow(color: const Color(0xFFf093fb).withOpacity(0.5), blurRadius: 10)]
                        : null,
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(isSelected ? 7 : 10),
                    child: snapshot.hasData && snapshot.data != null
                        ? Image.memory(snapshot.data!, fit: BoxFit.cover)
                        : Container(
                            color: Colors.white.withOpacity(0.1),
                            child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                          ),
                  ),
                );
              },
            ),
          );
        },
      ),
    );
  }
}

