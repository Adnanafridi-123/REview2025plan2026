import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'services/storage_service.dart';
import 'services/media_service.dart';
import 'services/notification_helper.dart';
import 'services/smart_alarm_service.dart';
import 'services/home_widget_service.dart';
import 'services/ai_service.dart';
import 'providers/app_provider.dart';
import 'utils/app_theme.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Set preferred orientations
  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  
  // Initialize Hive storage
  await StorageService.init();
  
  // Initialize Media Service (Hive boxes for photos/videos/screenshots)
  await MediaService.init();
  
  // Initialize Notification Helper for all reminders
  await NotificationHelper().init();
  
  // Initialize Smart Alarm Service (WOW Standard - exact alarms with background support)
  await SmartAlarmService().initialize();
  
  // Initialize Home Widget Service
  await HomeWidgetService.initialize();
  
  // Initialize AI Service
  await AIService().initialize();
  
  // Check if onboarding is complete
  final showOnboarding = !StorageService.getOnboardingComplete();
  
  runApp(MyApp(showOnboarding: showOnboarding));
}

class MyApp extends StatelessWidget {
  final bool showOnboarding;
  
  const MyApp({super.key, this.showOnboarding = false});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: const Size(375, 812),
      minTextAdapt: true,
      splitScreenMode: true,
      builder: (context, child) {
        return ChangeNotifierProvider(
          create: (_) => AppProvider()..loadData(),
          child: Consumer<AppProvider>(
            builder: (context, provider, child) {
              return MaterialApp(
                title: 'Review 2025 & Plan 2026',
                debugShowCheckedModeBanner: false,
                theme: AppTheme.lightTheme,
                darkTheme: AppTheme.darkTheme,
                themeMode: provider.isDarkMode ? ThemeMode.dark : ThemeMode.light,
                home: SplashScreen(
                  nextScreen: showOnboarding ? const OnboardingScreen() : const HomeScreen(),
                ),
              );
            },
          ),
        );
      },
    );
  }
}
