import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../widgets/beautiful_back_button.dart';
import '../../utils/ux_helpers.dart';
import 'auto_memories_screen.dart';
import 'auto_video_memories_screen.dart';
import 'enhanced_video_screen.dart';
import 'year_wrapped_screen.dart';
import 'photo_collage_screen.dart';
import 'memory_timeline_screen.dart';
import 'share_card_screen.dart';
import 'year_stats_screen.dart';
import 'before_after_screen.dart';
import 'photo_calendar_screen.dart';
import 'memory_quiz_screen.dart';
import 'best_moments_screen.dart';

class ReviewMenuScreen extends StatelessWidget {
  const ReviewMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFFFFF0F5), Color(0xFFFFE4E1)],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // App Bar
              _buildAppBar(context),
              
              // Menu List
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.fromLTRB(16.w, 8.h, 16.w, 20.h),
                  children: [
                    // Header
                    Text(
                      'Review 2025',
                      style: TextStyle(
                        fontSize: 26.sp,
                        fontWeight: FontWeight.bold,
                        color: const Color(0xFF333333),
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      'Look back at your amazing year',
                      style: TextStyle(
                        fontSize: 13.sp,
                        color: const Color(0xFF888888),
                      ),
                    ),
                    SizedBox(height: 18.h),
                    
                    // AUTO-GENERATED MEMORIES SECTION
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFD700).withOpacity(0.3),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome, color: const Color(0xFFFFD700), size: 14.sp),
                          SizedBox(width: 5.w),
                          Text('AUTO-GENERATED', style: TextStyle(color: const Color(0xFFFFD700), fontSize: 10.sp, fontWeight: FontWeight.bold, letterSpacing: 1)),
                        ],
                      ),
                    ),
                    SizedBox(height: 10.h),
                    
                    // 1. Auto Memories - Facebook-style automatic memories
                    _ReviewCard(
                      emoji: '🎞️',
                      title: 'My 2025 Memories',
                      subtitle: 'Auto-curated from your gallery',
                      gradientColors: const [Color(0xFF667eea), Color(0xFF764ba2)],
                      onTap: () => _navigateTo(context, const AutoMemoriesScreen()),
                    ),
                    
                    // 2. Year Wrapped - Auto-generated Spotify-style
                    _ReviewCard(
                      emoji: '✨',
                      title: '2025 Wrapped',
                      subtitle: 'Your year in review - auto generated',
                      gradientColors: const [Color(0xFFDA22FF), Color(0xFF9733EE)],
                      onTap: () => _navigateTo(context, const YearWrappedScreen()),
                    ),
                    
                    // 3. Enhanced Video Creator - New modern video creation
                    _ReviewCard(
                      emoji: '🎬',
                      title: 'Create Video',
                      subtitle: 'Select, customize & create HD video',
                      gradientColors: const [Color(0xFFFF512F), Color(0xFFDD2476)],
                      onTap: () => _navigateTo(context, const EnhancedVideoScreen()),
                      isNew: true,
                    ),
                    
                    // Quick Auto Video - Original auto slideshow
                    _ReviewCard(
                      emoji: '⚡',
                      title: 'Quick Auto Video',
                      subtitle: 'Auto slideshow from all photos',
                      gradientColors: const [Color(0xFFf093fb), Color(0xFFf5576c)],
                      onTap: () => _navigateTo(context, const AutoVideoMemoriesScreen()),
                    ),
                    
                    SizedBox(height: 18.h),
                    
                    // NEW FEATURES SECTION
                    Container(
                      padding: EdgeInsets.symmetric(horizontal: 10.w, vertical: 6.h),
                      decoration: BoxDecoration(
                        color: const Color(0xFF667eea).withOpacity(0.3),
                        borderRadius: BorderRadius.circular(10.r),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.star, color: const Color(0xFF667eea), size: 14.sp),
                          SizedBox(width: 5.w),
                          Text('NEW FEATURES', style: TextStyle(color: const Color(0xFF667eea), fontSize: 10.sp, fontWeight: FontWeight.bold, letterSpacing: 1)),
                        ],
                      ),
                    ),
                    SizedBox(height: 10.h),
                    
                    // Photo Collage
                    _ReviewCard(
                      emoji: '🎨',
                      title: 'Photo Collage',
                      subtitle: 'Create beautiful photo collages',
                      gradientColors: const [Color(0xFFf093fb), Color(0xFFf5576c)],
                      onTap: () => _navigateTo(context, const PhotoCollageScreen()),
                      isNew: true,
                    ),
                    
                    // Memory Timeline
                    _ReviewCard(
                      emoji: '📅',
                      title: 'Memory Timeline',
                      subtitle: 'Interactive timeline of your year',
                      gradientColors: const [Color(0xFF4facfe), Color(0xFF00f2fe)],
                      onTap: () => _navigateTo(context, const MemoryTimelineScreen()),
                      isNew: true,
                    ),
                    
                    // Share Cards
                    _ReviewCard(
                      emoji: '📱',
                      title: 'Share Cards',
                      subtitle: 'Create shareable memory cards',
                      gradientColors: const [Color(0xFFf7971e), Color(0xFFffd200)],
                      onTap: () => _navigateTo(context, const ShareCardScreen()),
                      isNew: true,
                    ),
                    
                    // Year Stats
                    _ReviewCard(
                      emoji: '📊',
                      title: 'Year Stats',
                      subtitle: 'Your year in numbers & charts',
                      gradientColors: const [Color(0xFF667eea), Color(0xFF764ba2)],
                      onTap: () => _navigateTo(context, const YearStatsScreen()),
                      isNew: true,
                    ),
                    
                    // Before/After Comparison
                    _ReviewCard(
                      emoji: '🔄',
                      title: 'Before & After',
                      subtitle: 'Compare your progress photos',
                      gradientColors: const [Color(0xFF11998e), Color(0xFF38ef7d)],
                      onTap: () => _navigateTo(context, const BeforeAfterScreen()),
                      isNew: true,
                    ),
                    
                    // Photo Calendar
                    _ReviewCard(
                      emoji: '📆',
                      title: 'Photo Calendar',
                      subtitle: 'Calendar view of your photos',
                      gradientColors: const [Color(0xFFeb3349), Color(0xFFf45c43)],
                      onTap: () => _navigateTo(context, const PhotoCalendarScreen()),
                      isNew: true,
                    ),
                    
                    // Memory Quiz
                    _ReviewCard(
                      emoji: '🧠',
                      title: 'Memory Quiz',
                      subtitle: 'Fun quiz about your year',
                      gradientColors: const [Color(0xFFDA22FF), Color(0xFF9733EE)],
                      onTap: () => _navigateTo(context, const MemoryQuizScreen()),
                      isNew: true,
                    ),
                    
                    // Best Moments
                    _ReviewCard(
                      emoji: '⭐',
                      title: 'Best Moments',
                      subtitle: 'Auto-pick your top photos',
                      gradientColors: const [Color(0xFFFFD700), Color(0xFFFFA500)],
                      onTap: () => _navigateTo(context, const BestMomentsScreen()),
                      isNew: true,
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildAppBar(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
      child: Row(
        children: [
          const LightBackButton(),
          const Spacer(),
        ],
      ),
    );
  }

  void _navigateTo(BuildContext context, Widget screen) {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => screen),
    );
  }
}

