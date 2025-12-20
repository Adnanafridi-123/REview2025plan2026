import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import '../services/ai_service.dart';
import '../widgets/beautiful_back_button.dart';

/// AI Features Screen - Setup and use AI-powered features
class AIFeaturesScreen extends StatefulWidget {
  const AIFeaturesScreen({super.key});

  @override
  State<AIFeaturesScreen> createState() => _AIFeaturesScreenState();
}

class _AIFeaturesScreenState extends State<AIFeaturesScreen>
    with TickerProviderStateMixin {
  final AIService _aiService = AIService();
  bool _isLoading = true;
  bool _isGenerating = false;
  
  // Controllers
  final _geminiController = TextEditingController();
  final _huggingFaceController = TextEditingController();
  
  // Generated content
  String? _generatedQuote;
  List<String> _generatedGoals = [];
  String? _generatedCaption;
  String? _yearSummary;
  
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    _pulseAnimation = Tween<double>(begin: 0.95, end: 1.05).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );
    _loadApiKeys();
  }

  @override
  void dispose() {
    _pulseController.dispose();
    _geminiController.dispose();
    _huggingFaceController.dispose();
    super.dispose();
  }

  Future<void> _loadApiKeys() async {
    await _aiService.initialize();
    if (mounted) {
      setState(() {
        _geminiController.text = _aiService.geminiApiKey ?? '';
        _huggingFaceController.text = _aiService.huggingFaceApiKey ?? '';
        _isLoading = false;
      });
    }
  }

  Future<void> _saveGeminiKey() async {
    final key = _geminiController.text.trim();
    if (key.isNotEmpty) {
      await _aiService.setGeminiApiKey(key);
      _showSnackBar('Gemini API key saved! ✅', Colors.green);
    }
  }

  Future<void> _saveHuggingFaceKey() async {
    final key = _huggingFaceController.text.trim();
    if (key.isNotEmpty) {
      await _aiService.setHuggingFaceApiKey(key);
      _showSnackBar('Hugging Face API key saved! ✅', Colors.green);
    }
  }

  Future<void> _generateQuote() async {
    setState(() => _isGenerating = true);
    HapticFeedback.mediumImpact();
    
    final quote = await _aiService.generateMotivationalQuote();
    
    if (mounted) {
      setState(() {
        _generatedQuote = quote;
        _isGenerating = false;
      });
    }
  }

  Future<void> _generateGoals(String category) async {
    setState(() => _isGenerating = true);
    HapticFeedback.mediumImpact();
    
    final goals = await _aiService.generateGoalSuggestions(category: category);
    
    if (mounted) {
      setState(() {
        _generatedGoals = goals;
        _isGenerating = false;
      });
    }
  }

  Future<void> _generateCaption() async {
    setState(() => _isGenerating = true);
    HapticFeedback.mediumImpact();
    
    final months = ['January', 'February', 'March', 'April', 'May', 'June', 
                    'July', 'August', 'September', 'October', 'November', 'December'];
    final month = months[DateTime.now().month - 1];
    
    final caption = await _aiService.generatePhotoCaption(
      month: month,
      photoCount: 25,
    );
    
    if (mounted) {
      setState(() {
        _generatedCaption = caption;
        _isGenerating = false;
      });
    }
  }

  Future<void> _generateYearSummary() async {
    setState(() => _isGenerating = true);
    HapticFeedback.mediumImpact();
    
    final summary = await _aiService.generateYearReviewSummary(
      totalPhotos: 500,
      totalVideos: 50,
      goalsCompleted: 12,
      habitsTracked: 365,
    );
    
    if (mounted) {
      setState(() {
        _yearSummary = summary;
        _isGenerating = false;
      });
    }
  }

  void _showSnackBar(String message, Color color) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: color,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [Color(0xFF1a1a2e), Color(0xFF16213e), Color(0xFF0f3460)],
          ),
        ),
        child: SafeArea(
          child: _isLoading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFF667eea)))
              : Column(
                  children: [
                    _buildHeader(),
                    Expanded(
                      child: ListView(
                        physics: const BouncingScrollPhysics(),
                        padding: EdgeInsets.all(16.w),
                        children: [
                          _buildAIStatusCard(),
                          SizedBox(height: 20.h),
                          _buildApiSetupSection(),
                          SizedBox(height: 24.h),
                          _buildAIFeaturesSection(),
                        ],
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: EdgeInsets.all(16.w),
      child: Row(
        children: [
          const BeautifulBackButton(),
          SizedBox(width: 16.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '🤖 AI Features',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22.sp,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Powered by free AI APIs',
                  style: TextStyle(
                    color: Colors.white60,
                    fontSize: 13.sp,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAIStatusCard() {
    final isConfigured = _aiService.isConfigured;
    
    return ScaleTransition(
      scale: _pulseAnimation,
      child: Container(
        padding: EdgeInsets.all(20.w),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isConfigured
                ? [const Color(0xFF4CD964).withOpacity( 0.3), const Color(0xFF34C759).withOpacity( 0.2)]
                : [const Color(0xFFf093fb).withOpacity( 0.3), const Color(0xFFf5576c).withOpacity( 0.2)],
          ),
          borderRadius: BorderRadius.circular(20.r),
          border: Border.all(
            color: isConfigured ? const Color(0xFF4CD964) : const Color(0xFFf093fb),
            width: 2,
          ),
        ),
        child: Row(
          children: [
            Container(
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: Colors.white.withOpacity( 0.2),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Text(
                isConfigured ? '✅' : '⚙️',
                style: TextStyle(fontSize: 28.sp),
              ),
            ),
            SizedBox(width: 16.w),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    isConfigured ? 'AI is Ready!' : 'Setup Required',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  SizedBox(height: 4.h),
                  Text(
                    isConfigured
                        ? 'You can now use AI-powered features'
                        : 'Add your free API key to enable AI features',
                    style: TextStyle(
                      color: Colors.white70,
                      fontSize: 13.sp,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildApiSetupSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('🔑 API Keys (Free)'),
        SizedBox(height: 12.h),
        
        // Gemini API
        _buildApiKeyCard(
          title: 'Google Gemini',
          subtitle: 'Get free key from ai.google.dev',
          icon: '🌟',
          controller: _geminiController,
          onSave: _saveGeminiKey,
          isSet: _aiService.geminiApiKey != null,
        ),
        SizedBox(height: 12.h),
        
        // Hugging Face API
        _buildApiKeyCard(
          title: 'Hugging Face',
          subtitle: 'Get free key from huggingface.co',
          icon: '🤗',
          controller: _huggingFaceController,
          onSave: _saveHuggingFaceKey,
          isSet: _aiService.huggingFaceApiKey != null,
        ),
      ],
    );
  }

  Widget _buildApiKeyCard({
    required String title,
    required String subtitle,
    required String icon,
    required TextEditingController controller,
    required VoidCallback onSave,
    required bool isSet,
  }) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity( 0.05),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(
          color: isSet ? const Color(0xFF4CD964).withOpacity( 0.5) : Colors.white.withOpacity( 0.1),
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(icon, style: TextStyle(fontSize: 24.sp)),
              SizedBox(width: 12.w),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 16.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (isSet) ...[
                          SizedBox(width: 8.w),
                          Icon(Icons.check_circle, color: const Color(0xFF4CD964), size: 18.sp),
                        ],
                      ],
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(color: Colors.white54, fontSize: 12.sp),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: controller,
                  obscureText: true,
                  style: TextStyle(color: Colors.white, fontSize: 14.sp),
                  decoration: InputDecoration(
                    hintText: 'Paste your API key here',
                    hintStyle: TextStyle(color: Colors.white38, fontSize: 13.sp),
                    filled: true,
                    fillColor: Colors.white.withOpacity( 0.1),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(10.r),
                      borderSide: BorderSide.none,
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 10.h),
                  ),
                ),
              ),
              SizedBox(width: 10.w),
              GestureDetector(
                onTap: onSave,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 10.h),
                  decoration: BoxDecoration(
                    color: const Color(0xFF667eea),
                    borderRadius: BorderRadius.circular(10.r),
                  ),
                  child: Text(
                    'Save',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 14.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildAIFeaturesSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildSectionTitle('✨ AI Features'),
        SizedBox(height: 12.h),
        
        // Motivational Quote Generator
        _buildFeatureCard(
          title: '💬 Motivational Quote',
          subtitle: 'Generate inspiring quotes',
          result: _generatedQuote,
          onGenerate: _generateQuote,
        ),
        SizedBox(height: 12.h),
        
        // Goal Suggestions
        _buildFeatureCard(
          title: '🎯 Smart Goal Ideas',
          subtitle: 'AI-powered goal suggestions',
          result: _generatedGoals.isNotEmpty ? _generatedGoals.join('\n• ') : null,
          onGenerate: () => _showCategoryPicker(),
        ),
        SizedBox(height: 12.h),
        
        // Photo Caption
        _buildFeatureCard(
          title: '📸 Photo Caption',
          subtitle: 'Generate captions for memories',
          result: _generatedCaption,
          onGenerate: _generateCaption,
        ),
        SizedBox(height: 12.h),
        
        // Year Summary
        _buildFeatureCard(
          title: '📊 Year Review Summary',
          subtitle: 'AI-generated year summary',
          result: _yearSummary,
          onGenerate: _generateYearSummary,
        ),
        
        SizedBox(height: 24.h),
        _buildInfoCard(),
      ],
    );
  }

  Widget _buildFeatureCard({
    required String title,
    required String subtitle,
    String? result,
    required VoidCallback onGenerate,
  }) {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity( 0.05),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: Colors.white.withOpacity( 0.1)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16.sp,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      subtitle,
                      style: TextStyle(color: Colors.white54, fontSize: 12.sp),
                    ),
                  ],
                ),
              ),
              GestureDetector(
                onTap: _isGenerating ? null : onGenerate,
                child: Container(
                  padding: EdgeInsets.symmetric(horizontal: 16.w, vertical: 8.h),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                    ),
                    borderRadius: BorderRadius.circular(20.r),
                  ),
                  child: _isGenerating
                      ? SizedBox(
                          width: 20.w,
                          height: 20.w,
                          child: const CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : Text(
                          'Generate',
                          style: TextStyle(
                            color: Colors.white,
                            fontSize: 13.sp,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                ),
              ),
            ],
          ),
          if (result != null) ...[
            SizedBox(height: 12.h),
            Container(
              width: double.infinity,
              padding: EdgeInsets.all(12.w),
              decoration: BoxDecoration(
                color: const Color(0xFF667eea).withOpacity( 0.2),
                borderRadius: BorderRadius.circular(12.r),
              ),
              child: Text(
                result.startsWith('•') ? result : '• $result',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 14.sp,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  void _showCategoryPicker() {
    final categories = ['Health', 'Career', 'Finance', 'Personal', 'Relationships', 'Learning'];
    
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1a1a2e),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20.r)),
      ),
      builder: (context) => Padding(
        padding: EdgeInsets.all(20.w),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Select Category',
              style: TextStyle(
                color: Colors.white,
                fontSize: 18.sp,
                fontWeight: FontWeight.bold,
              ),
            ),
            SizedBox(height: 16.h),
            Wrap(
              spacing: 10.w,
              runSpacing: 10.h,
              children: categories.map((cat) {
                return GestureDetector(
                  onTap: () {
                    Navigator.pop(context);
                    _generateGoals(cat);
                  },
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 20.w, vertical: 12.h),
                    decoration: BoxDecoration(
                      color: const Color(0xFF667eea).withOpacity( 0.3),
                      borderRadius: BorderRadius.circular(20.r),
                      border: Border.all(color: const Color(0xFF667eea)),
                    ),
                    child: Text(
                      cat,
                      style: TextStyle(color: Colors.white, fontSize: 14.sp),
                    ),
                  ),
                );
              }).toList(),
            ),
            SizedBox(height: 20.h),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard() {
    return Container(
      padding: EdgeInsets.all(16.w),
      decoration: BoxDecoration(
        color: const Color(0xFFFFD700).withOpacity( 0.1),
        borderRadius: BorderRadius.circular(16.r),
        border: Border.all(color: const Color(0xFFFFD700).withOpacity( 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('💡', style: TextStyle(fontSize: 20.sp)),
              SizedBox(width: 8.w),
              Text(
                'How to get free API keys',
                style: TextStyle(
                  color: const Color(0xFFFFD700),
                  fontSize: 16.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
          SizedBox(height: 12.h),
          _buildInfoStep('1', 'Google Gemini: Visit ai.google.dev and sign in with Google'),
          _buildInfoStep('2', 'Click "Get API Key" and create a new key'),
          _buildInfoStep('3', 'Hugging Face: Visit huggingface.co/settings/tokens'),
          _buildInfoStep('4', 'Create a free account and generate a token'),
        ],
      ),
    );
  }

  Widget _buildInfoStep(String number, String text) {
    return Padding(
      padding: EdgeInsets.only(bottom: 8.h),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 20.w,
            height: 20.w,
            decoration: BoxDecoration(
              color: const Color(0xFFFFD700).withOpacity( 0.3),
              borderRadius: BorderRadius.circular(10.r),
            ),
            child: Center(
              child: Text(
                number,
                style: TextStyle(
                  color: const Color(0xFFFFD700),
                  fontSize: 12.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          SizedBox(width: 10.w),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: Colors.white70, fontSize: 13.sp),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: TextStyle(
        color: Colors.white,
        fontSize: 18.sp,
        fontWeight: FontWeight.bold,
      ),
    );
  }
}
