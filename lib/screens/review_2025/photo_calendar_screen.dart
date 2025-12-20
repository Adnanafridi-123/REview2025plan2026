import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:table_calendar/table_calendar.dart';
import '../../widgets/beautiful_back_button.dart';
import '../../widgets/lottie_animations.dart';
import '../../utils/constants.dart';

/// Photo Calendar Screen
/// Calendar view showing photos on each day
class PhotoCalendarScreen extends StatefulWidget {
  const PhotoCalendarScreen({super.key});

  @override
  State<PhotoCalendarScreen> createState() => _PhotoCalendarScreenState();
}

class _PhotoCalendarScreenState extends State<PhotoCalendarScreen> {
  bool _isLoading = true;
  Map<DateTime, List<AssetEntity>> _photosByDate = {};
  DateTime _focusedDay = DateTime.now();
  DateTime? _selectedDay;
  List<AssetEntity> _selectedDayPhotos = [];
  Uint8List? _selectedPhotoData;
  AssetEntity? _viewingPhoto;
  CalendarFormat _calendarFormat = CalendarFormat.month;

  @override
  void initState() {
    super.initState();
    _selectedDay = DateTime.now();
    _loadPhotos();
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

      Map<DateTime, List<AssetEntity>> byDate = {};
      Set<String> seenIds = {};

      for (final asset in assets) {
        if (seenIds.contains(asset.id)) continue;
        if (asset.createDateTime.year != AppConstants.reviewYear) continue;
        seenIds.add(asset.id);

        final date = DateTime(
          asset.createDateTime.year,
          asset.createDateTime.month,
          asset.createDateTime.day,
        );
        byDate.putIfAbsent(date, () => []);
        byDate[date]!.add(asset);
      }

      // Sort photos within each day
      for (final date in byDate.keys) {
        byDate[date]!.sort((a, b) => a.createDateTime.compareTo(b.createDateTime));
      }

      if (mounted) {
        setState(() {
          _photosByDate = byDate;
          _isLoading = false;
          _updateSelectedDayPhotos();
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _updateSelectedDayPhotos() {
    if (_selectedDay != null) {
      final normalizedDay = DateTime(_selectedDay!.year, _selectedDay!.month, _selectedDay!.day);
      _selectedDayPhotos = _photosByDate[normalizedDay] ?? [];
    }
  }

  Future<void> _viewPhoto(AssetEntity photo) async {
    final data = await photo.thumbnailDataWithSize(
      const ThumbnailSize(1080, 1920),
      quality: 90,
    );
    
    if (mounted) {
      setState(() {
        _viewingPhoto = photo;
        _selectedPhotoData = data;
      });
    }
  }

  List<AssetEntity> _getEventsForDay(DateTime day) {
    final normalizedDay = DateTime(day.year, day.month, day.day);
    return _photosByDate[normalizedDay] ?? [];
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
          child: _isLoading
              ? _buildLoading()
              : _viewingPhoto != null
                  ? _buildPhotoView()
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
          const Text('Loading calendar...', style: TextStyle(color: Colors.white, fontSize: 18)),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      children: [
        _buildHeader(),
        _buildCalendar(),
        const SizedBox(height: 8),
        _buildSelectedDayInfo(),
        Expanded(child: _buildPhotoGrid()),
      ],
    );
  }

  Widget _buildHeader() {
    final totalPhotos = _photosByDate.values.fold<int>(0, (sum, list) => sum + list.length);
    final daysWithPhotos = _photosByDate.length;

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
                  'Photo Calendar',
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
                Text(
                  '$totalPhotos photos across $daysWithPhotos days',
                  style: const TextStyle(color: Colors.white60, fontSize: 13),
                ),
              ],
            ),
          ),
          // Format toggle
          GestureDetector(
            onTap: () {
              setState(() {
                _calendarFormat = _calendarFormat == CalendarFormat.month
                    ? CalendarFormat.twoWeeks
                    : CalendarFormat.month;
              });
              HapticFeedback.selectionClick();
            },
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity( 0.1),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Icon(
                _calendarFormat == CalendarFormat.month ? Icons.view_week : Icons.calendar_month,
                color: Colors.white,
                size: 20,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCalendar() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity( 0.05),
        borderRadius: BorderRadius.circular(16),
      ),
      child: TableCalendar<AssetEntity>(
        firstDay: AppConstants.reviewYearStart,
        lastDay: AppConstants.reviewYearEnd,
        focusedDay: _focusedDay,
        calendarFormat: _calendarFormat,
        selectedDayPredicate: (day) => isSameDay(_selectedDay, day),
        eventLoader: _getEventsForDay,
        startingDayOfWeek: StartingDayOfWeek.monday,
        calendarStyle: CalendarStyle(
          outsideDaysVisible: false,
          weekendTextStyle: const TextStyle(color: Colors.white70),
          defaultTextStyle: const TextStyle(color: Colors.white),
          todayDecoration: BoxDecoration(
            color: const Color(0xFF667eea).withOpacity( 0.5),
            shape: BoxShape.circle,
          ),
          selectedDecoration: const BoxDecoration(
            color: Color(0xFFf093fb),
            shape: BoxShape.circle,
          ),
          markerDecoration: const BoxDecoration(
            color: Color(0xFF4CD964),
            shape: BoxShape.circle,
          ),
          markersMaxCount: 3,
          markerSize: 6,
          markerMargin: const EdgeInsets.symmetric(horizontal: 1),
        ),
        headerStyle: const HeaderStyle(
          formatButtonVisible: false,
          titleCentered: true,
          titleTextStyle: TextStyle(color: Colors.white, fontSize: 17, fontWeight: FontWeight.bold),
          leftChevronIcon: Icon(Icons.chevron_left, color: Colors.white),
          rightChevronIcon: Icon(Icons.chevron_right, color: Colors.white),
        ),
        daysOfWeekStyle: const DaysOfWeekStyle(
          weekdayStyle: TextStyle(color: Colors.white54, fontSize: 12),
          weekendStyle: TextStyle(color: Colors.white54, fontSize: 12),
        ),
        onDaySelected: (selectedDay, focusedDay) {
          setState(() {
            _selectedDay = selectedDay;
            _focusedDay = focusedDay;
            _updateSelectedDayPhotos();
          });
          HapticFeedback.selectionClick();
        },
        onPageChanged: (focusedDay) {
          _focusedDay = focusedDay;
        },
      ),
    );
  }

