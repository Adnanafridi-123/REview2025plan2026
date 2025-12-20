import 'dart:math';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';
import '../../widgets/beautiful_back_button.dart';
import '../../widgets/lottie_animations.dart';
import '../../utils/constants.dart';

/// Memory Quiz Screen
/// Fun quiz testing your memory of the year
class MemoryQuizScreen extends StatefulWidget {
  const MemoryQuizScreen({super.key});

  @override
  State<MemoryQuizScreen> createState() => _MemoryQuizScreenState();
}

class _MemoryQuizScreenState extends State<MemoryQuizScreen>
    with TickerProviderStateMixin {
  bool _isLoading = true;
  List<AssetEntity> _allPhotos = [];
  Map<int, List<AssetEntity>> _photosByMonth = {};
  
  // Quiz state
  int _currentQuestion = 0;
  int _score = 0;
  int _totalQuestions = 10;
  bool _quizStarted = false;
  bool _quizEnded = false;
  bool _answered = false;
  int? _selectedAnswer;
  int? _correctAnswer;
  
  // Current question data
  String _questionText = '';
  List<String> _options = [];
  Uint8List? _questionImage;
  String _questionType = '';
  
  late AnimationController _progressController;
  late AnimationController _resultController;
  late Animation<double> _resultAnimation;
  
  final Random _random = Random();

  final List<String> _monthNames = [
    'January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December'
  ];

  @override
  void initState() {
    super.initState();
    _progressController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _resultController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    );
    _resultAnimation = CurvedAnimation(
      parent: _resultController,
      curve: Curves.elasticOut,
    );
    _loadPhotos();
  }

  @override
  void dispose() {
    _progressController.dispose();
    _resultController.dispose();
    super.dispose();
  }

  Future<void> _loadPhotos() async {
    try {
      final permission = await PhotoManager.requestPermissionExtend();
      if (!permission.isAuth) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final albums = await PhotoManager.getAssetPathList(
        type: RequestType.image,
        filterOption: FilterOptionGroup(
          createTimeCond: DateTimeCond(
            min: AppConstants.reviewYearStart,
            max: AppConstants.reviewYearEnd,
          ),
        ),
      );

      if (albums.isEmpty) {
        if (mounted) setState(() => _isLoading = false);
        return;
      }

      final count = await albums.first.assetCountAsync;
      final assets = await albums.first.getAssetListRange(start: 0, end: count);

      Set<String> seenIds = {};
      List<AssetEntity> photos = [];
      Map<int, List<AssetEntity>> byMonth = {};

      for (final asset in assets) {
        if (seenIds.contains(asset.id)) continue;
        if (asset.createDateTime.year != AppConstants.reviewYear) continue;
        seenIds.add(asset.id);
        
        photos.add(asset);
        final month = asset.createDateTime.month;
        byMonth.putIfAbsent(month, () => []);
        byMonth[month]!.add(asset);
      }

      if (mounted) {
        setState(() {
          _allPhotos = photos;
          _photosByMonth = byMonth;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _startQuiz() {
    setState(() {
      _quizStarted = true;
      _currentQuestion = 0;
      _score = 0;
      _quizEnded = false;
    });
    _generateQuestion();
  }

  Future<void> _generateQuestion() async {
    if (_allPhotos.length < 4) return;

    setState(() {
      _answered = false;
      _selectedAnswer = null;
      _correctAnswer = null;
      _questionImage = null;
    });

    // Question types
    final questionTypes = ['month', 'count', 'first_last', 'day'];
    _questionType = questionTypes[_random.nextInt(questionTypes.length)];

    switch (_questionType) {
      case 'month':
        await _generateMonthQuestion();
        break;
      case 'count':
        _generateCountQuestion();
        break;
      case 'first_last':
        await _generateFirstLastQuestion();
        break;
      case 'day':
        await _generateDayQuestion();
        break;
    }
  }

  Future<void> _generateMonthQuestion() async {
    // Pick a random photo and ask which month it's from
    final photo = _allPhotos[_random.nextInt(_allPhotos.length)];
    final correctMonth = photo.createDateTime.month;
    
    final data = await photo.thumbnailDataWithSize(const ThumbnailSize.square(600));
    
    // Generate wrong answers
    List<int> wrongMonths = [];
    while (wrongMonths.length < 3) {
      final month = _random.nextInt(12) + 1;
      if (month != correctMonth && !wrongMonths.contains(month)) {
        wrongMonths.add(month);
      }
    }

    // Create options
    List<Map<String, dynamic>> optionsList = [
      {'month': correctMonth, 'isCorrect': true},
      ...wrongMonths.map((m) => {'month': m, 'isCorrect': false}),
    ];
    optionsList.shuffle();

    _correctAnswer = optionsList.indexWhere((o) => o['isCorrect'] == true);

    if (mounted) {
      setState(() {
        _questionText = 'Which month was this photo taken? 📸';
        _options = optionsList.map((o) => _monthNames[o['month'] - 1]).toList();
        _questionImage = data;
      });
    }
  }

  void _generateCountQuestion() {
    // Ask about photo counts
    final months = _photosByMonth.keys.toList();
    if (months.isEmpty) return;

    final targetMonth = months[_random.nextInt(months.length)];
    final correctCount = _photosByMonth[targetMonth]!.length;

    // Generate options
    List<int> options = [correctCount];
    while (options.length < 4) {
      int variation = _random.nextInt(20) - 10;
      int option = (correctCount + variation).clamp(1, 999);
      if (!options.contains(option)) {
        options.add(option);
      }
    }
    options.shuffle();
    _correctAnswer = options.indexOf(correctCount);

    setState(() {
      _questionText = 'How many photos did you take in ${_monthNames[targetMonth - 1]}? 🤔';
      _options = options.map((o) => o.toString()).toList();
    });
  }

  Future<void> _generateFirstLastQuestion() async {
    // Ask about first or last photo
    final isFirst = _random.nextBool();
    final sortedPhotos = List<AssetEntity>.from(_allPhotos)
      ..sort((a, b) => a.createDateTime.compareTo(b.createDateTime));
    
    final targetPhoto = isFirst ? sortedPhotos.first : sortedPhotos.last;
    final data = await targetPhoto.thumbnailDataWithSize(const ThumbnailSize.square(600));
    
    final correctDate = targetPhoto.createDateTime;
    final correctOption = '${correctDate.day} ${_monthNames[correctDate.month - 1]}';

    // Generate wrong answers
    List<String> options = [correctOption];
    while (options.length < 4) {
      final randomPhoto = _allPhotos[_random.nextInt(_allPhotos.length)];
      final date = randomPhoto.createDateTime;
      final option = '${date.day} ${_monthNames[date.month - 1]}';
      if (!options.contains(option)) {
        options.add(option);
      }
    }
    options.shuffle();
    _correctAnswer = options.indexOf(correctOption);

    setState(() {
      _questionText = isFirst 
          ? 'When did you take your FIRST photo of ${AppConstants.reviewYear}? 📅'
          : 'When did you take your LAST photo of ${AppConstants.reviewYear}? 📅';
      _options = options;
      _questionImage = data;
    });
  }

  Future<void> _generateDayQuestion() async {
    // Ask about day of week for a photo
    final photo = _allPhotos[_random.nextInt(_allPhotos.length)];
    final correctDay = photo.createDateTime.weekday;
    final dayNames = ['Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday', 'Sunday'];
    
    final data = await photo.thumbnailDataWithSize(const ThumbnailSize.square(600));

    // Generate options (all days)
    List<int> options = [correctDay];
    while (options.length < 4) {
      final day = _random.nextInt(7) + 1;
      if (!options.contains(day)) {
        options.add(day);
      }
    }
    options.shuffle();
    _correctAnswer = options.indexOf(correctDay);

    setState(() {
      _questionText = 'What day of the week was this photo taken? 🗓️';
      _options = options.map((d) => dayNames[d - 1]).toList();
      _questionImage = data;
    });
  }

  void _selectAnswer(int index) {
    if (_answered) return;
    
    HapticFeedback.mediumImpact();
    
    setState(() {
      _answered = true;
      _selectedAnswer = index;
      if (index == _correctAnswer) {
        _score++;
      }
    });

    // Move to next question after delay
    Future.delayed(const Duration(milliseconds: 1500), () {
      if (_currentQuestion < _totalQuestions - 1) {
        setState(() => _currentQuestion++);
        _generateQuestion();
      } else {
        setState(() => _quizEnded = true);
        _resultController.forward();
      }
    });
  }

  void _restartQuiz() {
    _resultController.reset();
    _startQuiz();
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
              ? _buildLoading()
              : _allPhotos.length < 4
                  ? _buildNotEnoughPhotos()
                  : !_quizStarted
                      ? _buildStartScreen()
                      : _quizEnded
                          ? _buildResultScreen()
                          : _buildQuizScreen(),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          LottieWidgets.loading(size: 120),
          const SizedBox(height: 24),
          const Text('Preparing your quiz...', style: TextStyle(color: Colors.white, fontSize: 18)),
        ],
      ),
    );
  }

  Widget _buildNotEnoughPhotos() {
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: LottieEmptyState(
            title: 'Not Enough Photos',
            subtitle: 'You need at least 4 photos to play the quiz',
            buttonText: 'Go Back',
            onButtonPressed: () => Navigator.pop(context),
          ),
        ),
      ],
    );
  }

  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const BeautifulBackButton(),
          const SizedBox(width: 16),
          const Expanded(
            child: Text(
              'Memory Quiz',
              style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
            ),
          ),
          if (_quizStarted && !_quizEnded)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFFFFD700),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '⭐ $_score',
                style: const TextStyle(color: Colors.black, fontWeight: FontWeight.bold),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildStartScreen() {
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Text('🧠', style: TextStyle(fontSize: 80)),
                const SizedBox(height: 24),
                const Text(
                  'Memory Quiz',
                  style: TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                Text(
                  'Test your memory of ${AppConstants.reviewYear}!',
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                ),
                const SizedBox(height: 32),
                Container(
                  padding: const EdgeInsets.all(20),
                  margin: const EdgeInsets.symmetric(horizontal: 40),
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.3),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      _buildInfoRow('📸', '${_allPhotos.length} photos'),
                      const SizedBox(height: 12),
                      _buildInfoRow('❓', '$_totalQuestions questions'),
                      const SizedBox(height: 12),
                      _buildInfoRow('🎯', 'Guess months, dates \n &/more'),
                    ],
                  ),
                ),
                const SizedBox(height: 40),
                ElevatedButton(
                  onPressed: _startQuiz,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF667eea),
                    padding: const EdgeInsets.symmetric(horizontal: 48, vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                  child: const Text(
                    'Start Quiz 🚀',
                    style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildInfoRow(String emoji, String text) {
    return Row(
      children: [
        Text(emoji, style: const TextStyle(fontSize: 24)),
        const SizedBox(width: 12),
        Text(text, style: const TextStyle(color: Colors.white, fontSize: 16)),
      ],
    );
  }

  Widget _buildQuizScreen() {
    return Column(
      children: [
        _buildHeader(),
        // Progress bar
        Container(
          margin: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'Question ${_currentQuestion + 1}/$_totalQuestions',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                  Text(
                    '${((_currentQuestion + 1) / _totalQuestions * 100).toInt()}%',
                    style: const TextStyle(color: Colors.white70, fontSize: 14),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: LinearProgressIndicator(
                  value: (_currentQuestion + 1) / _totalQuestions,
                  backgroundColor: Colors.white.withOpacity(0.3),
                  valueColor: const AlwaysStoppedAnimation(Color(0xFF667eea)),
                  minHeight: 8,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 20),
        // Question
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(16),
            child: Column(
              children: [
                // Question image if any
                if (_questionImage != null)
                  Container(
                    height: 200,
                    margin: const EdgeInsets.only(bottom: 20),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFF667eea).withOpacity(0.3),
                          blurRadius: 20,
                        ),
                      ],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.memory(_questionImage!, fit: BoxFit.cover),
                    ),
                  ),
                // Question text
                Text(
                  _questionText,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                // Options
                ...List.generate(_options.length, (index) {
                  final isSelected = _selectedAnswer == index;
                  final isCorrect = _correctAnswer == index;
                  
                  Color bgColor = Colors.white.withOpacity(0.3);
                  Color borderColor = Colors.white.withOpacity(0.3);
                  
                  if (_answered) {
                    if (isCorrect) {
                      bgColor = const Color(0xFF4CD964).withOpacity(0.3);
                      borderColor = const Color(0xFF4CD964);
                    } else if (isSelected && !isCorrect) {
                      bgColor = Colors.red.withOpacity(0.3);
                      borderColor = Colors.red;
                    }
                  } else if (isSelected) {
                    bgColor = const Color(0xFF667eea).withOpacity(0.3);
                    borderColor = const Color(0xFF667eea);
                  }
                  
                  return GestureDetector(
                    onTap: () => _selectAnswer(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 300),
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(color: borderColor, width: 2),
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 32,
                            height: 32,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.3),
                              shape: BoxShape.circle,
                            ),
                            child: Center(
                              child: Text(
                                String.fromCharCode(65 + index),
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Text(
                              _options[index],
                              style: const TextStyle(color: Colors.white, fontSize: 16),
                            ),
                          ),
                          if (_answered && isCorrect)
                            const Icon(Icons.check_circle, color: Color(0xFF4CD964)),
                          if (_answered && isSelected && !isCorrect)
                            const Icon(Icons.cancel, color: Colors.red),
                        ],
                      ),
                    ),
                  );
                }),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildResultScreen() {
    final percentage = (_score / _totalQuestions * 100).toInt();
    String emoji;
    String message;
    Color color;

    if (percentage >= 80) {
      emoji = '🏆';
      message = 'Amazing Memory!';
      color = const Color(0xFFFFD700);
    } else if (percentage >= 60) {
      emoji = '🌟';
      message = 'Great Job!';
      color = const Color(0xFF4CD964);
    } else if (percentage >= 40) {
      emoji = '👍';
      message = 'Good Try!';
      color = const Color(0xFF667eea);
    } else {
      emoji = '🤔';
      message = 'Keep Practicing!';
      color = const Color(0xFFf093fb);
    }

    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: Center(
            child: ScaleTransition(
              scale: _resultAnimation,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(emoji, style: const TextStyle(fontSize: 80)),
                  const SizedBox(height: 24),
                  Text(
                    message,
                    style: TextStyle(color: color, fontSize: 32, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    '$_score/$_totalQuestions correct',
                    style: const TextStyle(color: Colors.white, fontSize: 24),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '$percentage%',
                    style: TextStyle(color: color, fontSize: 48, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 40),
                  Wrap(
                    alignment: WrapAlignment.center,
                    spacing: 16,
                    runSpacing: 12,
                    children: [
                      ElevatedButton.icon(
                        onPressed: _restartQuiz,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF667eea),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.refresh, color: Colors.white, size: 20),
                        label: const Text('Play Again', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14)),
                      ),
                      ElevatedButton.icon(
                        onPressed: () => Navigator.pop(context),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white.withOpacity(0.3),
                          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                        icon: const Icon(Icons.home, color: Colors.white, size: 20),
                        label: const Text('Done', style: TextStyle(color: Colors.white, fontSize: 14)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

