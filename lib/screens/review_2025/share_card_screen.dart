import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:path_provider/path_provider.dart';
import 'package:gal/gal.dart';
import 'package:share_plus/share_plus.dart';
import '../../widgets/beautiful_back_button.dart';
import '../../widgets/lottie_animations.dart';
import '../../utils/constants.dart';

/// Share Card Screen
/// Create beautiful shareable cards with photos and quotes
class ShareCardScreen extends StatefulWidget {
  const ShareCardScreen({super.key});

  @override
  State<ShareCardScreen> createState() => _ShareCardScreenState();
}

class _ShareCardScreenState extends State<ShareCardScreen> {
  bool _isLoading = true;
  bool _isSaving = false;
  List<AssetEntity> _photos = [];
  AssetEntity? _selectedPhoto;
  Uint8List? _selectedPhotoData;
  int _selectedTemplateIndex = 0;
  int _selectedQuoteIndex = 0;
  String _customText = '';
  bool _showQuote = true;
  
  final GlobalKey _cardKey = GlobalKey();
  final TextEditingController _textController = TextEditingController();

  // Card Templates
  final List<Map<String, dynamic>> _templates = [
    {
      'name': 'Minimal',
      'bgColor': Colors.white,
      'textColor': Colors.black87,
      'overlay': false,
      'gradient': null,
    },
    {
      'name': 'Dark',
      'bgColor': Color(0xFF1a1a2e),
      'textColor': Colors.white,
      'overlay': true,
      'gradient': null,
    },
    {
      'name': 'Sunset',
      'bgColor': null,
      'textColor': Colors.white,
      'overlay': true,
      'gradient': [Color(0xFFf093fb), Color(0xFFf5576c)],
    },
    {
      'name': 'Ocean',
      'bgColor': null,
      'textColor': Colors.white,
      'overlay': true,
      'gradient': [Color(0xFF667eea), Color(0xFF764ba2)],
    },
    {
      'name': 'Forest',
      'bgColor': null,
      'textColor': Colors.white,
      'overlay': true,
      'gradient': [Color(0xFF11998e), Color(0xFF38ef7d)],
    },
    {
      'name': 'Golden',
      'bgColor': null,
      'textColor': Colors.white,
      'overlay': true,
      'gradient': [Color(0xFFf7971e), Color(0xFFffd200)],
    },
  ];

  // Inspirational Quotes
  final List<String> _quotes = [
    '"The best is yet to come" ✨',
    '"Grateful for every moment" 🙏',
    '"Making memories" 📸',
    '"Living my best life" 🌟',
    '"Blessed beyond measure" 💫',
    '"Adventures await" 🌍',
    '"Dream big, work hard" 💪',
    '"Stay positive" ☀️',
    '"Life is beautiful" 🌸',
    '"New chapter, new story" 📖',
    '"Chasing dreams" 🚀',
    '"Forever grateful" ❤️',
  ];

  @override
  void initState() {
    super.initState();
    _loadPhotos();
  }

