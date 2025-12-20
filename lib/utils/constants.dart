/// App Constants - Centralized configuration
/// All hardcoded values should be defined here for easy maintenance

class AppConstants {
  // ==========================================
  // APP INFO
  // ==========================================
  static const String appName = 'Reflect Plan';
  static const String appTagline = 'Review 2025 & Plan 2026';
  static const String appDescription = 'Reflect on your memories & plan your future';
  static const String appVersion = '1.0.0';
  
  // ==========================================
  // YEAR CONFIGURATION - Update these annually
  // ==========================================
  static const int reviewYear = 2025;  // Year to review
  static const int planYear = 2026;    // Year to plan for
  
  // Dynamic year helpers
  static DateTime get reviewYearStart => DateTime(reviewYear, 1, 1);
  static DateTime get reviewYearEnd => DateTime(reviewYear, 12, 31, 23, 59, 59);
  static DateTime get planYearStart => DateTime(planYear, 1, 1);
  static DateTime get planYearEnd => DateTime(planYear, 12, 31, 23, 59, 59);
  
  // ==========================================
  // STORAGE KEYS
  // ==========================================
  static const String settingsBox = 'app_settings';
  static const String darkModeKey = 'dark_mode';
  static const String onboardingCompleteKey = 'onboarding_complete';
  static const String lastSyncKey = 'last_sync';
  static const String userNameKey = 'user_name';
  static const String notificationsEnabledKey = 'notifications_enabled';
  
  // ==========================================
  // GOAL CATEGORIES
  // ==========================================
  static const List<String> goalCategories = [
    'Career',
    'Health',
    'Finance',
    'Personal',
    'Education',
    'Relationships',
    'Fitness',
    'Creative',
    'Travel',
    'Custom',
  ];
  
  static const List<String> priorities = ['High', 'Medium', 'Low'];
  
  // ==========================================
  // HABIT CATEGORIES
  // ==========================================
  static const List<String> habitCategories = [
    'Health',
    'Work',
    'Study',
    'Personal',
    'Fitness',
    'Mindfulness',
    'Social',
    'Creative',
  ];
  
  static const List<String> habitFrequencies = ['Daily', 'Weekly', 'Monthly'];
  
  // ==========================================
  // HEALTH GOAL TYPES
  // ==========================================
  static const List<String> healthGoalTypes = [
    'weight',
    'exercise',
    'water',
    'sleep',
    'steps',
    'nutrition',
    'meditation',
  ];
  
  // ==========================================
  // FINANCIAL GOAL TYPES
  // ==========================================
  static const List<String> financialGoalTypes = [
    'savings',
    'investment',
    'debt_payoff',
    'emergency_fund',
    'purchase',
    'income',
  ];
  
  static const List<String> currencies = ['PKR', 'USD', 'EUR', 'GBP', 'AED', 'SAR', 'INR'];
  
  // ==========================================
  // UI CONSTANTS
  // ==========================================
  static const double cardBorderRadius = 20.0;
  static const double buttonBorderRadius = 12.0;
  static const double screenPadding = 20.0;
  static const double cardSpacing = 16.0;
  static const double iconSize = 32.0;
  static const double minTouchTarget = 44.0;
  
  // ==========================================
  // ANIMATION DURATIONS
  // ==========================================
  static const Duration shortAnimation = Duration(milliseconds: 200);
  static const Duration mediumAnimation = Duration(milliseconds: 400);
  static const Duration longAnimation = Duration(milliseconds: 800);
  
  // ==========================================
  // VALIDATION RULES
  // ==========================================
  static const int minGoalNameLength = 3;
  static const int maxGoalNameLength = 100;
  static const int minHabitNameLength = 2;
  static const int maxHabitNameLength = 50;
  static const int maxDescriptionLength = 500;
  static const double minTargetValue = 0.01;
  static const double maxTargetValue = 999999999;
  
  // ==========================================
  // NOTIFICATION SETTINGS
  // ==========================================
  static const int defaultSnoozeMinutes = 5;
  static const List<int> snoozeOptions = [5, 15, 30, 60];
  
  // ==========================================
  // MEDIA SETTINGS
  // ==========================================
  static const int maxPhotoWidth = 1920;
  static const int maxPhotoHeight = 1920;
  static const int photoQuality = 85;
  static const int thumbnailSize = 200;
  static const int maxVideoSelection = 50;
  static const int maxPhotoSelection = 100;
  
  // ==========================================
  // GAMIFICATION
  // ==========================================
  static const int pointsForNewGoal = 10;
  static const int pointsForCompletedGoal = 50;
  static const int pointsForHabitStreak7 = 70;
  static const int pointsForHabitStreak30 = 300;
  static const int pointsPerLevel = 100;
}

/// Validation helper class
class Validators {
  static String? validateGoalName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Goal name is required';
    }
    if (value.length < AppConstants.minGoalNameLength) {
      return 'Goal name must be at least ${AppConstants.minGoalNameLength} characters';
    }
    if (value.length > AppConstants.maxGoalNameLength) {
      return 'Goal name must be less than ${AppConstants.maxGoalNameLength} characters';
    }
    return null;
  }
  
  static String? validateHabitName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Habit name is required';
    }
    if (value.length < AppConstants.minHabitNameLength) {
      return 'Habit name must be at least ${AppConstants.minHabitNameLength} characters';
    }
    if (value.length > AppConstants.maxHabitNameLength) {
      return 'Habit name must be less than ${AppConstants.maxHabitNameLength} characters';
    }
    return null;
  }
  
  static String? validateTargetValue(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Target value is required';
    }
    final number = double.tryParse(value);
    if (number == null) {
      return 'Please enter a valid number';
    }
    if (number < AppConstants.minTargetValue) {
      return 'Target must be greater than 0';
    }
    if (number > AppConstants.maxTargetValue) {
      return 'Target value is too large';
    }
    return null;
  }
  
  static String? validateDeadline(DateTime? value) {
    if (value == null) {
      return 'Please select a deadline';
    }
    if (value.isBefore(DateTime.now())) {
      return 'Deadline cannot be in the past';
    }
    return null;
  }
  
  static String? validateAmount(String? value, {double minAmount = 0}) {
    if (value == null || value.trim().isEmpty) {
      return 'Amount is required';
    }
    final number = double.tryParse(value.replaceAll(',', ''));
    if (number == null) {
      return 'Please enter a valid amount';
    }
    if (number < minAmount) {
      return 'Amount must be at least $minAmount';
    }
    return null;
  }
  
  static String? validateDescription(String? value) {
    if (value != null && value.length > AppConstants.maxDescriptionLength) {
      return 'Description must be less than ${AppConstants.maxDescriptionLength} characters';
    }
    return null;
  }
}
