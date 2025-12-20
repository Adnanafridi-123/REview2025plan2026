import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:hive_flutter/hive_flutter.dart';

/// AI Service using free APIs
/// Supports: Google Gemini (free tier), Hugging Face (free)
class AIService {
  static final AIService _instance = AIService._internal();
  factory AIService() => _instance;
  AIService._internal();

  // API Keys - User can set their own free API keys
  String? _geminiApiKey;
  String? _huggingFaceApiKey;
  
  // Hive box for storing API keys
  Box? _settingsBox;
  
  // API Endpoints
  static const String _geminiEndpoint = 'https://generativelanguage.googleapis.com/v1beta/models/gemini-pro:generateContent';
  static const String _huggingFaceEndpoint = 'https://api-inference.huggingface.co/models';
  
  // Free Hugging Face models
  static const String _textGenerationModel = 'mistralai/Mistral-7B-Instruct-v0.2';
  static const String _sentimentModel = 'cardiffnlp/twitter-roberta-base-sentiment-latest';
  
  /// Initialize the service
  Future<void> initialize() async {
    if (!Hive.isBoxOpen('ai_settings')) {
      _settingsBox = await Hive.openBox('ai_settings');
    } else {
      _settingsBox = Hive.box('ai_settings');
    }
    
    _geminiApiKey = _settingsBox?.get('gemini_api_key');
    _huggingFaceApiKey = _settingsBox?.get('huggingface_api_key');
  }
  
  /// Check if AI is configured
  bool get isConfigured => _geminiApiKey != null || _huggingFaceApiKey != null;
  
  /// Set Gemini API Key (free from Google AI Studio)
  Future<void> setGeminiApiKey(String key) async {
    _geminiApiKey = key;
    await _settingsBox?.put('gemini_api_key', key);
  }
  
  /// Set Hugging Face API Key (free from huggingface.co)
  Future<void> setHuggingFaceApiKey(String key) async {
    _huggingFaceApiKey = key;
    await _settingsBox?.put('huggingface_api_key', key);
  }
  
  /// Get stored API keys
  String? get geminiApiKey => _geminiApiKey;
  String? get huggingFaceApiKey => _huggingFaceApiKey;

  // ═══════════════════════════════════════════════════════════════════════════
  // AI FEATURES
  // ═══════════════════════════════════════════════════════════════════════════

  /// Generate smart caption for a photo memory
  Future<String> generatePhotoCaption({
    required String month,
    required int photoCount,
    String? context,
  }) async {
    final prompt = '''
Generate a short, emotional and beautiful caption (max 15 words) for a photo memory from $month with $photoCount photos.
${context != null ? 'Context: $context' : ''}
Make it nostalgic and heartwarming. Use emojis sparingly.
Just return the caption, nothing else.
''';
    
    return await _generateText(prompt) ?? _getDefaultCaption(month);
  }

  /// Generate personalized goal suggestions
  Future<List<String>> generateGoalSuggestions({
    required String category,
    List<String>? existingGoals,
  }) async {
    final prompt = '''
Suggest 5 specific, achievable goals for the category: $category
${existingGoals != null && existingGoals.isNotEmpty ? 'Existing goals to avoid: ${existingGoals.join(", ")}' : ''}
Make them SMART goals (Specific, Measurable, Achievable, Relevant, Time-bound).
Return only the goals as a numbered list, one per line.
Keep each goal under 50 characters.
''';
    
    final result = await _generateText(prompt);
    if (result != null) {
      return _parseGoalList(result);
    }
    return _getDefaultGoals(category);
  }

  /// Generate motivational quote
  Future<String> generateMotivationalQuote({String? theme}) async {
    final prompt = '''
Generate an original, inspiring motivational quote${theme != null ? ' about $theme' : ''}.
Make it powerful and memorable. Max 20 words.
Just return the quote with an emoji at the end.
''';
    
    return await _generateText(prompt) ?? _getDefaultQuote();
  }