  Widget _buildSelectedDayInfo() {
    if (_selectedDay == null) return const SizedBox.shrink();

    final photoCount = _selectedDayPhotos.length;
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final weekdays = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: photoCount > 0
              ? [const Color(0xFFf093fb).withOpacity( 0.3), const Color(0xFFf5576c).withOpacity( 0.2)]
              : [Colors.white.withOpacity( 0.1), Colors.white.withOpacity( 0.05)],
        ),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [
          Text(
            photoCount > 0 ? '📸' : '📅',
            style: const TextStyle(fontSize: 24),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '${weekdays[_selectedDay!.weekday - 1]}, ${_selectedDay!.day} ${months[_selectedDay!.month - 1]}',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                ),
                Text(
                  photoCount > 0 ? '$photoCount photo${photoCount > 1 ? 's' : ''}' : 'No photos on this day',
                  style: const TextStyle(color: Colors.white60, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoGrid() {
    if (_selectedDayPhotos.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.photo_library_outlined, size: 64, color: Colors.white.withOpacity( 0.3)),
            const SizedBox(height: 16),
            Text(
              'No photos on this day',
              style: TextStyle(color: Colors.white.withOpacity( 0.5), fontSize: 16),
            ),
          ],
        ),
      );
    }

    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 3,
        crossAxisSpacing: 8,
        mainAxisSpacing: 8,
      ),
      itemCount: _selectedDayPhotos.length,
      itemBuilder: (context, index) {
        final photo = _selectedDayPhotos[index];
        
        return GestureDetector(
          onTap: () => _viewPhoto(photo),
          child: FutureBuilder<Uint8List?>(
            future: photo.thumbnailDataWithSize(const ThumbnailSize.square(300)),
            builder: (context, snapshot) {
              return Container(
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(12),
                  color: Colors.white.withOpacity( 0.1),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: snapshot.hasData && snapshot.data != null
                      ? Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.memory(snapshot.data!, fit: BoxFit.cover),
                            Positioned(
                              bottom: 4,
                              right: 4,
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                                decoration: BoxDecoration(
                                  color: Colors.black.withOpacity( 0.6),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  '${photo.createDateTime.hour.toString().padLeft(2, '0')}:${photo.createDateTime.minute.toString().padLeft(2, '0')}',
                                  style: const TextStyle(color: Colors.white, fontSize: 10),
                                ),
                              ),
                            ),
                          ],
                        )
                      : const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                ),
              );
            },
          ),
        );
      },
    );
  }

  Widget _buildPhotoView() {
    return Stack(
      fit: StackFit.expand,
      children: [
        // Photo
        GestureDetector(
          onTap: () => setState(() {
            _viewingPhoto = null;
            _selectedPhotoData = null;
          }),
          child: _selectedPhotoData != null
              ? Image.memory(_selectedPhotoData!, fit: BoxFit.contain)
              : const Center(child: CircularProgressIndicator()),
        ),
        // Close button
        Positioned(
          top: 16,
          left: 16,
          child: GestureDetector(
            onTap: () => setState(() {
              _viewingPhoto = null;
              _selectedPhotoData = null;
            }),
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity( 0.5),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.close, color: Colors.white),
            ),
          ),
        ),
        // Photo info
        if (_viewingPhoto != null)
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [Colors.transparent, Colors.black.withOpacity( 0.8)],
                ),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _formatDateTime(_viewingPhoto!.createDateTime),
                    style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    '${_viewingPhoto!.width} x ${_viewingPhoto!.height}',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  String _formatDateTime(DateTime date) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    final weekdays = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    return '${weekdays[date.weekday - 1]}, ${date.day} ${months[date.month - 1]} ${date.year} at ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
  }
}
