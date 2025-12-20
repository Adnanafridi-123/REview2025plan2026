import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../widgets/beautiful_back_button.dart';
import '../../widgets/lottie_animations.dart';
import '../../utils/constants.dart';

/// Year Stats Screen
/// Beautiful statistics and visualizations of your year
class YearStatsScreen extends StatefulWidget {
  const YearStatsScreen({super.key});

  @override
  State<YearStatsScreen> createState() => _YearStatsScreenState();
}

class _YearStatsScreenState extends State<YearStatsScreen>
    with TickerProviderStateMixin {
  bool _isLoading = true;
  
  // Stats data
  int _totalPhotos = 0;
  int _totalVideos = 0;
  Map<int, int> _photosByMonth = {};
  Map<int, int> _photosByWeekday = {};
  int _busiestMonth = 1;
  int _busiestWeekday = 1;
  String _firstPhotoDate = '';
  String _lastPhotoDate = '';
  int _daysWithPhotos = 0;
  double _avgPhotosPerDay = 0;

  late AnimationController _animController;
  late Animation<double> _scaleAnimation;

  final List<String> _monthNames = [
    'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
    'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'
  ];

  final List<String> _weekdayNames = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];

  final List<Color> _monthColors = [
    Color(0xFF667eea), Color(0xFFf093fb), Color(0xFF4facfe),
    Color(0xFF43e97b), Color(0xFFfa709a), Color(0xFFf7971e),
    Color(0xFF11998e), Color(0xFF00c6ff), Color(0xFFf2994a),
    Color(0xFFeb3349), Color(0xFFDA22FF), Color(0xFF1a2a6c),
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.elasticOut),
    );
    _loadStats();
  }

  @override
  void dispose() {
    _animController.dispose();
    super.dispose();
  }

  Future<void> _loadStats() async {
    try {
      final permission = await PhotoManager.requestPermissionExtend();
      if (!permission.isAuth) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      // Load photos
      final photoAlbums = await PhotoManager.getAssetPathList(
        type: RequestType.image,
        filterOption: FilterOptionGroup(
          createTimeCond: DateTimeCond(
            min: AppConstants.reviewYearStart,
            max: AppConstants.reviewYearEnd,
          ),
        ),
      );

      // Load videos
      final videoAlbums = await PhotoManager.getAssetPathList(
        type: RequestType.video,
        filterOption: FilterOptionGroup(
          createTimeCond: DateTimeCond(
            min: AppConstants.reviewYearStart,
            max: AppConstants.reviewYearEnd,
          ),
        ),
      );

      // Process photos
      Set<String> seenIds = {};
      Map<int, int> byMonth = {};
      Map<int, int> byWeekday = {};
      Set<String> daysWithPhotos = {};
      DateTime? firstDate;
      DateTime? lastDate;

      if (photoAlbums.isNotEmpty) {
        final count = await photoAlbums.first.assetCountAsync;
        final assets = await photoAlbums.first.getAssetListRange(start: 0, end: count);

        for (final asset in assets) {
          if (seenIds.contains(asset.id)) continue;
          if (asset.createDateTime.year != AppConstants.reviewYear) continue;
          seenIds.add(asset.id);

          final date = asset.createDateTime;
          
          // By month
          byMonth[date.month] = (byMonth[date.month] ?? 0) + 1;
          
          // By weekday
          byWeekday[date.weekday] = (byWeekday[date.weekday] ?? 0) + 1;
          
          // Track unique days
          daysWithPhotos.add('${date.year}-${date.month}-${date.day}');
          
          // Track first/last
          if (firstDate == null || date.isBefore(firstDate)) {
            firstDate = date;
          }
          if (lastDate == null || date.isAfter(lastDate)) {
            lastDate = date;
          }
        }
      }

      // Process videos
      int videoCount = 0;
      if (videoAlbums.isNotEmpty) {
        final count = await videoAlbums.first.assetCountAsync;
        final assets = await videoAlbums.first.getAssetListRange(start: 0, end: count);
        for (final asset in assets) {
          if (asset.createDateTime.year == AppConstants.reviewYear) {
            videoCount++;
          }
        }
      }

      // Find busiest month and weekday
      int busiestMonth = 1;
      int busiestMonthCount = 0;
      for (final entry in byMonth.entries) {
        if (entry.value > busiestMonthCount) {
          busiestMonthCount = entry.value;
          busiestMonth = entry.key;
        }
      }

      int busiestWeekday = 1;
      int busiestWeekdayCount = 0;
      for (final entry in byWeekday.entries) {
        if (entry.value > busiestWeekdayCount) {
          busiestWeekdayCount = entry.value;
          busiestWeekday = entry.key;
        }
      }

      if (mounted) {
        setState(() {
          _totalPhotos = seenIds.length;
          _totalVideos = videoCount;
          _photosByMonth = byMonth;
          _photosByWeekday = byWeekday;
          _busiestMonth = busiestMonth;
          _busiestWeekday = busiestWeekday;
          _daysWithPhotos = daysWithPhotos.length;
          _avgPhotosPerDay = daysWithPhotos.isNotEmpty 
              ? seenIds.length / daysWithPhotos.length 
              : 0;
          _firstPhotoDate = firstDate != null ? _formatDate(firstDate) : 'N/A';
          _lastPhotoDate = lastDate != null ? _formatDate(lastDate) : 'N/A';
          _isLoading = false;
        });
        _animController.forward();
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _formatDate(DateTime date) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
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
          child: _isLoading ? _buildLoading() : _buildContent(),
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
            'Calculating your stats...',
            style: TextStyle(color: Colors.white, fontSize: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildContent() {
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                _buildOverviewCards(),
                const SizedBox(height: 24),
                _buildMonthlyChart(),
                const SizedBox(height: 24),
                _buildWeekdayChart(),
                const SizedBox(height: 24),
                _buildInsights(),
                const SizedBox(height: 40),
              ],
            ),
          ),
        ),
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
                  '${AppConstants.reviewYear} Stats',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'Your year in numbers',
                  style: TextStyle(color: Colors.white60, fontSize: 13),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildOverviewCards() {
    return ScaleTransition(
      scale: _scaleAnimation,
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _buildStatCard('📸', 'Photos', _totalPhotos.toString(), const Color(0xFF667eea))),
              const SizedBox(width: 12),
              Expanded(child: _buildStatCard('🎬', 'Videos', _totalVideos.toString(), const Color(0xFFf093fb))),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(child: _buildStatCard('📅', 'Days Active', _daysWithPhotos.toString(), const Color(0xFF11998e))),
              const SizedBox(width: 12),
              Expanded(child: _buildStatCard('📊', 'Avg/Day', _avgPhotosPerDay.toStringAsFixed(1), const Color(0xFFf7971e))),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatCard(String emoji, String label, String value, Color color) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color.withOpacity( 0.3), color.withOpacity( 0.1)],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity( 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(emoji, style: const TextStyle(fontSize: 28)),
          const SizedBox(height: 8),
          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthlyChart() {
    // Find max value for scaling
    int maxValue = 1;
    for (final value in _photosByMonth.values) {
      if (value > maxValue) maxValue = value;
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity( 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity( 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('📅', style: TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              const Text(
                'Photos by Month',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          SizedBox(
            height: 200,
            child: BarChart(
              BarChartData(
                alignment: BarChartAlignment.spaceAround,
                maxY: maxValue.toDouble() * 1.2,
                barTouchData: BarTouchData(
                  touchTooltipData: BarTouchTooltipData(
                    tooltipBgColor: const Color(0xFF1a1a2e),
                    getTooltipItem: (group, groupIndex, rod, rodIndex) {
                      return BarTooltipItem(
                        '${_monthNames[group.x]}\n${rod.toY.toInt()} photos',
                        const TextStyle(color: Colors.white, fontSize: 12),
                      );
                    },
                  ),
                ),
                titlesData: FlTitlesData(
                  show: true,
                  bottomTitles: AxisTitles(
                    sideTitles: SideTitles(
                      showTitles: true,
                      getTitlesWidget: (value, meta) {
                        return Padding(
                          padding: const EdgeInsets.only(top: 8),
                          child: Text(
                            _monthNames[value.toInt()],
                            style: const TextStyle(color: Colors.white54, fontSize: 10),
                          ),
                        );
                      },
                    ),
                  ),
                  leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                  rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                ),
                borderData: FlBorderData(show: false),
                gridData: const FlGridData(show: false),
                barGroups: List.generate(12, (index) {
                  final count = _photosByMonth[index + 1] ?? 0;
                  return BarChartGroupData(
                    x: index,
                    barRods: [
                      BarChartRodData(
                        toY: count.toDouble(),
                        color: _monthColors[index],
                        width: 16,
                        borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
                        backDrawRodData: BackgroundBarChartRodData(
                          show: true,
                          toY: maxValue.toDouble() * 1.2,
                          color: Colors.white.withOpacity( 0.05),
                        ),
                      ),
                    ],
                  );
                }),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildWeekdayChart() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity( 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity( 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text('📊', style: TextStyle(fontSize: 24)),
              const SizedBox(width: 12),
              const Text(
                'Photos by Weekday',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          ...List.generate(7, (index) {
            final weekday = index + 1;
            final count = _photosByWeekday[weekday] ?? 0;
            final maxCount = _photosByWeekday.values.isEmpty 
                ? 1 
                : _photosByWeekday.values.reduce((a, b) => a > b ? a : b);
            final progress = maxCount > 0 ? count / maxCount : 0.0;
            final isBusiest = weekday == _busiestWeekday;
            
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                children: [
                  SizedBox(
                    width: 40,
                    child: Text(
                      _weekdayNames[index],
                      style: TextStyle(
                        color: isBusiest ? const Color(0xFFFFD700) : Colors.white70,
                        fontWeight: isBusiest ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                  Expanded(
                    child: Stack(
                      children: [
                        Container(
                          height: 24,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity( 0.1),
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 800),
                          curve: Curves.easeOutCubic,
                          height: 24,
                          width: (MediaQuery.of(context).size.width - 140) * progress,
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: isBusiest
                                  ? [const Color(0xFFFFD700), const Color(0xFFFFA500)]
                                  : [const Color(0xFF667eea), const Color(0xFF764ba2)],
                            ),
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  SizedBox(
                    width: 40,
                    child: Text(
                      '$count',
                      style: TextStyle(
                        color: isBusiest ? const Color(0xFFFFD700) : Colors.white,
                        fontWeight: FontWeight.bold,
                      ),
                      textAlign: TextAlign.right,
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildInsights() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            const Color(0xFF667eea).withOpacity( 0.3),
            const Color(0xFF764ba2).withOpacity( 0.2),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFF667eea).withOpacity( 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Text('💡', style: TextStyle(fontSize: 24)),
              SizedBox(width: 12),
              Text(
                'Insights',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          _buildInsightRow('🏆', 'Busiest Month', _monthNames[_busiestMonth - 1]),
          _buildInsightRow('📅', 'Favorite Day', _weekdayNames[_busiestWeekday - 1]),
          _buildInsightRow('📸', 'First Memory', _firstPhotoDate),
          _buildInsightRow('🎬', 'Latest Memory', _lastPhotoDate),
          _buildInsightRow('⭐', 'Total Memories', '${_totalPhotos + _totalVideos}'),
        ],
      ),
    );
  }

  Widget _buildInsightRow(String emoji, String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Text(emoji, style: const TextStyle(fontSize: 20)),
          const SizedBox(width: 12),
          Text(
            label,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const Spacer(),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity( 0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              value,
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
}