  @override
  void dispose() {
    _textController.dispose();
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

      final Set<String> seenIds = {};
      final List<AssetEntity> uniquePhotos = [];
      
      for (final asset in assets) {
        if (!seenIds.contains(asset.id) && 
            asset.createDateTime.year == AppConstants.reviewYear) {
          seenIds.add(asset.id);
          uniquePhotos.add(asset);
        }
      }

      uniquePhotos.sort((a, b) => b.createDateTime.compareTo(a.createDateTime));

      if (mounted) {
        setState(() {
          _photos = uniquePhotos;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _selectPhoto(AssetEntity photo) async {
    final data = await photo.thumbnailDataWithSize(
      const ThumbnailSize(1080, 1920),
      quality: 95,
    );
    
    if (mounted) {
      setState(() {
        _selectedPhoto = photo;
        _selectedPhotoData = data;
      });
    }
    HapticFeedback.selectionClick();
  }

  Future<void> _saveCard() async {
    if (_selectedPhoto == null) return;
    
    setState(() => _isSaving = true);
    
    try {
      final boundary = _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw Exception('Could not capture card');
      
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw Exception('Could not convert to bytes');
      
      final bytes = byteData.buffer.asUint8List();
      
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final file = File('${tempDir.path}/share_card_$timestamp.png');
      await file.writeAsBytes(bytes);
      
      await Gal.putImage(file.path, album: '${AppConstants.reviewYear} Memories');
      await file.delete();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Text('Card saved to gallery! 🎨'),
              ],
            ),
            backgroundColor: Colors.green,
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  Future<void> _shareCard() async {
    if (_selectedPhoto == null) return;
    
    setState(() => _isSaving = true);
    
    try {
      final boundary = _cardKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw Exception('Could not capture card');
      
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw Exception('Could not convert to bytes');
      
      final bytes = byteData.buffer.asUint8List();
      
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final file = File('${tempDir.path}/share_card_$timestamp.png');
      await file.writeAsBytes(bytes);
      
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'My ${AppConstants.reviewYear} Memory ✨',
      );
      
      await file.delete();
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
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
              : _photos.isEmpty
                  ? _buildEmpty()
                  : _buildContent(),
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
          const Text(
            'Loading photos...',
            style: TextStyle(color: Colors.white, fontSize: 18),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty() {
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: LottieEmptyState(
            title: 'No Photos Found',
            subtitle: 'No photos from ${AppConstants.reviewYear}',
            buttonText: 'Go Back',
            onButtonPressed: () => Navigator.pop(context),
          ),
        ),
      ],
    );
  }

  Widget _buildContent() {
    return Column(
      children: [
        _buildHeader(),
        Expanded(
          child: SingleChildScrollView(
            child: Column(
              children: [
                _buildCardPreview(),
                _buildTemplateSelector(),
                if (_showQuote) _buildQuoteSelector(),
                _buildCustomTextInput(),
                _buildPhotoSelector(),
                const SizedBox(height: 100),
              ],
            ),
          ),
        ),
        _buildBottomBar(),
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Share Card',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Create beautiful shareable cards',
                  style: TextStyle(color: Colors.white60, fontSize: 13),
                ),
              ],
            ),
          ),
          // Toggle quote
          GestureDetector(
            onTap: () {
              setState(() => _showQuote = !_showQuote);
              HapticFeedback.selectionClick();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: _showQuote ? const Color(0xFFf093fb) : Colors.white.withOpacity( 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Row(
                children: [
                  Icon(
                    _showQuote ? Icons.format_quote : Icons.format_quote_outlined,
                    color: Colors.white,
                    size: 18,
                  ),
                  const SizedBox(width: 4),
                  Text(
                    _showQuote ? 'Quote On' : 'Quote Off',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCardPreview() {
    final template = _templates[_selectedTemplateIndex];
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 24),
      child: RepaintBoundary(
        key: _cardKey,
        child: AspectRatio(
          aspectRatio: 4 / 5,
          child: Container(
            decoration: BoxDecoration(
              color: template['bgColor'] as Color?,
              gradient: template['gradient'] != null
                  ? LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: (template['gradient'] as List<Color>),
                    )
                  : null,
              borderRadius: BorderRadius.circular(20),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity( 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  // Photo
                  if (_selectedPhotoData != null)
                    Image.memory(
                      _selectedPhotoData!,
                      fit: BoxFit.cover,
                    )
                  else
                    Container(
                      color: Colors.black26,
                      child: const Center(
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.add_photo_alternate, color: Colors.white38, size: 48),
                            SizedBox(height: 12),
                            Text('Select a photo', style: TextStyle(color: Colors.white54)),
                          ],
                        ),
                      ),
                    ),
                  
                  // Overlay
                  if (template['overlay'] == true && _selectedPhotoData != null)
                    Container(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            Colors.transparent,
                            Colors.black.withOpacity( 0.6),
                          ],
                        ),
                      ),
                    ),
                  
                  // Text content
                  Positioned(
                    bottom: 24,
                    left: 24,
                    right: 24,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (_showQuote || _customText.isNotEmpty)
                          Text(
                            _customText.isNotEmpty ? _customText : _quotes[_selectedQuoteIndex],
                            style: TextStyle(
                              color: template['textColor'] as Color,
                              fontSize: 18,
                              fontWeight: FontWeight.w600,
                              shadows: template['overlay'] == true
                                  ? [const Shadow(color: Colors.black54, blurRadius: 10)]
                                  : null,
                            ),
                          ),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: Colors.white.withOpacity( 0.2),
                                borderRadius: BorderRadius.circular(12),
                              ),
                              child: Text(
                                '${AppConstants.reviewYear}',
                                style: TextStyle(
                                  color: template['textColor'] as Color,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            const Spacer(),
                            Text(
                              'Reflect Plan',
                              style: TextStyle(
                                color: (template['textColor'] as Color).withOpacity( 0.7),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTemplateSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 20, 24, 12),
          child: Text(
            'Style',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        SizedBox(
          height: 50,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: _templates.length,
            itemBuilder: (context, index) {
              final template = _templates[index];
              final isSelected = _selectedTemplateIndex == index;
              
              return GestureDetector(
                onTap: () {
                  setState(() => _selectedTemplateIndex = index);
                  HapticFeedback.selectionClick();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  margin: const EdgeInsets.only(right: 10),
                  decoration: BoxDecoration(
                    color: template['bgColor'] as Color? ?? Colors.transparent,
                    gradient: template['gradient'] != null
                        ? LinearGradient(colors: template['gradient'] as List<Color>)
                        : null,
                    borderRadius: BorderRadius.circular(25),
                    border: isSelected
                        ? Border.all(color: const Color(0xFFFFD700), width: 2)
                        : Border.all(color: Colors.white24),
                  ),
                  child: Center(
                    child: Text(
                      template['name'] as String,
                      style: TextStyle(
                        color: template['textColor'] as Color,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildQuoteSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(24, 20, 24, 12),
          child: Text(
            'Quote',
            style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
          ),
        ),
        SizedBox(
          height: 40,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: _quotes.length,
            itemBuilder: (context, index) {
              final isSelected = _selectedQuoteIndex == index;
              
              return GestureDetector(
                onTap: () {
                  setState(() {
                    _selectedQuoteIndex = index;
                    _customText = '';
                    _textController.clear();
                  });
                  HapticFeedback.selectionClick();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 14),
                  margin: const EdgeInsets.only(right: 8),
                  decoration: BoxDecoration(
                    color: isSelected ? const Color(0xFF667eea) : Colors.white.withOpacity( 0.1),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: Center(
                    child: Text(
                      _quotes[index],
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 12,
                        fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildCustomTextInput() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
      child: TextField(
        controller: _textController,
        onChanged: (value) => setState(() => _customText = value),
        style: const TextStyle(color: Colors.white),
        decoration: InputDecoration(
          hintText: 'Or write your own text...',
          hintStyle: TextStyle(color: Colors.white.withOpacity( 0.5)),
          filled: true,
          fillColor: Colors.white.withOpacity( 0.1),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          prefixIcon: const Icon(Icons.edit, color: Colors.white54),
          suffixIcon: _customText.isNotEmpty
              ? IconButton(
                  icon: const Icon(Icons.clear, color: Colors.white54),
                  onPressed: () {
                    setState(() {
                      _customText = '';
                      _textController.clear();
                    });
                  },
                )
              : null,
        ),
      ),
    );
  }

  Widget _buildPhotoSelector() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(24, 20, 24, 12),
          child: Row(
            children: [
              const Text(
                'Select Photo',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              Text(
                '${_photos.length} photos',
                style: const TextStyle(color: Colors.white54, fontSize: 12),
              ),
            ],
          ),
        ),
        SizedBox(
          height: 80,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 24),
            itemCount: _photos.length,
            itemBuilder: (context, index) {
              final photo = _photos[index];
              final isSelected = _selectedPhoto?.id == photo.id;
              
              return GestureDetector(
                onTap: () => _selectPhoto(photo),
                child: FutureBuilder<Uint8List?>(
                  future: photo.thumbnailDataWithSize(const ThumbnailSize.square(200)),
                  builder: (context, snapshot) {
                    return AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      width: 70,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: isSelected
                            ? Border.all(color: const Color(0xFFFFD700), width: 3)
                            : null,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(isSelected ? 7 : 10),
                        child: snapshot.hasData && snapshot.data != null
                            ? Image.memory(snapshot.data!, fit: BoxFit.cover)
                            : Container(
                                color: Colors.white.withOpacity( 0.1),
                                child: const Center(
                                  child: CircularProgressIndicator(strokeWidth: 2),
                                ),
                              ),
                      ),
                    );
                  },
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Colors.transparent,
            const Color(0xFF1a1a2e).withOpacity( 0.9),
            const Color(0xFF1a1a2e),
          ],
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _selectedPhoto != null && !_isSaving ? _saveCard : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CD964),
                disabledBackgroundColor: Colors.white.withOpacity( 0.1),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: _isSaving
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.save_alt, color: Colors.white),
              label: Text(
                _isSaving ? 'Saving...' : 'Save',
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: _selectedPhoto != null && !_isSaving ? _shareCard : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF667eea),
                disabledBackgroundColor: Colors.white.withOpacity( 0.1),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.share, color: Colors.white),
              label: const Text(
                'Share',
                style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
