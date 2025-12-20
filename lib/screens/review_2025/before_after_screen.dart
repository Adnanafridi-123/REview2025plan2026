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

/// Before/After Photo Comparison Screen
/// Compare two photos with an interactive slider
class BeforeAfterScreen extends StatefulWidget {
  const BeforeAfterScreen({super.key});

  @override
  State<BeforeAfterScreen> createState() => _BeforeAfterScreenState();
}

class _BeforeAfterScreenState extends State<BeforeAfterScreen>
    with TickerProviderStateMixin {
  bool _isLoading = true;
  bool _isSaving = false;
  List<AssetEntity> _photos = [];
  
  AssetEntity? _beforePhoto;
  AssetEntity? _afterPhoto;
  Uint8List? _beforeData;
  Uint8List? _afterData;
  
  double _sliderPosition = 0.5;
  bool _isVertical = false;
  int _selectedStyle = 0;
  
  final GlobalKey _comparisonKey = GlobalKey();
  
  late AnimationController _animController;
  late Animation<double> _pulseAnimation;

  final List<Map<String, dynamic>> _styles = [
    {'name': 'Slider', 'icon': Icons.compare},
    {'name': 'Side by Side', 'icon': Icons.view_column},
    {'name': 'Stacked', 'icon': Icons.view_agenda},
    {'name': 'Fade', 'icon': Icons.blur_on},
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 1500),
      vsync: this,
    )..repeat(reverse: true);
    
    _pulseAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(parent: _animController, curve: Curves.easeInOut),
    );
    
    _loadPhotos();
  }

  @override
  void dispose() {
    _animController.dispose();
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

      // Sort by date (oldest first for before/after)
      uniquePhotos.sort((a, b) => a.createDateTime.compareTo(b.createDateTime));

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

  Future<void> _selectBeforePhoto(AssetEntity photo) async {
    final data = await photo.thumbnailDataWithSize(
      const ThumbnailSize(1080, 1920),
      quality: 95,
    );
    
    if (mounted) {
      setState(() {
        _beforePhoto = photo;
        _beforeData = data;
      });
    }
    HapticFeedback.selectionClick();
  }

  Future<void> _selectAfterPhoto(AssetEntity photo) async {
    final data = await photo.thumbnailDataWithSize(
      const ThumbnailSize(1080, 1920),
      quality: 95,
    );
    
    if (mounted) {
      setState(() {
        _afterPhoto = photo;
        _afterData = data;
      });
    }
    HapticFeedback.selectionClick();
  }

  void _swapPhotos() {
    setState(() {
      final tempPhoto = _beforePhoto;
      final tempData = _beforeData;
      _beforePhoto = _afterPhoto;
      _beforeData = _afterData;
      _afterPhoto = tempPhoto;
      _afterData = tempData;
    });
    HapticFeedback.mediumImpact();
  }

  Future<void> _saveComparison() async {
    if (_beforePhoto == null || _afterPhoto == null) return;
    
    setState(() => _isSaving = true);
    
    try {
      final boundary = _comparisonKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw Exception('Could not capture');
      
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw Exception('Could not convert');
      
      final bytes = byteData.buffer.asUint8List();
      
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final file = File('${tempDir.path}/comparison_$timestamp.png');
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
                Text('Comparison saved! 📸'),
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

  Future<void> _shareComparison() async {
    if (_beforePhoto == null || _afterPhoto == null) return;
    
    setState(() => _isSaving = true);
    
    try {
      final boundary = _comparisonKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw Exception('Could not capture');
      
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw Exception('Could not convert');
      
      final bytes = byteData.buffer.asUint8List();
      
      final tempDir = await getTemporaryDirectory();
      final file = File('${tempDir.path}/comparison_${DateTime.now().millisecondsSinceEpoch}.png');
      await file.writeAsBytes(bytes);
      
      await Share.shareXFiles([XFile(file.path)], text: 'My ${AppConstants.reviewYear} Progress! 💪');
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
          const Text('Loading photos...', style: TextStyle(color: Colors.white, fontSize: 18)),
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
        _buildStyleSelector(),
        Expanded(child: _buildComparisonView()),
        _buildPhotoSelectors(),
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
                  'Before & After',
                  style: TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold),
                ),
                Text(
                  'Compare your progress photos',
                  style: TextStyle(color: Colors.white60, fontSize: 13),
                ),
              ],
            ),
          ),
          if (_beforePhoto != null && _afterPhoto != null)
            IconButton(
              onPressed: _swapPhotos,
              icon: const Icon(Icons.swap_horiz, color: Colors.white),
              tooltip: 'Swap photos',
            ),
        ],
      ),
    );
  }

  Widget _buildStyleSelector() {
    return SizedBox(
      height: 50,
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _styles.length,
        itemBuilder: (context, index) {
          final style = _styles[index];
          final isSelected = _selectedStyle == index;
          
          return GestureDetector(
            onTap: () {
              setState(() => _selectedStyle = index);
              HapticFeedback.selectionClick();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF667eea) : Colors.white.withOpacity( 0.1),
                borderRadius: BorderRadius.circular(25),
                border: isSelected ? Border.all(color: Colors.white, width: 2) : null,
              ),
              child: Row(
                children: [
                  Icon(style['icon'] as IconData, color: Colors.white, size: 18),
                  const SizedBox(width: 8),
                  Text(
                    style['name'] as String,
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildComparisonView() {
    if (_beforePhoto == null || _afterPhoto == null) {
      return _buildPlaceholder();
    }

    return Container(
      margin: const EdgeInsets.all(16),
      child: RepaintBoundary(
        key: _comparisonKey,
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: _buildComparisonByStyle(),
        ),
      ),
    );
  }

  Widget _buildComparisonByStyle() {
    switch (_selectedStyle) {
      case 0:
        return _buildSliderComparison();
      case 1:
        return _buildSideBySide();
      case 2:
        return _buildStacked();
      case 3:
        return _buildFadeComparison();
      default:
        return _buildSliderComparison();
    }
  }

  Widget _buildSliderComparison() {
    return LayoutBuilder(
      builder: (context, constraints) {
        return GestureDetector(
          onHorizontalDragUpdate: (details) {
            setState(() {
              _sliderPosition = (details.localPosition.dx / constraints.maxWidth).clamp(0.0, 1.0);
            });
          },
          child: Stack(
            children: [
              // After (background)
              Positioned.fill(
                child: Image.memory(_afterData!, fit: BoxFit.cover),
              ),
              // Before (clipped)
              Positioned.fill(
                child: ClipRect(
                  clipper: _SliderClipper(_sliderPosition),
                  child: Image.memory(_beforeData!, fit: BoxFit.cover),
                ),
              ),
              // Slider line
              Positioned(
                left: constraints.maxWidth * _sliderPosition - 2,
                top: 0,
                bottom: 0,
                child: Container(
                  width: 4,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    boxShadow: [
                      BoxShadow(color: Colors.black.withOpacity( 0.5), blurRadius: 8),
                    ],
                  ),
                ),
              ),
              // Slider handle
              Positioned(
                left: constraints.maxWidth * _sliderPosition - 20,
                top: constraints.maxHeight / 2 - 20,
                child: ScaleTransition(
                  scale: _pulseAnimation,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(color: Colors.black.withOpacity( 0.3), blurRadius: 8),
                      ],
                    ),
                    child: const Icon(Icons.compare_arrows, color: Color(0xFF667eea)),
                  ),
                ),
              ),
              // Labels
              Positioned(
                left: 12,
                top: 12,
                child: _buildLabel('BEFORE', const Color(0xFFf093fb)),
              ),
              Positioned(
                right: 12,
                top: 12,
                child: _buildLabel('AFTER', const Color(0xFF4CD964)),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildSideBySide() {
    return Row(
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.memory(_beforeData!, fit: BoxFit.cover),
              Positioned(
                left: 8,
                top: 8,
                child: _buildLabel('BEFORE', const Color(0xFFf093fb)),
              ),
            ],
          ),
        ),
        Container(width: 2, color: Colors.white),
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.memory(_afterData!, fit: BoxFit.cover),
              Positioned(
                left: 8,
                top: 8,
                child: _buildLabel('AFTER', const Color(0xFF4CD964)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildStacked() {
    return Column(
      children: [
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.memory(_beforeData!, fit: BoxFit.cover),
              Positioned(
                left: 8,
                top: 8,
                child: _buildLabel('BEFORE', const Color(0xFFf093fb)),
              ),
            ],
          ),
        ),
        Container(height: 2, color: Colors.white),
        Expanded(
          child: Stack(
            fit: StackFit.expand,
            children: [
              Image.memory(_afterData!, fit: BoxFit.cover),
              Positioned(
                left: 8,
                top: 8,
                child: _buildLabel('AFTER', const Color(0xFF4CD964)),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFadeComparison() {
    return GestureDetector(
      onHorizontalDragUpdate: (details) {
        setState(() {
          _sliderPosition = (_sliderPosition + details.delta.dx / 200).clamp(0.0, 1.0);
        });
      },
      child: Stack(
        fit: StackFit.expand,
        children: [
          Image.memory(_beforeData!, fit: BoxFit.cover),
          Opacity(
            opacity: _sliderPosition,
            child: Image.memory(_afterData!, fit: BoxFit.cover),
          ),
          // Progress indicator
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: Column(
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    _buildLabel('BEFORE', const Color(0xFFf093fb)),
                    _buildLabel('AFTER', const Color(0xFF4CD964)),
                  ],
                ),
                const SizedBox(height: 8),
                Container(
                  height: 6,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity( 0.3),
                    borderRadius: BorderRadius.circular(3),
                  ),
                  child: FractionallySizedBox(
                    alignment: Alignment.centerLeft,
                    widthFactor: _sliderPosition,
                    child: Container(
                      decoration: BoxDecoration(
                        gradient: const LinearGradient(
                          colors: [Color(0xFFf093fb), Color(0xFF4CD964)],
                        ),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: color.withOpacity( 0.9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: Colors.white,
          fontSize: 11,
          fontWeight: FontWeight.bold,
          letterSpacing: 1,
        ),
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity( 0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withOpacity( 0.2)),
      ),
      child: const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.compare, color: Colors.white38, size: 64),
            SizedBox(height: 16),
            Text(
              'Select Before & After photos',
              style: TextStyle(color: Colors.white54, fontSize: 16),
            ),
            SizedBox(height: 8),
            Text(
              'Choose photos from below',
              style: TextStyle(color: Colors.white38, fontSize: 13),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoSelectors() {
    return Column(
      children: [
        // Before photo selector
        _buildPhotoRow('BEFORE', _beforePhoto, _selectBeforePhoto, const Color(0xFFf093fb)),
        const SizedBox(height: 8),
        // After photo selector
        _buildPhotoRow('AFTER', _afterPhoto, _selectAfterPhoto, const Color(0xFF4CD964)),
      ],
    );
  }

  Widget _buildPhotoRow(String label, AssetEntity? selected, Function(AssetEntity) onSelect, Color color) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  label,
                  style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(width: 8),
              if (selected != null)
                Text(
                  _formatDate(selected.createDateTime),
                  style: const TextStyle(color: Colors.white54, fontSize: 12),
                ),
            ],
          ),
        ),
        SizedBox(
          height: 70,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            itemCount: _photos.length,
            itemBuilder: (context, index) {
              final photo = _photos[index];
              final isSelected = selected?.id == photo.id;
              
              return GestureDetector(
                onTap: () => onSelect(photo),
                child: FutureBuilder<Uint8List?>(
                  future: photo.thumbnailDataWithSize(const ThumbnailSize.square(150)),
                  builder: (context, snapshot) {
                    return Container(
                      width: 60,
                      margin: const EdgeInsets.only(right: 8),
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(10),
                        border: isSelected ? Border.all(color: color, width: 3) : null,
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(isSelected ? 7 : 10),
                        child: snapshot.hasData && snapshot.data != null
                            ? Image.memory(snapshot.data!, fit: BoxFit.cover)
                            : Container(
                                color: Colors.white.withOpacity( 0.1),
                                child: const Center(child: CircularProgressIndicator(strokeWidth: 2)),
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

  String _formatDate(DateTime date) {
    final months = ['Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun', 'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec'];
    return '${date.day} ${months[date.month - 1]}';
  }

  Widget _buildBottomBar() {
    final canSave = _beforePhoto != null && _afterPhoto != null;
    
    return Container(
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Expanded(
            child: ElevatedButton.icon(
              onPressed: canSave && !_isSaving ? _saveComparison : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF4CD964),
                disabledBackgroundColor: Colors.white.withOpacity( 0.1),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: _isSaving
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.save_alt, color: Colors.white),
              label: Text(_isSaving ? 'Saving...' : 'Save', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: ElevatedButton.icon(
              onPressed: canSave && !_isSaving ? _shareComparison : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF667eea),
                disabledBackgroundColor: Colors.white.withOpacity( 0.1),
                padding: const EdgeInsets.symmetric(vertical: 14),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
              icon: const Icon(Icons.share, color: Colors.white),
              label: const Text('Share', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ),
        ],
      ),
    );
  }
}

/// Custom clipper for the slider effect
class _SliderClipper extends CustomClipper<Rect> {
  final double position;
  
  _SliderClipper(this.position);
  
  @override
  Rect getClip(Size size) {
    return Rect.fromLTWH(0, 0, size.width * position, size.height);
  }
  
  @override
  bool shouldReclip(_SliderClipper oldClipper) => position != oldClipper.position;
}
