import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../utils/app_theme.dart';
import '../utils/ux_helpers.dart';
import '../providers/app_provider.dart';
import '../providers/media_cache_provider.dart';
import 'review_2025/review_menu_screen.dart';
import 'plan_2026/plan_menu_screen.dart';
import 'settings_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final MediaCacheProvider _mediaCache = MediaCacheProvider();
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadRealData();
  }

  Future<void> _loadRealData() async {
    await _mediaCache.loadPhotos();
    await _mediaCache.loadVideos();
    if (mounted) {
      setState(() => _isLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Consumer<AppProvider>(
      builder: (context, provider, _) {
        final isDarkMode = provider.isDarkMode;
        
        return Scaffold(
          backgroundColor: isDarkMode ? const Color(0xFF1A1A2E) : AppTheme.bgTop,
          body: Container(
            decoration: BoxDecoration(
              gradient: isDarkMode 
                  ? const LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [Color(0xFF1A1A2E), Color(0xFF16213E), Color(0xFF0F3460)],
                    )
                  : AppTheme.backgroundGradient,
            ),
            child: SafeArea(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // ===== FIXED HEADER (Not scrollable) =====
                  Padding(
                    padding: EdgeInsets.fromLTRB(18.w, 18.h, 18.w, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Top Header Row with Dark/Light Mode Toggle and Settings
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              'Your 2025',
                              style: TextStyle(
                                fontSize: 13.sp,
                                color: Colors.white.withOpacity( 0.7),
                              ),
                            ),
                            Row(
                              children: [
                                // Settings Button
                                TapScaleButton(
                                  onTap: () => Navigator.push(
                                    context,
                                    UXHelpers.slideRightRoute(const SettingsScreen()),
                                  ),
                                  child: Container(
                                    padding: EdgeInsets.all(10.w),
                                    decoration: BoxDecoration(
                                      color: Colors.white.withOpacity( 0.15),
                                      borderRadius: BorderRadius.circular(12.r),
                                    ),
                                    child: Icon(
                                      Icons.settings_outlined,
                                      color: Colors.white,
                                      size: 20.sp,
                                    ),
                                  ),
                                ),
                                SizedBox(width: 10.w),
                                // Dark/Light Mode Toggle Button
                                TapScaleButton(
                                  onTap: () {
                                    UXHelpers.lightTap();
                                    provider.toggleDarkMode();
                                  },
                              child: Container(
                                padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
                                decoration: BoxDecoration(
                                  color: isDarkMode 
                                      ? const Color(0xFFFFD700).withOpacity( 0.2)
                                      : Colors.white.withOpacity( 0.15),
                                  borderRadius: BorderRadius.circular(20.r),
                                  border: Border.all(
                                    color: isDarkMode 
                                        ? const Color(0xFFFFD700).withOpacity( 0.5)
                                        : Colors.white.withOpacity( 0.3),
                                    width: 1.5,
                                  ),
                                ),
                                child: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    Icon(
                                      isDarkMode 
                                          ? Icons.light_mode 
                                          : Icons.dark_mode,
                                      color: isDarkMode 
                                          ? const Color(0xFFFFD700) 
                                          : Colors.white,
                                      size: 18.sp,
                                    ),
                                    SizedBox(width: 6.w),
                                    Text(
                                      isDarkMode ? 'Light' : 'Dark',
                                      style: TextStyle(
                                        color: isDarkMode 
                                            ? const Color(0xFFFFD700)
                                            : Colors.white,
                                        fontWeight: FontWeight.w600,
                                        fontSize: 12.sp,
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
                        SizedBox(height: 6.h),
                        // Main Title - App Name (FIXED - won't scroll)
                        Text(
                          'Review 2025',
                          style: TextStyle(
                            fontSize: 32.sp,
                            fontWeight: FontWeight.bold,
                            color: isDarkMode ? const Color(0xFFFFD700) : AppTheme.textYellow,
                          ),
                        ),
                        Text(
                          '& Plan 2026',
                          style: TextStyle(
                            fontSize: 28.sp,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        SizedBox(height: 4.h),
                        // Subtitle
                        Text(
                          'Reflect on your memories & plan your future',
                          style: TextStyle(
                            fontSize: 13.sp,
                            color: Colors.white.withOpacity( 0.8),
                          ),
                        ),
                      ],
                    ),
                  ),
                  
                  SizedBox(height: 18.h),
                  
                  // ===== SCROLLABLE CONTENT =====
                  Expanded(
                    child: SingleChildScrollView(
                      physics: const BouncingScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(18.w, 0, 18.w, 18.h),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Review 2025 Card
                          _buildReview2025Card(context, isDarkMode),
                          SizedBox(height: 14.h),
                          
                          // Plan 2026 Card
                          _buildPlan2026Card(context, isDarkMode),
                          SizedBox(height: 20.h),
                          
                          // Quick Stats Section - Real Data
                          _buildQuickStatsSection(context, isDarkMode, provider),
                          SizedBox(height: 16.h),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  // Review 2025 Card - Pink gradient with camera icon
  Widget _buildReview2025Card(BuildContext context, bool isDarkMode) {
    return TapScaleButton(
      onTap: () => Navigator.push(
        context,
        UXHelpers.slideRightRoute(const ReviewMenuScreen()),
      ),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(18.w),
        decoration: BoxDecoration(
          gradient: isDarkMode 
              ? const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0xFFB8405E), Color(0xFFEE6F57)],
                )
              : const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0xFFE8A0B5), Color(0xFFF5C5D0)],
                ),
          borderRadius: BorderRadius.circular(22.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity( 0.2),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            // Camera Icon Box
            Container(
              width: 60.w,
              height: 60.w,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Center(
                child: Text('📸', style: TextStyle(fontSize: 32.sp)),
              ),
            ),
            SizedBox(width: 16.w),
            // Text Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Review',
                    style: TextStyle(
                      fontSize: 22.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  Text(
                    '2025',
                    style: TextStyle(
                      fontSize: 22.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    'Explore your memories',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: Colors.white.withOpacity( 0.9),
                    ),
                  ),
                ],
              ),
            ),
            // Arrow Button
            Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity( 0.3),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Icon(
                Icons.arrow_forward,
                color: Colors.white,
                size: 20.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Plan 2026 Card - Green gradient with target icon
  Widget _buildPlan2026Card(BuildContext context, bool isDarkMode) {
    return TapScaleButton(
      onTap: () => Navigator.push(
        context,
        UXHelpers.slideRightRoute(const PlanMenuScreen()),
      ),
      child: Container(
        width: double.infinity,
        padding: EdgeInsets.all(18.w),
        decoration: BoxDecoration(
          gradient: isDarkMode 
              ? const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0xFF00917C), Color(0xFF00C9A7)],
                )
              : const LinearGradient(
                  begin: Alignment.centerLeft,
                  end: Alignment.centerRight,
                  colors: [Color(0xFF4ECDC4), Color(0xFF7BDDC8)],
                ),
          borderRadius: BorderRadius.circular(22.r),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity( 0.2),
              blurRadius: 15,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Row(
          children: [
            // Target Icon Box
            Container(
              width: 60.w,
              height: 60.w,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14.r),
              ),
              child: Center(
                child: Text('🎯', style: TextStyle(fontSize: 32.sp)),
              ),
            ),
            SizedBox(width: 16.w),
            // Text Content
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Plan 2026',
                    style: TextStyle(
                      fontSize: 22.sp,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  SizedBox(height: 3.h),
                  Text(
                    'Set goals & build habits',
                    style: TextStyle(
                      fontSize: 12.sp,
                      color: Colors.white.withOpacity( 0.9),
                    ),
                  ),
                ],
              ),
            ),
            // Arrow Button
            Container(
              width: 40.w,
              height: 40.w,
              decoration: BoxDecoration(
                color: Colors.white.withOpacity( 0.3),
                borderRadius: BorderRadius.circular(10.r),
              ),
              child: Icon(
                Icons.arrow_forward,
                color: Colors.white,
                size: 20.sp,
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Quick Stats Section - 2x2 Grid with REAL DATA
  Widget _buildQuickStatsSection(BuildContext context, bool isDarkMode, AppProvider provider) {
    // Use real data from MediaCacheProvider
    final realPhotos = _mediaCache.totalPhotos;
    final realVideos = _mediaCache.totalVideos;
    final habitsCount = provider.totalHabits;
    final goalsCount = provider.totalGoals;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Header Row
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                const Text(
                  'Quick Stats',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(width: 6),
                if (_isLoading)
                  const SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: Colors.white,
                    ),
                  )
                else
                  Icon(
                    Icons.check_circle,
                    color: Colors.greenAccent.withOpacity( 0.8),
                    size: 18,
                  ),
              ],
            ),
            // Year Badge
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity( 0.15),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                '2025',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 16),
        
        // Stats Grid - 2x2 with REAL DATA
        Column(
          children: [
            // First Row - Photos & Videos (Real from Gallery)
            Row(
              children: [
                Expanded(
                  child: _QuickStatCard(
                    icon: Icons.photo_library,
                    iconColor: const Color(0xFFFF7B9C),
                    label: 'Photos',
                    count: realPhotos,
                    isDarkMode: isDarkMode,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickStatCard(
                    icon: Icons.videocam,
                    iconColor: const Color(0xFF4ECDC4),
                    label: 'Videos',
                    count: realVideos,
                    isDarkMode: isDarkMode,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 12),
            // Second Row - Journal & Goals (Real from App)
            Row(
              children: [
                Expanded(
                  child: _QuickStatCard(
                    icon: Icons.refresh,
                    iconColor: const Color(0xFFFF9F43),
                    label: 'Habits',
                    count: habitsCount,
                    isDarkMode: isDarkMode,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _QuickStatCard(
                    icon: Icons.flag,
                    iconColor: const Color(0xFF26DE81),
                    label: 'Goals',
                    count: goalsCount,
                    isDarkMode: isDarkMode,
                  ),
                ),
              ],
            ),
          ],
        ),
      ],
    );
  }
}

// Quick Stat Card - Glass style
class _QuickStatCard extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final int count;
  final bool isDarkMode;

  const _QuickStatCard({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.count,
    required this.isDarkMode,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDarkMode 
            ? Colors.white.withOpacity( 0.08)
            : Colors.white.withOpacity( 0.12),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: Colors.white.withOpacity( 0.1),
          width: 1,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Icon
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: iconColor.withOpacity( 0.2),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: iconColor, size: 24),
          ),
          const SizedBox(height: 16),
          // Count
          Text(
            count.toString(),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 2),
          // Label
          Text(
            label,
            style: TextStyle(
              fontSize: 13,
              color: Colors.white.withOpacity( 0.7),
            ),
          ),
        ],
      ),
    );
  }
}
