import 'package:flutter/material.dart';
import '../utils/app_theme.dart';
import '../utils/constants.dart';
import '../services/storage_service.dart';
import 'home_screen.dart';

/// Onboarding screen for first-time users
/// Shows app features and collects initial preferences
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final TextEditingController _nameController = TextEditingController();

  final List<OnboardingPage> _pages = [
    OnboardingPage(
      emoji: '✨',
      title: 'Welcome to Reflect Plan',
      subtitle: 'Your personal companion for reviewing ${AppConstants.reviewYear} and planning ${AppConstants.planYear}',
      color: const Color(0xFF667eea),
    ),
    OnboardingPage(
      emoji: '📸',
      title: 'Review Your Memories',
      subtitle: 'Automatically load photos and videos from ${AppConstants.reviewYear} to create beautiful memory collections',
      color: const Color(0xFFFF6B8A),
    ),
    OnboardingPage(
      emoji: '🎯',
      title: 'Set Powerful Goals',
      subtitle: 'Create goals with milestones, track progress, and earn badges as you achieve them',
      color: const Color(0xFF4ECDC4),
    ),
    OnboardingPage(
      emoji: '🔄',
      title: 'Build Great Habits',
      subtitle: 'Track daily habits, build streaks, and develop the routines that will transform ${AppConstants.planYear}',
      color: const Color(0xFFFFB347),
    ),
    OnboardingPage(
      emoji: '🔔',
      title: 'Smart Reminders',
      subtitle: 'Get personalized notifications to stay on track with your goals and habits',
      color: const Color(0xFF9B59B6),
    ),
    OnboardingPage(
      emoji: '🚀',
      title: 'Let\'s Get Started!',
      subtitle: 'Enter your name to personalize your experience',
      color: const Color(0xFF26DE81),
      hasNameInput: true,
    ),
  ];

  @override
  void dispose() {
    _pageController.dispose();
    _nameController.dispose();
    super.dispose();
  }

  void _nextPage() {
    if (_currentPage < _pages.length - 1) {
      _pageController.nextPage(
        duration: AppConstants.mediumAnimation,
        curve: Curves.easeInOut,
      );
    } else {
      _completeOnboarding();
    }
  }

  void _skipOnboarding() {
    _completeOnboarding();
  }

  Future<void> _completeOnboarding() async {
    // Save user name if provided
    if (_nameController.text.trim().isNotEmpty) {
      await StorageService.setUserName(_nameController.text.trim());
    }
    
    // Mark onboarding as complete
    await StorageService.setOnboardingComplete(true);
    
    // Navigate to home screen
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const HomeScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              _pages[_currentPage].color,
              _pages[_currentPage].color.withOpacity(0.7),
            ],
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              // Skip button
              Align(
                alignment: Alignment.topRight,
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: TextButton(
                    onPressed: _skipOnboarding,
                    child: Text(
                      _currentPage == _pages.length - 1 ? '' : 'Skip',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                      ),
                    ),
                  ),
                ),
              ),

              // Page content
              Expanded(
                child: PageView.builder(
                  controller: _pageController,
                  onPageChanged: (index) {
                    setState(() => _currentPage = index);
                  },
                  itemCount: _pages.length,
                  itemBuilder: (context, index) {
                    return _buildPage(_pages[index]);
                  },
                ),
              ),

              // Page indicators
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 20),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(
                    _pages.length,
                    (index) => AnimatedContainer(
                      duration: AppConstants.shortAnimation,
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: _currentPage == index ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: _currentPage == index
                            ? Colors.white
                            : Colors.white.withOpacity(0.4),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
                ),
              ),

              // Next/Get Started button
              Padding(
                padding: const EdgeInsets.fromLTRB(32, 0, 32, 40),
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _currentPage == _pages.length - 1 && 
                               _pages[_currentPage].hasNameInput &&
                               _nameController.text.trim().isEmpty
                        ? null
                        : _nextPage,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: _pages[_currentPage].color,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(16),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      _currentPage == _pages.length - 1 
                          ? 'Get Started' 
                          : 'Next',
                      style: const TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPage(OnboardingPage page) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 32),
      child: SingleChildScrollView(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            SizedBox(height: MediaQuery.of(context).size.height * 0.1),
          // Emoji
          TweenAnimationBuilder<double>(
            tween: Tween(begin: 0, end: 1),
            duration: AppConstants.longAnimation,
            builder: (context, value, child) {
              return Transform.scale(
                scale: value,
                child: Text(
                  page.emoji,
                  style: const TextStyle(fontSize: 100),
                ),
              );
            },
          ),
          const SizedBox(height: 40),

          // Title
          Text(
            page.title,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          const SizedBox(height: 16),

          // Subtitle
          Text(
            page.subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 16,
              color: Colors.white.withOpacity(0.9),
              height: 1.5,
            ),
          ),

          // Name input (only on last page)
          if (page.hasNameInput) ...[
            const SizedBox(height: 40),
            Container(
              decoration: BoxDecoration(
                color: Colors.white.withOpacity(0.2),
                borderRadius: BorderRadius.circular(16),
              ),
              child: TextField(
                controller: _nameController,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                ),
                decoration: InputDecoration(
                  hintText: 'Your Name',
                  hintStyle: TextStyle(
                    color: Colors.white.withOpacity(0.6),
                  ),
                  border: InputBorder.none,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 24,
                    vertical: 16,
                  ),
                ),
                onChanged: (_) => setState(() {}),
              ),
            ),
          ],
            SizedBox(height: MediaQuery.of(context).size.height * 0.1),
        ],
        ),
      ),
    );
  }
}

/// Onboarding page model
class OnboardingPage {
  final String emoji;
  final String title;
  final String subtitle;
  final Color color;
  final bool hasNameInput;

  const OnboardingPage({
    required this.emoji,
    required this.title,
    required this.subtitle,
    required this.color,
    this.hasNameInput = false,
  });
}
