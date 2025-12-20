import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

/// Useful extension methods for common operations

// ==========================================
// STRING EXTENSIONS
// ==========================================
extension StringExtensions on String {
  /// Capitalize first letter
  String get capitalize {
    if (isEmpty) return this;
    return '${this[0].toUpperCase()}${substring(1)}';
  }
  
  /// Capitalize each word
  String get titleCase {
    if (isEmpty) return this;
    return split(' ').map((word) => word.capitalize).join(' ');
  }
  
  /// Check if string is valid email
  bool get isValidEmail {
    return RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$').hasMatch(this);
  }
  
  /// Truncate string with ellipsis
  String truncate(int maxLength, {String suffix = '...'}) {
    if (length <= maxLength) return this;
    return '${substring(0, maxLength - suffix.length)}$suffix';
  }
  
  /// Parse as int safely
  int? toIntOrNull() => int.tryParse(this);
  
  /// Parse as double safely
  double? toDoubleOrNull() => double.tryParse(this);
}

// ==========================================
// DATETIME EXTENSIONS
// ==========================================
extension DateTimeExtensions on DateTime {
  /// Format as readable date
  String get formattedDate => DateFormat('MMM dd, yyyy').format(this);
  
  /// Format as short date
  String get shortDate => DateFormat('MMM dd').format(this);
  
  /// Format as time
  String get formattedTime => DateFormat('hh:mm a').format(this);
  
  /// Format as date and time
  String get formattedDateTime => DateFormat('MMM dd, yyyy • hh:mm a').format(this);
  
  /// Format as relative time (e.g., "2 hours ago")
  String get timeAgo {
    final now = DateTime.now();
    final difference = now.difference(this);
    
    if (difference.inDays > 365) {
      return '${(difference.inDays / 365).floor()} year(s) ago';
    } else if (difference.inDays > 30) {
      return '${(difference.inDays / 30).floor()} month(s) ago';
    } else if (difference.inDays > 0) {
      return '${difference.inDays} day(s) ago';
    } else if (difference.inHours > 0) {
      return '${difference.inHours} hour(s) ago';
    } else if (difference.inMinutes > 0) {
      return '${difference.inMinutes} minute(s) ago';
    } else {
      return 'Just now';
    }
  }
  
  /// Check if date is today
  bool get isToday {
    final now = DateTime.now();
    return year == now.year && month == now.month && day == now.day;
  }
  
  /// Check if date is yesterday
  bool get isYesterday {
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    return year == yesterday.year && month == yesterday.month && day == yesterday.day;
  }
  
  /// Check if date is this week
  bool get isThisWeek {
    final now = DateTime.now();
    final weekStart = now.subtract(Duration(days: now.weekday - 1));
    return isAfter(weekStart.subtract(const Duration(days: 1)));
  }
  
  /// Check if date is this month
  bool get isThisMonth {
    final now = DateTime.now();
    return year == now.year && month == now.month;
  }
  
  /// Check if date is this year
  bool get isThisYear => year == DateTime.now().year;
  
  /// Get days remaining until this date
  int get daysRemaining {
    final now = DateTime.now();
    return difference(DateTime(now.year, now.month, now.day)).inDays;
  }
  
  /// Get start of day
  DateTime get startOfDay => DateTime(year, month, day);
  
  /// Get end of day
  DateTime get endOfDay => DateTime(year, month, day, 23, 59, 59);
  
  /// Get start of month
  DateTime get startOfMonth => DateTime(year, month, 1);
  
  /// Get end of month
  DateTime get endOfMonth => DateTime(year, month + 1, 0);
  
  /// Get readable deadline text
  String get deadlineText {
    if (isToday) return 'Today';
    if (isYesterday) return 'Yesterday';
    final days = daysRemaining;
    if (days == 1) return 'Tomorrow';
    if (days > 0 && days <= 7) return 'In $days days';
    if (days < 0) return '${-days} days overdue';
    return formattedDate;
  }
}

