import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Centralized Lottie animation helper for easy usage across the app
class AppLottie {
  // Asset paths
  static const String _basePath = 'assets/lottie/';
  
  static const String emptyState = '${_basePath}empty_state.json';
  static const String success = '${_basePath}success.json';
  static const String loading = '${_basePath}loading.json';
  static const String confetti = '${_basePath}confetti.json';
  static const String trophy = '${_basePath}trophy.json';
  static const String rocket = '${_basePath}rocket.json';
  static const String fire = '${_basePath}fire.json';
  static const String target = '${_basePath}target.json';
}

/// Pre-built Lottie animation widgets for common use cases
class LottieWidgets {
  /// Empty state animation (for empty lists)
  static Widget emptyState({
    double size = 200,
    bool repeat = true,
  }) {
    return Lottie.asset(
      AppLottie.emptyState,
      width: size,
      height: size,
      repeat: repeat,
    );
  }

  /// Success checkmark animation
  static Widget success({
    double size = 150,
    bool repeat = false,
  }) {
    return Lottie.asset(
      AppLottie.success,
      width: size,
      height: size,
      repeat: repeat,
    );
  }

  /// Loading dots animation
  static Widget loading({
    double size = 100,
    bool repeat = true,
  }) {
    return Lottie.asset(
      AppLottie.loading,
      width: size,
      height: size,
      repeat: repeat,
    );
  }

  /// Confetti celebration animation
  static Widget confetti({
    double size = 300,
    bool repeat = false,
  }) {
    return Lottie.asset(
      AppLottie.confetti,
      width: size,
      height: size,
      repeat: repeat,
    );
  }

  /// Trophy/badge earned animation
  static Widget trophy({
    double size = 150,
    bool repeat = false,
  }) {
    return Lottie.asset(
      AppLottie.trophy,
      width: size,
      height: size,
      repeat: repeat,
    );
  }

  /// Rocket launch animation (for goals/motivation)
  static Widget rocket({
    double size = 200,
    bool repeat = true,
  }) {
    return Lottie.asset(
      AppLottie.rocket,
      width: size,
      height: size,
      repeat: repeat,
    );
  }

  /// Fire streak animation (for habit streaks)
  static Widget fire({
    double size = 100,
    bool repeat = true,
  }) {
    return Lottie.asset(
      AppLottie.fire,
      width: size,
      height: size,
      repeat: repeat,
    );
  }

  /// Target/goal animation
  static Widget target({
    double size = 150,
    bool repeat = false,
  }) {
    return Lottie.asset(
      AppLottie.target,
      width: size,
      height: size,
      repeat: repeat,
    );
  }
}

/// Empty state widget with Lottie animation
class LottieEmptyState extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? buttonText;
  final VoidCallback? onButtonPressed;
  final double animationSize;

  const LottieEmptyState({
    super.key,
    required this.title,
    required this.subtitle,
    this.buttonText,
    this.onButtonPressed,
    this.animationSize = 180,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LottieWidgets.emptyState(size: animationSize),
            const SizedBox(height: 24),
            Text(
              title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 12),
            Text(
              subtitle,
              style: TextStyle(
                fontSize: 15,
                color: Colors.white.withOpacity(0.7),
                height: 1.4,
              ),
              textAlign: TextAlign.center,
            ),
            if (buttonText != null && onButtonPressed != null) ...[
              const SizedBox(height: 28),
              ElevatedButton.icon(
                onPressed: onButtonPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4ECDC4),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 28,
                    vertical: 14,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                  elevation: 0,
                ),
                icon: const Icon(Icons.add_rounded),
                label: Text(
                  buttonText!,
                  style: const TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

/// Loading overlay with Lottie animation
class LottieLoadingOverlay extends StatelessWidget {
  final bool isLoading;
  final Widget child;
  final String? message;

  const LottieLoadingOverlay({
    super.key,
    required this.isLoading,
    required this.child,
    this.message,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        child,
        if (isLoading)
          Container(
            color: Colors.black.withOpacity(0.6),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LottieWidgets.loading(size: 120),
                  if (message != null) ...[
                    const SizedBox(height: 16),
                    Text(
                      message!,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

/// Success dialog with Lottie animation
class LottieSuccessDialog extends StatelessWidget {
  final String title;
  final String message;
  final String buttonText;
  final VoidCallback? onPressed;

  const LottieSuccessDialog({
    super.key,
    required this.title,
    required this.message,
    this.buttonText = 'Great!',
    this.onPressed,
  });

  static Future<void> show(
    BuildContext context, {
    required String title,
    required String message,
    String buttonText = 'Great!',
  }) {
    return showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => LottieSuccessDialog(
        title: title,
        message: message,
        buttonText: buttonText,
        onPressed: () => Navigator.pop(context),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: const Color(0xFF1a1a2e),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(24),
      ),
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            LottieWidgets.success(size: 120),
            const SizedBox(height: 16),
            Text(
              title,
              style: const TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Colors.white,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: TextStyle(
                fontSize: 15,
                color: Colors.white.withOpacity(0.8),
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: onPressed,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF4CD964),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: Text(
                  buttonText,
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Celebration overlay with confetti
class CelebrationOverlay extends StatefulWidget {
  final Widget child;
  final bool showCelebration;
  final VoidCallback? onComplete;

  const CelebrationOverlay({
    super.key,
    required this.child,
    required this.showCelebration,
    this.onComplete,
  });

  @override
  State<CelebrationOverlay> createState() => _CelebrationOverlayState();
}

class _CelebrationOverlayState extends State<CelebrationOverlay> {
  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        widget.child,
        if (widget.showCelebration)
          Positioned.fill(
            child: IgnorePointer(
              child: Lottie.asset(
                AppLottie.confetti,
                repeat: false,
                onLoaded: (composition) {
                  Future.delayed(composition.duration, () {
                    widget.onComplete?.call();
                  });
                },
              ),
            ),
          ),
      ],
    );
  }
}
