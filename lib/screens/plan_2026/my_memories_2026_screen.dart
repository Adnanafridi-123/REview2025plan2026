import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:intl/intl.dart';
import '../../utils/app_theme.dart';
import '../../widgets/beautiful_back_button.dart';

class MyMemories2026Screen extends StatefulWidget {
  const MyMemories2026Screen({super.key});

  @override
  State<MyMemories2026Screen> createState() => _MyMemories2026ScreenState();
}

class _MyMemories2026ScreenState extends State<MyMemories2026Screen> {
  bool _isLoading = true;
  Map<String, List<AssetEntity>> _photosByMonth = {};
  final List<String> _months = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];
  int _totalPhotos = 0;
  String? _selectedMonth;

  @override
  void initState() {
    super.initState();
    _loadPhotos();
  }

  Future<void> _loadPhotos() async {
    final permission = await PhotoManager.requestPermissionExtend();
    if (!permission.isAuth) {
      if (mounted) {
        setState(() => _isLoading = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Photo permission required'), backgroundColor: Colors.red),
        );
      }
      return;
    }

    try {
      // Get photos from 2026 only
      final startOf2026 = DateTime(2026, 1, 1);
      final endOf2026 = DateTime(2026, 12, 31, 23, 59, 59);
      
      final FilterOptionGroup filterOption = FilterOptionGroup(
        createTimeCond: DateTimeCond(
          min: startOf2026,
          max: endOf2026,
        ),
        orders: [const OrderOption(type: OrderOptionType.createDate, asc: false)],
      );

      final List<AssetPathEntity> albums = await PhotoManager.getAssetPathList(
        type: RequestType.image,
        filterOption: filterOption,
      );

      Map<String, List<AssetEntity>> photosByMonth = {};
      int total = 0;

      for (final album in albums) {
        final assets = await album.getAssetListRange(start: 0, end: await album.assetCountAsync);
        
        for (final asset in assets) {
          final date = asset.createDateTime;
          if (date.year == 2026) {
            final monthName = _months[date.month - 1];
            photosByMonth.putIfAbsent(monthName, () => []);
            photosByMonth[monthName]!.add(asset);
            total++;
          }
        }
      }

      // Sort photos within each month by date
      for (final month in photosByMonth.keys) {
        photosByMonth[month]!.sort((a, b) => b.createDateTime.compareTo(a.createDateTime));
      }

      if (mounted) {
        setState(() {
          _photosByMonth = photosByMonth;
          _totalPhotos = total;
          _isLoading = false;
        });
      }
    } catch (e) {
      debugPrint('Error loading photos: $e');
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              _buildAppBar(),
              Expanded(
                child: _isLoading
                    ? _buildLoadingView()
                    : _totalPhotos == 0
                        ? _buildEmptyView()
                        : _selectedMonth != null
                            ? _buildMonthPhotos()
                            : _buildMonthGrid(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          _selectedMonth != null
              ? GestureDetector(
                  onTap: () => setState(() => _selectedMonth = null),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity( 0.2),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.arrow_back, color: Colors.white),
                  ),
                )
              : const BeautifulBackButton(),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _selectedMonth ?? 'My Memories 2026',
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                Text(
                  _selectedMonth != null
                      ? '${_photosByMonth[_selectedMonth]?.length ?? 0} photos'
                      : '$_totalPhotos photos captured',
                  style: TextStyle(
                    fontSize: 12,
                    color: Colors.white.withOpacity( 0.7),
                  ),
                ),
              ],
            ),
          ),
          // Refresh button
          GestureDetector(
            onTap: () {
              setState(() => _isLoading = true);
              _loadPhotos();
            },
            child: Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity( 0.2),
                borderRadius: BorderRadius.circular(12),
              ),
              child: const Icon(Icons.refresh, color: Colors.white, size: 22),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingView() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          CircularProgressIndicator(color: Color(0xFFFFD700)),
          SizedBox(height: 16),
          Text(
            'Loading 2026 memories...',
            style: TextStyle(color: Colors.white70),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity( 0.1),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.photo_camera,
              size: 64,
              color: Colors.white54,
            ),
          ),
          const SizedBox(height: 24),
          const Text(
            'No 2026 Photos Yet',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Photos you take in 2026 will appear here\nautomatically organized by month',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withOpacity( 0.7),
            ),
          ),
          const SizedBox(height: 32),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFFFF6B6B), Color(0xFFFFE66D)],
              ),
              borderRadius: BorderRadius.circular(25),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.auto_awesome, color: Colors.white),
                SizedBox(width: 8),
                Text(
                  'Start capturing memories!',
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthGrid() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // Stats Card
        Container(
          padding: const EdgeInsets.all(20),
          margin: const EdgeInsets.only(bottom: 20),
          decoration: BoxDecoration(
            gradient: const LinearGradient(
              colors: [Color(0xFF667eea), Color(0xFF764ba2)],
            ),
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      '📸 2026 Stats',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      '$_totalPhotos Total Photos',
                      style: const TextStyle(color: Colors.white70),
                    ),
                    Text(
                      '${_photosByMonth.length} Months with photos',
                      style: const TextStyle(color: Colors.white70),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity( 0.2),
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Text(
                  '${DateTime.now().year == 2026 ? DateTime.now().month : 0}/12',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
        ),
        
        // Month Cards
        ..._months.map((month) {
          final photos = _photosByMonth[month] ?? [];
          final hasPhotos = photos.isNotEmpty;
          
          return GestureDetector(
            onTap: hasPhotos ? () => setState(() => _selectedMonth = month) : null,
            child: Container(
              margin: const EdgeInsets.only(bottom: 12),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: hasPhotos
                    ? LinearGradient(
                        colors: [
                          _getMonthColor(month),
                          _getMonthColor(month).withOpacity( 0.7),
                        ],
                      )
                    : null,
                color: hasPhotos ? null : Colors.white.withOpacity( 0.05),
                borderRadius: BorderRadius.circular(16),
                border: hasPhotos
                    ? null
                    : Border.all(color: Colors.white.withOpacity( 0.1)),
              ),
              child: Row(
                children: [
                  Container(
                    width: 50,
                    height: 50,
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity( hasPhotos ? 0.25 : 0.1),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Center(
                      child: Text(
                        _getMonthEmoji(month),
                        style: const TextStyle(fontSize: 24),
                      ),
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          month,
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: hasPhotos ? Colors.white : Colors.white38,
                          ),
                        ),
                        Text(
                          hasPhotos ? '${photos.length} photos' : 'No photos yet',
                          style: TextStyle(
                            fontSize: 13,
                            color: hasPhotos ? Colors.white70 : Colors.white24,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (hasPhotos)
                    const Icon(Icons.arrow_forward_ios, color: Colors.white54, size: 16),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _buildMonthPhotos() {
    final photos = _photosByMonth[_selectedMonth] ?? [];
    
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 4,
        mainAxisSpacing: 4,
      ),
      itemCount: photos.length,
      itemBuilder: (context, index) {
        return FutureBuilder<Uint8List?>(
          future: photos[index].thumbnailDataWithSize(const ThumbnailSize(200, 200)),
          builder: (context, snapshot) {
            if (snapshot.hasData && snapshot.data != null) {
              return GestureDetector(
                onTap: () => _showPhotoDetail(photos[index]),
                child: Container(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(8),
                    image: DecorationImage(
                      image: MemoryImage(snapshot.data!),
                      fit: BoxFit.cover,
                    ),
                  ),
                ),
              );
            }
            return Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity( 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: const Center(
                child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white54),
              ),
            );
          },
        );
      },
    );
  }

  void _showPhotoDetail(AssetEntity photo) async {
    final file = await photo.file;
    if (file == null || !mounted) return;
    
    showDialog(
      context: context,
      builder: (context) => Dialog(
        backgroundColor: Colors.transparent,
        insetPadding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Image.file(
                file,
                fit: BoxFit.contain,
                width: double.infinity,
              ),
            ),
            const SizedBox(height: 16),
            Container(
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity( 0.8),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.calendar_today, color: Colors.white54, size: 16),
                  const SizedBox(width: 8),
                  Text(
                    DateFormat('MMMM d, yyyy • h:mm a').format(photo.createDateTime),
                    style: const TextStyle(color: Colors.white),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            GestureDetector(
              onTap: () => Navigator.pop(context),
              child: Container(
                padding: const EdgeInsets.all(12),
                decoration: const BoxDecoration(
                  color: Colors.white24,
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.close, color: Colors.white),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Color _getMonthColor(String month) {
    final colors = {
      'January': const Color(0xFF3B82F6),
      'February': const Color(0xFFEC4899),
      'March': const Color(0xFF10B981),
      'April': const Color(0xFF8B5CF6),
      'May': const Color(0xFFF59E0B),
      'June': const Color(0xFFEF4444),
      'July': const Color(0xFF06B6D4),
      'August': const Color(0xFFF97316),
      'September': const Color(0xFF84CC16),
      'October': const Color(0xFFA855F7),
      'November': const Color(0xFF6366F1),
      'December': const Color(0xFF14B8A6),
    };
    return colors[month] ?? const Color(0xFF6366F1);
  }

  String _getMonthEmoji(String month) {
    final emojis = {
      'January': '❄️',
      'February': '💕',
      'March': '🌸',
      'April': '🌷',
      'May': '🌺',
      'June': '☀️',
      'July': '🏖️',
      'August': '🌻',
      'September': '🍂',
      'October': '🎃',
      'November': '🍁',
      'December': '🎄',
    };
    return emojis[month] ?? '📅';
  }
}
