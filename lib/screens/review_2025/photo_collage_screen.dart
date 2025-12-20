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

/// Photo Collage Generator Screen
/// Create beautiful photo collages from your yearly memories
class PhotoCollageScreen extends StatefulWidget {
  const PhotoCollageScreen({super.key});

  @override
  State<PhotoCollageScreen> createState() => _PhotoCollageScreenState();
}

class _PhotoCollageScreenState extends State<PhotoCollageScreen>
    with TickerProviderStateMixin {
  // State
  bool _isLoading = true;
  bool _isSaving = false;
  List<AssetEntity> _allPhotos = [];
  List<AssetEntity> _selectedPhotos = [];
  Map<int, Uint8List?> _thumbnails = {};
  int _selectedLayoutIndex = 0;
  int _selectedFrameIndex = 0;
  double _spacing = 4.0;
  
  // For saving collage
  final GlobalKey _collageKey = GlobalKey();
  
  // Animation
  late AnimationController _animController;

  // Collage Layouts
  final List<Map<String, dynamic>> _layouts = [
    {'name': 'Grid 2x2', 'icon': '⊞', 'count': 4, 'type': 'grid', 'cols': 2},
    {'name': 'Grid 3x3', 'icon': '▦', 'count': 9, 'type': 'grid', 'cols': 3},
    {'name': 'Grid 2x3', 'icon': '▤', 'count': 6, 'type': 'grid', 'cols': 2},
    {'name': 'Vertical 3', 'icon': '☰', 'count': 3, 'type': 'vertical'},
    {'name': 'Horizontal 3', 'icon': '≡', 'count': 3, 'type': 'horizontal'},
    {'name': 'Big + 3', 'icon': '◫', 'count': 4, 'type': 'featured'},
    {'name': 'Center Focus', 'icon': '◉', 'count': 5, 'type': 'center'},
    {'name': 'Diagonal', 'icon': '◇', 'count': 4, 'type': 'diagonal'},
  ];

  // Frame Styles
  final List<Map<String, dynamic>> _frames = [
    {'name': 'None', 'color': Colors.transparent, 'radius': 0.0},
    {'name': 'White', 'color': Colors.white, 'radius': 0.0},
    {'name': 'Black', 'color': Colors.black, 'radius': 0.0},
    {'name': 'Rounded', 'color': Colors.white, 'radius': 16.0},
    {'name': 'Gold', 'color': Color(0xFFFFD700), 'radius': 8.0},
    {'name': 'Gradient', 'color': null, 'radius': 12.0, 'gradient': true},
  ];

  @override
  void initState() {
    super.initState();
    _animController = AnimationController(
      duration: const Duration(milliseconds: 300),
      vsync: this,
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

      // Filter to only this year and remove duplicates
      final Set<String> seenIds = {};
      final List<AssetEntity> uniquePhotos = [];
      
      for (final asset in assets) {
        if (!seenIds.contains(asset.id) && 
            asset.createDateTime.year == AppConstants.reviewYear) {
          seenIds.add(asset.id);
          uniquePhotos.add(asset);
        }
      }

      // Sort by date
      uniquePhotos.sort((a, b) => b.createDateTime.compareTo(a.createDateTime));

      if (mounted) {
        setState(() {
          _allPhotos = uniquePhotos;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadThumbnail(int index, AssetEntity asset) async {
    if (_thumbnails.containsKey(index)) return;
    
    final data = await asset.thumbnailDataWithSize(
      const ThumbnailSize.square(300),
      quality: 85,
    );
    
    if (mounted) {
      setState(() => _thumbnails[index] = data);
    }
  }

  void _togglePhotoSelection(AssetEntity photo) {
    final layout = _layouts[_selectedLayoutIndex];
    final maxCount = layout['count'] as int;
    
    setState(() {
      if (_selectedPhotos.contains(photo)) {
        _selectedPhotos.remove(photo);
      } else if (_selectedPhotos.length < maxCount) {
        _selectedPhotos.add(photo);
      } else {
        // Replace the first one
        _selectedPhotos.removeAt(0);
        _selectedPhotos.add(photo);
      }
    });
    HapticFeedback.selectionClick();
  }

  void _selectRandomPhotos() {
    final layout = _layouts[_selectedLayoutIndex];
    final count = layout['count'] as int;
    
    if (_allPhotos.length < count) return;
    
    final shuffled = List<AssetEntity>.from(_allPhotos)..shuffle();
    setState(() {
      _selectedPhotos = shuffled.take(count).toList();
    });
    HapticFeedback.mediumImpact();
  }

  Future<void> _saveCollage() async {
    if (_selectedPhotos.isEmpty) return;
    
    setState(() => _isSaving = true);
    
    try {
      // Capture the collage widget
      final boundary = _collageKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw Exception('Could not capture collage');
      
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw Exception('Could not convert to bytes');
      
      final bytes = byteData.buffer.asUint8List();
      
      // Save to temp file
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final file = File('${tempDir.path}/collage_$timestamp.png');
      await file.writeAsBytes(bytes);
      
      // Save to gallery
      await Gal.putImage(file.path, album: '${AppConstants.reviewYear} Memories');
      
      // Clean up
      await file.delete();
      
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Row(
              children: [
                Icon(Icons.check_circle, color: Colors.white),
                SizedBox(width: 12),
                Text('Collage saved to gallery! 🎨'),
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

  Future<void> _shareCollage() async {
    if (_selectedPhotos.isEmpty) return;
    
    setState(() => _isSaving = true);
    
    try {
      final boundary = _collageKey.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) throw Exception('Could not capture collage');
      
      final image = await boundary.toImage(pixelRatio: 3.0);
      final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
      if (byteData == null) throw Exception('Could not convert to bytes');
      
      final bytes = byteData.buffer.asUint8List();
      
      final tempDir = await getTemporaryDirectory();
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final file = File('${tempDir.path}/collage_$timestamp.png');
      await file.writeAsBytes(bytes);
      
      await Share.shareXFiles(
        [XFile(file.path)],
        text: 'My ${AppConstants.reviewYear} Memories Collage ✨',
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
              : _allPhotos.isEmpty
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
            subtitle: 'No photos from ${AppConstants.reviewYear} found',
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
        _buildCollagePreview(),
        _buildLayoutSelector(),
        _buildFrameSelector(),
        Expanded(child: _buildPhotoGrid()),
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
                  'Photo Collage',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                Text(
                  'Create beautiful collages',
                  style: TextStyle(color: Colors.white60, fontSize: 13),
                ),
              ],
            ),
          ),
          // Random button
          GestureDetector(
            onTap: _selectRandomPhotos,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFFf093fb), Color(0xFFf5576c)],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Row(
                children: [
                  Icon(Icons.shuffle, color: Colors.white, size: 18),
                  SizedBox(width: 6),
                  Text('Random', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCollagePreview() {
    final layout = _layouts[_selectedLayoutIndex];
    final requiredCount = layout['count'] as int;
    
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16),
      height: 280,
      child: RepaintBoundary(
        key: _collageKey,
        child: Container(
          decoration: BoxDecoration(
            color: _getFrameColor(),
            borderRadius: BorderRadius.circular(_getFrameRadius()),
            gradient: _frames[_selectedFrameIndex]['gradient'] == true
                ? const LinearGradient(
                    colors: [Color(0xFF667eea), Color(0xFF764ba2)],
                  )
                : null,
          ),
          padding: EdgeInsets.all(_spacing),
          child: ClipRRect(
            borderRadius: BorderRadius.circular(_getFrameRadius() > 0 ? _getFrameRadius() - 4 : 0),
            child: _selectedPhotos.isEmpty
                ? _buildEmptyCollage(requiredCount)
                : _buildCollageLayout(),
          ),
        ),
      ),
    );
  }

  Color _getFrameColor() {
    final frame = _frames[_selectedFrameIndex];
    return frame['color'] ?? Colors.white;
  }

  double _getFrameRadius() {
    return _frames[_selectedFrameIndex]['radius'] as double;
  }

  Widget _buildEmptyCollage(int count) {
    return Container(
      color: Colors.black26,
      child: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.add_photo_alternate, color: Colors.white38, size: 48),
            const SizedBox(height: 12),
            Text(
              'Select $count photos',
              style: const TextStyle(color: Colors.white54, fontSize: 16),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCollageLayout() {
    final layout = _layouts[_selectedLayoutIndex];
    final type = layout['type'] as String;
    
    switch (type) {
      case 'grid':
        return _buildGridLayout(layout['cols'] as int);
      case 'vertical':
        return _buildVerticalLayout();
      case 'horizontal':
        return _buildHorizontalLayout();
      case 'featured':
        return _buildFeaturedLayout();
      case 'center':
        return _buildCenterLayout();
      case 'diagonal':
        return _buildDiagonalLayout();
      default:
        return _buildGridLayout(2);
    }
  }

  Widget _buildGridLayout(int cols) {
    return GridView.builder(
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: cols,
        crossAxisSpacing: _spacing,
        mainAxisSpacing: _spacing,
      ),
      itemCount: _selectedPhotos.length,
      itemBuilder: (context, index) => _buildCollageImage(index),
    );
  }

  Widget _buildVerticalLayout() {
    return Column(
      children: List.generate(
        _selectedPhotos.length,
        (index) => Expanded(
          child: Padding(
            padding: EdgeInsets.only(bottom: index < _selectedPhotos.length - 1 ? _spacing : 0),
            child: _buildCollageImage(index),
          ),
        ),
      ),
    );
  }

  Widget _buildHorizontalLayout() {
    return Row(
      children: List.generate(
        _selectedPhotos.length,
        (index) => Expanded(
          child: Padding(
            padding: EdgeInsets.only(right: index < _selectedPhotos.length - 1 ? _spacing : 0),
            child: _buildCollageImage(index),
          ),
        ),
      ),
    );
  }

  Widget _buildFeaturedLayout() {
    if (_selectedPhotos.length < 4) return _buildGridLayout(2);
    
    return Row(
      children: [
        Expanded(
          flex: 2,
          child: _buildCollageImage(0),
        ),
        SizedBox(width: _spacing),
        Expanded(
          child: Column(
            children: [
              Expanded(child: _buildCollageImage(1)),
              SizedBox(height: _spacing),
              Expanded(child: _buildCollageImage(2)),
              SizedBox(height: _spacing),
              Expanded(child: _buildCollageImage(3)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildCenterLayout() {
    if (_selectedPhotos.length < 5) return _buildGridLayout(2);
    
    return Column(
      children: [
        Expanded(
          child: Row(
            children: [
              Expanded(child: _buildCollageImage(0)),
              SizedBox(width: _spacing),
              Expanded(child: _buildCollageImage(1)),
            ],
          ),
        ),
        SizedBox(height: _spacing),
        Expanded(
          flex: 2,
          child: _buildCollageImage(2),
        ),
        SizedBox(height: _spacing),
        Expanded(
          child: Row(
            children: [
              Expanded(child: _buildCollageImage(3)),
              SizedBox(width: _spacing),
              Expanded(child: _buildCollageImage(4)),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildDiagonalLayout() {
    if (_selectedPhotos.length < 4) return _buildGridLayout(2);
    
    return Stack(
      children: [
        Positioned(
          left: 0,
          top: 0,
          width: 140,
          height: 140,
          child: _buildCollageImage(0),
        ),
        Positioned(
          right: 0,
          top: 30,
          width: 120,
          height: 120,
          child: _buildCollageImage(1),
        ),
        Positioned(
          left: 40,
          bottom: 30,
          width: 130,
          height: 130,
          child: _buildCollageImage(2),
        ),
        Positioned(
          right: 20,
          bottom: 0,
          width: 110,
          height: 110,
          child: _buildCollageImage(3),
        ),
      ],
    );
  }

  Widget _buildCollageImage(int index) {
    if (index >= _selectedPhotos.length) {
      return Container(color: Colors.black26);
    }
    
    final photo = _selectedPhotos[index];
    
    return FutureBuilder<Uint8List?>(
      future: photo.thumbnailDataWithSize(const ThumbnailSize.square(500)),
      builder: (context, snapshot) {
        if (snapshot.hasData && snapshot.data != null) {
          return Image.memory(
            snapshot.data!,
            fit: BoxFit.cover,
            width: double.infinity,
            height: double.infinity,
          );
        }
        return Container(
          color: Colors.black26,
          child: const Center(
            child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white54),
          ),
        );
      },
    );
  }

  Widget _buildLayoutSelector() {
    return Container(
      height: 80,
      margin: const EdgeInsets.only(top: 16),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _layouts.length,
        itemBuilder: (context, index) {
          final layout = _layouts[index];
          final isSelected = _selectedLayoutIndex == index;
          
          return GestureDetector(
            onTap: () {
              setState(() {
                _selectedLayoutIndex = index;
                // Clear selection if count changes
                final newCount = layout['count'] as int;
                if (_selectedPhotos.length > newCount) {
                  _selectedPhotos = _selectedPhotos.take(newCount).toList();
                }
              });
              HapticFeedback.selectionClick();
            },
            child: Container(
              width: 70,
              margin: const EdgeInsets.only(right: 10),
              decoration: BoxDecoration(
                color: isSelected ? const Color(0xFF667eea) : Colors.white.withOpacity( 0.1),
                borderRadius: BorderRadius.circular(12),
                border: isSelected ? Border.all(color: Colors.white, width: 2) : null,
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(layout['icon'] as String, style: const TextStyle(fontSize: 24)),
                  const SizedBox(height: 4),
                  Text(
                    layout['name'] as String,
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 10,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildFrameSelector() {
    return Container(
      height: 50,
      margin: const EdgeInsets.only(top: 12),
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: _frames.length,
        itemBuilder: (context, index) {
          final frame = _frames[index];
          final isSelected = _selectedFrameIndex == index;
          
          return GestureDetector(
            onTap: () {
              setState(() => _selectedFrameIndex = index);
              HapticFeedback.selectionClick();
            },
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              margin: const EdgeInsets.only(right: 8),
              decoration: BoxDecoration(
                color: isSelected ? Colors.white.withOpacity( 0.2) : Colors.white.withOpacity( 0.05),
                borderRadius: BorderRadius.circular(20),
                border: isSelected ? Border.all(color: const Color(0xFFFFD700)) : null,
              ),
              child: Center(
                child: Text(
                  frame['name'] as String,
                  style: TextStyle(
                    color: isSelected ? const Color(0xFFFFD700) : Colors.white70,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildPhotoGrid() {
    final layout = _layouts[_selectedLayoutIndex];
    final requiredCount = layout['count'] as int;
    
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
          child: Row(
            children: [
              Text(
                'Select Photos',
                style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _selectedPhotos.length == requiredCount
                      ? const Color(0xFF4CD964)
                      : Colors.white.withOpacity( 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_selectedPhotos.length}/$requiredCount',
                  style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
            ],
          ),
        ),
        Expanded(
          child: GridView.builder(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 4,
              crossAxisSpacing: 4,
              mainAxisSpacing: 4,
            ),
            itemCount: _allPhotos.length,
            itemBuilder: (context, index) {
              final photo = _allPhotos[index];
              final isSelected = _selectedPhotos.contains(photo);
              final selectionIndex = _selectedPhotos.indexOf(photo);
              
              // Load thumbnail
              _loadThumbnail(index, photo);
              
              return GestureDetector(
                onTap: () => _togglePhotoSelection(photo),
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: _thumbnails[index] != null
                          ? Image.memory(
                              _thumbnails[index]!,
                              fit: BoxFit.cover,
                            )
                          : Container(
                              color: Colors.white.withOpacity( 0.1),
                              child: const Center(
                                child: CircularProgressIndicator(strokeWidth: 2),
                              ),
                            ),
                    ),
                    if (isSelected)
                      Container(
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(8),
                          border: Border.all(color: const Color(0xFF667eea), width: 3),
                          color: const Color(0xFF667eea).withOpacity( 0.3),
                        ),
                      ),
                    if (isSelected)
                      Positioned(
                        top: 4,
                        right: 4,
                        child: Container(
                          width: 22,
                          height: 22,
                          decoration: const BoxDecoration(
                            color: Color(0xFF667eea),
                            shape: BoxShape.circle,
                          ),
                          child: Center(
                            child: Text(
                              '${selectionIndex + 1}',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  Widget _buildBottomBar() {
    final layout = _layouts[_selectedLayoutIndex];
    final requiredCount = layout['count'] as int;
    final isComplete = _selectedPhotos.length == requiredCount;
    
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
              onPressed: isComplete && !_isSaving ? _saveCollage : null,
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
              onPressed: isComplete && !_isSaving ? _shareCollage : null,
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