  /// Generate habit suggestions based on goals
  Future<List<String>> generateHabitSuggestions({
    required String goal,
  }) async {
    final prompt = '''
Suggest 3 daily habits that will help achieve this goal: "$goal"
Make them simple, specific, and easy to start.
Return only the habits as a numbered list.
Keep each habit under 40 characters.
''';
    
    final result = await _generateText(prompt);
    if (result != null) {
      return _parseGoalList(result);
    }
    return _getDefaultHabits();
  }

  /// Generate year review summary
  Future<String> generateYearReviewSummary({
    required int totalPhotos,
    required int totalVideos,
    required int goalsCompleted,
    required int habitsTracked,
  }) async {
    final prompt = '''
Write a short, heartwarming year review summary (max 50 words) for someone who:
- Captured $totalPhotos photos and $totalVideos videos
- Completed $goalsCompleted goals
- Tracked $habitsTracked habits

Make it personal, celebratory, and motivating for the new year.
Use 1-2 emojis.
''';
    
    return await _generateText(prompt) ?? _getDefaultYearSummary(totalPhotos, goalsCompleted);
  }

  /// Generate gratitude prompt
  Future<String> generateGratitudePrompt() async {
    final prompts = [
      "What small moment today made you smile?",
      "Who helped you recently that you're thankful for?",
      "What ability or skill are you grateful to have?",
      "What made today better than yesterday?",
      "What's one thing you often take for granted?",
    ];
    
    final prompt = '''
Generate a unique, thoughtful gratitude journal prompt.
Make it specific and thought-provoking.
Max 15 words. Add an emoji at the start.
''';
    
    final result = await _generateText(prompt);
    if (result != null && result.length > 10) {
      return result;
    }
    return prompts[DateTime.now().millisecond % prompts.length];
  }