// Review Menu Card - EXACT from video
class _ReviewCard extends StatelessWidget {
  final String emoji;
  final String title;
  final String subtitle;
  final List<Color> gradientColors;
  final VoidCallback onTap;
  final bool isNew;

  const _ReviewCard({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.gradientColors,
    required this.onTap,
    this.isNew = false,
  });

  @override
  Widget build(BuildContext context) {
    return TapScaleButton(
      onTap: onTap,
      child: Container(
        height: 80.h,
        margin: EdgeInsets.only(bottom: 10.h),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.centerLeft,
            end: Alignment.centerRight,
            colors: gradientColors,
          ),
          borderRadius: BorderRadius.circular(14.r),
          boxShadow: [
            BoxShadow(
              color: gradientColors.first.withOpacity(0.3),
              blurRadius: 8,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 14.w),
          child: Row(
            children: [
              // Emoji Icon Box
              Container(
                width: 46.w,
                height: 46.w,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Center(
                  child: Text(emoji, style: TextStyle(fontSize: 24.sp)),
                ),
              ),
              SizedBox(width: 12.w),
              // Title & Subtitle
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            title,
                            style: TextStyle(
                              fontSize: 16.sp,
                              fontWeight: FontWeight.bold,
                              color: Colors.white,
                            ),
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (isNew) ...[
                          SizedBox(width: 6.w),
                          Container(
                            padding: EdgeInsets.symmetric(horizontal: 5.w, vertical: 2.h),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(5.r),
                            ),
                            child: Text(
                              'NEW',
                              style: TextStyle(
                                fontSize: 8.sp,
                                fontWeight: FontWeight.bold,
                                color: const Color(0xFFFF512F),
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: Colors.white.withOpacity(0.3),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Arrow
              Container(
                width: 28.w,
                height: 28.w,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.3),
                  borderRadius: BorderRadius.circular(8.r),
                ),
                child: Icon(
                  Icons.arrow_forward_ios,
                  color: Colors.white,
                  size: 12.sp,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