// ==========================================
// NUMBER EXTENSIONS
// ==========================================
extension IntExtensions on int {
  /// Format number with commas
  String get formatted => NumberFormat('#,###').format(this);
  
  /// Format as currency
  String toCurrency({String symbol = 'PKR', int decimals = 0}) {
    return '$symbol ${NumberFormat('#,###').format(this)}';
  }
  
  /// Convert to ordinal (1st, 2nd, 3rd, etc.)
  String get ordinal {
    if (this >= 11 && this <= 13) return '${this}th';
    switch (this % 10) {
      case 1: return '${this}st';
      case 2: return '${this}nd';
      case 3: return '${this}rd';
      default: return '${this}th';
    }
  }
  
  /// Duration in days
  Duration get days => Duration(days: this);
  
  /// Duration in hours
  Duration get hours => Duration(hours: this);
  
  /// Duration in minutes
  Duration get minutes => Duration(minutes: this);
  
  /// Duration in seconds
  Duration get seconds => Duration(seconds: this);
}

extension DoubleExtensions on double {
  /// Format number with commas and decimals
  String formatted({int decimals = 2}) {
    return NumberFormat('#,##0.${'0' * decimals}').format(this);
  }
  
  /// Format as currency
  String toCurrency({String symbol = 'PKR', int decimals = 0}) {
    return '$symbol ${NumberFormat('#,##0.${'0' * decimals}').format(this)}';
  }
  
  /// Format as percentage
  String get asPercentage => '${toStringAsFixed(0)}%';
}

// ==========================================
// LIST EXTENSIONS
// ==========================================
extension ListExtensions<T> on List<T> {
  /// Get element at index or null
  T? getOrNull(int index) {
    if (index < 0 || index >= length) return null;
    return this[index];
  }
  
  /// Split list into chunks
  List<List<T>> chunk(int size) {
    return [
      for (var i = 0; i < length; i += size)
        sublist(i, i + size > length ? length : i + size)
    ];
  }
}

// ==========================================
// CONTEXT EXTENSIONS
// ==========================================
extension ContextExtensions on BuildContext {
  /// Get screen width
  double get screenWidth => MediaQuery.of(this).size.width;
  
  /// Get screen height
  double get screenHeight => MediaQuery.of(this).size.height;
  
  /// Get theme
  ThemeData get theme => Theme.of(this);
  
  /// Get text theme
  TextTheme get textTheme => Theme.of(this).textTheme;
  
  /// Get color scheme
  ColorScheme get colorScheme => Theme.of(this).colorScheme;
  
  /// Check if dark mode
  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
  
  /// Get bottom padding (for safe area)
  double get bottomPadding => MediaQuery.of(this).padding.bottom;
  
  /// Get top padding (for safe area)
  double get topPadding => MediaQuery.of(this).padding.top;
  
  /// Show snackbar
  void showSnackBar(String message, {bool isError = false}) {
    ScaffoldMessenger.of(this).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: isError ? Colors.redAccent : null,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
  
  /// Pop navigation
  void pop<T>([T? result]) => Navigator.of(this).pop(result);
  
  /// Push named route
  Future<T?> pushNamed<T>(String routeName, {Object? arguments}) {
    return Navigator.of(this).pushNamed<T>(routeName, arguments: arguments);
  }
}

// ==========================================
// COLOR EXTENSIONS
// ==========================================
extension ColorExtensions on Color {
  /// Darken color
  Color darken([double amount = 0.1]) {
    assert(amount >= 0 && amount <= 1);
    final hsl = HSLColor.fromColor(this);
    final newLightness = (hsl.lightness - amount).clamp(0.0, 1.0);
    return hsl.withLightness(newLightness).toColor();
  }
  
  /// Lighten color
  Color lighten([double amount = 0.1]) {
    assert(amount >= 0 && amount <= 1);
    final hsl = HSLColor.fromColor(this);
    final newLightness = (hsl.lightness + amount).clamp(0.0, 1.0);
    return hsl.withLightness(newLightness).toColor();
  }
}