  /// Analyze mood from journal entry
  Future<String> analyzeMood(String text) async {
    if (_huggingFaceApiKey != null) {
      try {
        final response = await http.post(
          Uri.parse('$_huggingFaceEndpoint/$_sentimentModel'),
          headers: {
            'Authorization': 'Bearer $_huggingFaceApiKey',
            'Content-Type': 'application/json',
          },
          body: jsonEncode({'inputs': text}),
        );
        
        if (response.statusCode == 200) {
          final data = jsonDecode(response.body);
          if (data is List && data.isNotEmpty) {
            final sentiments = data[0] as List;
            final topSentiment = sentiments.reduce((a, b) => 
                (a['score'] as double) > (b['score'] as double) ? a : b);
            return _mapSentimentToEmoji(topSentiment['label']);
          }
        }
      } catch (e) {
        // Fall back to simple analysis
      }
    }
    return _simpleEmotionAnalysis(text);
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // PRIVATE METHODS
  // ═══════════════════════════════════════════════════════════════════════════

  /// Generate text using available API
  Future<String?> _generateText(String prompt) async {
    // Try Gemini first (better quality)
    if (_geminiApiKey != null) {
      final result = await _callGemini(prompt);
      if (result != null) return result;
    }
    
    // Fall back to Hugging Face
    if (_huggingFaceApiKey != null) {
      final result = await _callHuggingFace(prompt);
      if (result != null) return result;
    }
    
    return null;
  }

  /// Call Google Gemini API
  Future<String?> _callGemini(String prompt) async {
    try {
      final response = await http.post(
        Uri.parse('$_geminiEndpoint?key=$_geminiApiKey'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'contents': [
            {
              'parts': [
                {'text': prompt}
              ]
            }
          ],
          'generationConfig': {
            'temperature': 0.7,
            'maxOutputTokens': 200,
          },
        }),
      ).timeout(const Duration(seconds: 15));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final text = data['candidates']?[0]?['content']?['parts']?[0]?['text'];
        return text?.toString().trim();
      }
    } catch (e) {
      // Silent fail, will use fallback
    }
    return null;
  }

  /// Call Hugging Face API
  Future<String?> _callHuggingFace(String prompt) async {
    try {
      final response = await http.post(
        Uri.parse('$_huggingFaceEndpoint/$_textGenerationModel'),
        headers: {
          'Authorization': 'Bearer $_huggingFaceApiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'inputs': prompt,
          'parameters': {
            'max_new_tokens': 150,
            'temperature': 0.7,
            'return_full_text': false,
          },
        }),
      ).timeout(const Duration(seconds: 20));
      
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        if (data is List && data.isNotEmpty) {
          return data[0]['generated_text']?.toString().trim();
        }
      }
    } catch (e) {
      // Silent fail
    }
    return null;
  }

  // ═══════════════════════════════════════════════════════════════════════════
  // FALLBACK DEFAULTS
  // ═══════════════════════════════════════════════════════════════════════════

  String _getDefaultCaption(String month) {
    final captions = {
      'January': 'New beginnings, new memories ✨',
      'February': 'Love was in the air 💕',
      'March': 'Spring awakening moments 🌸',
      'April': 'April showers brought beautiful days 🌧️',
      'May': 'Blooming with joy 🌺',
      'June': 'Summer vibes started ☀️',
      'July': 'Hot days, cool memories 🏖️',
      'August': 'Adventures under the sun 🌅',
      'September': 'Fresh starts and golden days 🍂',
      'October': 'Cozy moments and colorful leaves 🍁',
      'November': 'Grateful for every moment 🙏',
      'December': 'A magical end to the year ❄️',
    };
    return captions[month] ?? 'Beautiful memories captured 📸';
  }

  List<String> _getDefaultGoals(String category) {
    final defaults = {
      'Health': ['Exercise 30 mins daily', 'Drink 8 glasses of water', 'Sleep 7+ hours', 'Meditate 10 mins', 'Walk 10,000 steps'],
      'Career': ['Learn a new skill monthly', 'Network with 2 people weekly', 'Complete certification', 'Read industry news daily', 'Update resume quarterly'],
      'Finance': ['Save 20% of income', 'Track all expenses', 'Build emergency fund', 'Invest monthly', 'Review budget weekly'],
      'Personal': ['Read 12 books this year', 'Learn a new hobby', 'Travel to 3 new places', 'Journal daily', 'Reduce screen time'],
    };
    return defaults[category] ?? ['Set specific goal', 'Track progress daily', 'Review weekly', 'Adjust as needed', 'Celebrate wins'];
  }

  String _getDefaultQuote() {
    final quotes = [
      "Every day is a new chance to grow 🌱",
      "Progress, not perfection 💪",
      "Your future self will thank you ⭐",
      "Small steps lead to big changes 🚀",
      "Believe in your journey 🌟",
      "Make today count ✨",
      "You're capable of amazing things 💫",
    ];
    return quotes[DateTime.now().millisecond % quotes.length];
  }

  List<String> _getDefaultHabits() {
    return [
      'Start with 5 minutes daily',
      'Track progress in journal',
      'Set reminder at same time',
    ];
  }

  String _getDefaultYearSummary(int photos, int goals) {
    return "What an incredible year! You captured $photos memories and achieved $goals goals. Here's to an even better year ahead! 🎉";
  }

  List<String> _parseGoalList(String text) {
    final lines = text.split('\n')
        .map((l) => l.replaceAll(RegExp(r'^[\d\.\)\-\*]+\s*'), '').trim())
        .where((l) => l.isNotEmpty && l.length > 5)
        .take(5)
        .toList();
    return lines.isNotEmpty ? lines : _getDefaultGoals('Personal');
  }

  String _mapSentimentToEmoji(String label) {
    switch (label.toLowerCase()) {
      case 'positive':
        return '😊';
      case 'negative':
        return '😔';
      default:
        return '😐';
    }
  }

  String _simpleEmotionAnalysis(String text) {
    final lower = text.toLowerCase();
    final positiveWords = ['happy', 'joy', 'love', 'great', 'amazing', 'wonderful', 'blessed', 'grateful', 'excited', 'proud'];
    final negativeWords = ['sad', 'angry', 'frustrated', 'tired', 'stressed', 'worried', 'anxious', 'disappointed'];
    
    int positive = positiveWords.where((w) => lower.contains(w)).length;
    int negative = negativeWords.where((w) => lower.contains(w)).length;
    
    if (positive > negative) return '😊';
    if (negative > positive) return '😔';
    return '😐';
  }
}
