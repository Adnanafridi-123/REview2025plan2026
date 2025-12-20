import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../../utils/app_theme.dart';
import '../../utils/ux_helpers.dart';
import '../../widgets/beautiful_back_button.dart';
import 'goals_dashboard_screen.dart';
import 'financial_planner_screen.dart';
import 'health_tracker_screen.dart';
import 'smart_reminder_screen.dart';
import 'my_memories_2026_screen.dart';
import 'gratitude_journal_screen.dart';
import 'vision_board_screen.dart';

class PlanMenuScreen extends StatelessWidget {
  const PlanMenuScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return GradientBackground(
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(
            children: [
              // App Bar - EXACT from video
              _buildAppBar(context),
              
              // Menu List
              Expanded(
                child: ListView(
                  physics: const BouncingScrollPhysics(),
                  padding: EdgeInsets.all(16.w),
                  children: [
                    // Header
                    Text(
                      'Plan 2026',
                      style: TextStyle(
                        fontSize: 28.sp,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textWhite,
                      ),
                    ),
                    SizedBox(height: 4.h),
                    Text(
                      'Set goals and build habits',
                      style: TextStyle(
                        fontSize: 13.sp,
                        color: AppTheme.textWhite.withOpacity( 0.7),
                      ),
                    ),
                    SizedBox(height: 20.h),
                    
                    // 1. My Memories 2026 - NEW! Auto organize photos
                    _PlanMenuCard(
                      icon: Icons.photo_library,
                      title: '📸 My Memories 2026',
                      subtitle: 'Auto-organize photos month-wise',
                      gradient: const LinearGradient(colors: [Color(0xFFFF6B6B), Color(0xFFFFE66D)]),
                      onTap: () => _navigateTo(context, const MyMemories2026Screen()),
                    ),
                    // 2. Goals - Core Feature
                    _PlanMenuCard(
                      icon: Icons.gps_fixed,
                      title: '🎯 Goals',
                      subtitle: 'Set and track your targets',
                      gradient: AppTheme.goalsGradient,
                      onTap: () => _navigateTo(context, const GoalsDashboardScreen()),
                    ),
                    // 3. Financial Planner
                    _PlanMenuCard(
                      icon: Icons.account_balance_wallet,
                      title: '💰 Financial Planner',
                      subtitle: 'Budget & expense tracking',
                      gradient: const LinearGradient(colors: [Color(0xFF56ab2f), Color(0xFFa8e063)]),
                      onTap: () => _navigateTo(context, const FinancialPlannerScreen()),
                    ),
                    // 4. Health Tracker
                    _PlanMenuCard(
                      icon: Icons.favorite,
                      title: '❤️ Health Tracker',
                      subtitle: 'Track wellness & fitness',
                      gradient: const LinearGradient(colors: [Color(0xFF11998e), Color(0xFF38ef7d)]),
                      onTap: () => _navigateTo(context, const HealthTrackerScreen()),
                    ),
                    // 5. Smart Reminders
                    _PlanMenuCard(
                      icon: Icons.notifications_active,
                      title: '🔔 Smart Reminders',
                      subtitle: 'Never miss important tasks',
                      gradient: const LinearGradient(colors: [Color(0xFF8B5CF6), Color(0xFF6366F1)]),
                      onTap: () => _navigateTo(context, const SmartReminderScreen()),
                    ),
                    // 6. Gratitude Journal - NEW!
                    _PlanMenuCard(
                      icon: Icons.favorite_border,
                      title: '🙏 Gratitude Journal',
                      subtitle: 'Daily gratitude entries',
                      gradient: const LinearGradient(colors: [Color(0xFFf093fb), Color(0xFFf5576c)]),
                      onTap: () => _navigateTo(context, const GratitudeJournalScreen()),
                    ),
                    // 7. Vision Board
                    _PlanMenuCard(
                      icon: Icons.dashboard_customize,
                      title: '🎯 Vision Board',
                      subtitle: 'Visualize your 2026 dreams',
                      gradient: const LinearGradient(colors: [Color(0xFFFFD700), Color(0xFFFFA500)]),
                      onTap: () => _navigateTo(context, const VisionBoardScreen()),
                    ),
                    const SizedBox(height: 20),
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
          const BeautifulBackButton(),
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

// Menu Card Widget - EXACT from video (same style as Review 2025 cards)
class _PlanMenuCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final LinearGradient gradient;
  final VoidCallback onTap;

  const _PlanMenuCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return TapScaleButton(
      onTap: onTap,
      child: Container(
        height: 80.h,
        margin: EdgeInsets.only(bottom: 10.h),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(14.r),
          boxShadow: [
            BoxShadow(
              color: gradient.colors.first.withOpacity( 0.4),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 14.h),
          child: Row(
            children: [
              // Icon
              Container(
                width: 46.w,
                height: 46.w,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity( 0.25),
                  borderRadius: BorderRadius.circular(12.r),
                ),
                child: Icon(
                  icon,
                  color: AppTheme.textWhite,
                  size: 24.sp,
                ),
              ),
              SizedBox(width: 14.w),
              // Title & Subtitle
              Expanded(
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                        color: AppTheme.textWhite,
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                    SizedBox(height: 2.h),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 12.sp,
                        color: AppTheme.textWhite.withOpacity( 0.8),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              // Arrow
              Container(
                width: 32.w,
                height: 32.w,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity( 0.25),
                  borderRadius: BorderRadius.circular(10.r),
                ),
                child: Icon(
                  Icons.arrow_forward_ios,
                  color: AppTheme.textWhite,
                  size: 14.sp,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
