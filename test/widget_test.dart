// Reflect Plan - Widget Tests
// Review 2025 & Plan 2026 App

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:reflect_plan/providers/app_provider.dart';
import 'package:reflect_plan/screens/home_screen.dart';

void main() {
  group('Home Screen Tests', () {
    testWidgets('Home screen displays app title', (WidgetTester tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AppProvider(),
          child: const MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      // Wait for async operations
      await tester.pumpAndSettle();

      // Verify app title is displayed
      expect(find.text('Review 2025'), findsOneWidget);
      expect(find.text('& Plan 2026'), findsOneWidget);
    });

    testWidgets('Home screen has Review and Plan cards', (WidgetTester tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AppProvider(),
          child: const MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify main navigation cards exist
      expect(find.text('Review'), findsOneWidget);
      expect(find.text('Plan 2026'), findsOneWidget);
    });

    testWidgets('Quick Stats section is visible', (WidgetTester tester) async {
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => AppProvider(),
          child: const MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verify Quick Stats section exists
      expect(find.text('Quick Stats'), findsOneWidget);
    });
  });

  group('AppProvider Tests', () {
    test('AppProvider initializes with empty lists', () {
      final provider = AppProvider();
      
      expect(provider.goals, isEmpty);
      expect(provider.habits, isEmpty);
      expect(provider.photos, isEmpty);
      expect(provider.videos, isEmpty);
    });

    test('Dark mode toggle works', () {
      final provider = AppProvider();
      
      expect(provider.isDarkMode, false);
      provider.toggleDarkMode();
      expect(provider.isDarkMode, true);
      provider.toggleDarkMode();
      expect(provider.isDarkMode, false);
    });

    test('Goal completion rate is 0 when no goals', () {
      final provider = AppProvider();
      expect(provider.goalCompletionRate, 0);
    });
  });
}
