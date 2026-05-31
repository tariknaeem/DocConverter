import 'dart:io';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:image/image.dart' as img;
import 'package:path/path.dart' as p;
import '../widgets/glass_card.dart';
import '../widgets/section_header.dart';
import '../widgets/success_card.dart';

enum ResizeMode { dimensions, percentage, fileSize }
enum OutputFormat { png, jpg, webp }

extension OutputFormatExt on OutputFormat {
  String get extension => switch (this) { OutputFormat.png => '.png', OutputFormat.jpg => '.jpg', OutputFormat.webp => '.webp' };
  String get label => switch (this) { OutputFormat.png => 'PNG', OutputFormat.jpg => 'JPG', OutputFormat.webp => 'WebP' };
}

class ImageResizerScreen extends StatefulWidget {
  const ImageResizerScreen({super.key});

  @override
  State<ImageResizerScreen> createState() => _ImageResizerScreenState();
}

class _ImageResizerScreenState extends State<ImageResizerScreen> {
  File? _selectedImage;
  int? _originalWidth;
  int? _originalHeight;
  int? _originalFileSize;

  ResizeMode _resizeMode = ResizeMode.dimensions;
  bool _maintainAspectRatio = true;
  OutputFormat _outputFormat = OutputFormat.jpg;
  int _jpgQuality = 85;

  final _widthController = TextEditingController();
  final _heightController = TextEditingController();
  final _percentController = TextEditingController(text: '50');
  final _targetSizeController = TextEditingController(text: '500');

  bool _isProcessing = false;
  String? _resultPath;
  int? _resultFileSize;
  int? _resultWidth;
  int? _resultHeight;
  String? _errorMessage;
  bool _updatingFromAspectRatio = false;

  @override
  void dispose() {
    _widthController.dispose();
    _heightController.dispose();
    _percentController.dispose();
    _targetSizeController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picked = await ImagePicker().pickImage(source: source);
    if (picked == null) return;
    final file = File(picked.path);
    final bytes = await file.readAsBytes();
    final decoded = img.decodeImage(bytes);
    if (decoded == null) { setState(() => _errorMessage = 'Could not decode image'); return; }
    final fileSize = await file.length();
    setState(() {
      _selectedImage = file; _originalWidth = decoded.width; _originalHeight = decoded.height;
      _originalFileSize = fileSize; _widthController.text = decoded.width.toString();
      _heightController.text = decoded.height.toString(); _resultPath = null; _resultFileSize = null; _errorMessage = null;
    });
  }

  void _onWidthChanged(String value) {
    if (_updatingFromAspectRatio || !_maintainAspectRatio || _originalWidth == null) return;
    final w = int.tryParse(value);
    if (w == null || w <= 0) return;
    _updatingFromAspectRatio = true;
    _heightController.text = (w * _originalHeight! / _originalWidth!).round().toString();
    _updatingFromAspectRatio = false;
  }

  void _onHeightChanged(String value) {
    if (_updatingFromAspectRatio || !_maintainAspectRatio || _originalWidth == null) return;
    final h = int.tryParse(value);
    if (h == null || h <= 0) return;
    _updatingFromAspectRatio = true;
    _widthController.text = (h * _originalWidth! / _originalHeight!).round().toString();
    _updatingFromAspectRatio = false;
  }

  void _applyPreset(int w, int h) {
    _widthController.text = w.toString();
    _heightController.text = h.toString();
  }

  Future<void> _resize() async {
    if (_selectedImage == null) return;
    setState(() { _isProcessing = true; _errorMessage = null; _resultPath = null; });
    try {
      final bytes = await _selectedImage!.readAsBytes();
      var image = img.decodeImage(bytes);
      if (image == null) throw Exception('Could not decode image');
      int targetWidth, targetHeight;
      switch (_resizeMode) {
        case ResizeMode.dimensions:
          targetWidth = int.tryParse(_widthController.text) ?? image.width;
          targetHeight = int.tryParse(_heightController.text) ?? image.height;
        case ResizeMode.percentage:
          final pct = (double.tryParse(_percentController.text) ?? 100) / 100;
          targetWidth = (image.width * pct).round(); targetHeight = (image.height * pct).round();
        case ResizeMode.fileSize:
          targetWidth = image.width; targetHeight = image.height;
      }
      targetWidth = targetWidth.clamp(1, 10000); targetHeight = targetHeight.clamp(1, 10000);
      if (_resizeMode == ResizeMode.fileSize) {
        final targetBytes = (double.tryParse(_targetSizeController.text) ?? 500) * 1024;
        final result = await _resizeToTargetSize(image, targetBytes.toInt());
        image = result.$1;
      } else {
        image = img.copyResize(image, width: targetWidth, height: targetHeight, interpolation: img.Interpolation.linear);
      }
      final dir = await getApplicationDocumentsDirectory();
      final outputDir = '${dir.path}/resized';
      await Directory(outputDir).create(recursive: true);
      final baseName = p.basenameWithoutExtension(_selectedImage!.path);
      final outputPath = p.join(outputDir, '${baseName}_resized${_outputFormat.extension}');
      List<int> outputBytes;
      switch (_outputFormat) {
        case OutputFormat.png: outputBytes = img.encodePng(image);
        case OutputFormat.jpg: outputBytes = img.encodeJpg(image, quality: _jpgQuality);
        case OutputFormat.webp: outputBytes = img.encodePng(image);
      }
      await File(outputPath).writeAsBytes(outputBytes);
      setState(() { _resultPath = outputPath; _resultFileSize = outputBytes.length; _resultWidth = image!.width; _resultHeight = image.height; _isProcessing = false; });
    } catch (e) {
      setState(() { _errorMessage = e.toString(); _isProcessing = false; });
    }
  }

  Future<(img.Image, int)> _resizeToTargetSize(img.Image image, int targetBytes) async {
    var low = 0.05, high = 1.0;
    var current = image;
    var encoded = img.encodeJpg(current, quality: _jpgQuality);
    for (var i = 0; i < 10; i++) {
      final scale = (low + high) / 2;
      final w = (image.width * scale).round().clamp(1, image.width);
      final h = (image.height * scale).round().clamp(1, image.height);
      current = img.copyResize(image, width: w, height: h, interpolation: img.Interpolation.linear);
      encoded = _outputFormat == OutputFormat.jpg ? img.encodeJpg(current, quality: _jpgQuality) : img.encodePng(current);
      if (encoded.length > targetBytes) { high = scale; } else { low = scale; }
      if ((encoded.length - targetBytes).abs() < targetBytes * 0.05) break;
    }
    return (current, encoded.length);
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Image Resizer')),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: _SourceTile(icon: Icons.photo_library_rounded, label: 'Gallery',
                  gradient: const LinearGradient(colors: [Color(0xFFFF2D55), Color(0xFFFF6482)]),
                  onTap: () => _pickImage(ImageSource.gallery))),
                const SizedBox(width: 12),
                Expanded(child: _SourceTile(icon: Icons.camera_alt_rounded, label: 'Camera',
                  gradient: const LinearGradient(colors: [Color(0xFFFF9500), Color(0xFFFFCC00)]),
                  onTap: () => _pickImage(ImageSource.camera))),
              ],
            ),

            if (_selectedImage != null) ...[
              const SizedBox(height: 20),
              GlassCard(
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                      child: Image.file(_selectedImage!, height: 180, width: double.infinity, fit: BoxFit.cover),
                    ),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _InfoPill(icon: Icons.photo_size_select_large, label: '$_originalWidth × $_originalHeight'),
                          _InfoPill(icon: Icons.storage_rounded, label: _formatBytes(_originalFileSize ?? 0)),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),
              const SectionHeader(title: 'Resize Mode'),
              GlassCard(
                child: Column(
                  children: ResizeMode.values.asMap().entries.map((entry) {
                    final mode = entry.value;
                    final isLast = entry.key == ResizeMode.values.length - 1;
                    final selected = _resizeMode == mode;
                    final (icon, label) = switch (mode) {
                      ResizeMode.dimensions => (Icons.crop_rounded, 'By Dimensions'),
                      ResizeMode.percentage => (Icons.percent_rounded, 'By Percentage'),
                      ResizeMode.fileSize => (Icons.storage_rounded, 'By File Size'),
                    };
                    return Column(
                      children: [
                        InkWell(
                          onTap: () => setState(() => _resizeMode = mode),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                            child: Row(
                              children: [
                                AnimatedContainer(
                                  duration: const Duration(milliseconds: 200),
                                  width: 22, height: 22,
                                  decoration: BoxDecoration(shape: BoxShape.circle,
                                    border: Border.all(color: selected ? theme.colorScheme.primary : theme.colorScheme.outline, width: selected ? 6 : 1.5)),
                                ),
                                const SizedBox(width: 14),
                                Icon(icon, size: 20, color: theme.colorScheme.onSurface.withValues(alpha: 0.5)),
                                const SizedBox(width: 10),
                                Text(label, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w400, color: theme.colorScheme.onSurface)),
                              ],
                            ),
                          ),
                        ),
                        if (!isLast) Divider(height: 0.5, indent: 52, color: theme.dividerTheme.color),
                      ],
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 20),
              if (_resizeMode == ResizeMode.dimensions) _buildDimensionsCard(theme),
              if (_resizeMode == ResizeMode.percentage) _buildPercentageCard(theme),
              if (_resizeMode == ResizeMode.fileSize) _buildFileSizeCard(theme),

              const SizedBox(height: 24),
              const SectionHeader(title: 'Output Format'),
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Column(
                  children: [
                    Wrap(
                      spacing: 8,
                      children: OutputFormat.values.map((fmt) {
                        final selected = _outputFormat == fmt;
                        return GestureDetector(
                          onTap: () => setState(() => _outputFormat = fmt),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 200),
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                            decoration: BoxDecoration(
                              color: selected ? theme.colorScheme.primary : theme.colorScheme.primary.withValues(alpha: 0.06),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            child: Text(fmt.label, style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600,
                              color: selected ? Colors.white : theme.colorScheme.primary)),
                          ),
                        );
                      }).toList(),
                    ),
                    if (_outputFormat == OutputFormat.jpg) ...[
                      const SizedBox(height: 16),
                      Row(
                        children: [
                          Text('Quality', style: TextStyle(fontSize: 14, color: theme.colorScheme.onSurface.withValues(alpha: 0.6))),
                          Expanded(
                            child: Slider(
                              value: _jpgQuality.toDouble(), min: 10, max: 100, divisions: 18,
                              label: '$_jpgQuality%',
                              onChanged: (v) => setState(() => _jpgQuality = v.round()),
                            ),
                          ),
                          Text('$_jpgQuality%', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: theme.colorScheme.primary)),
                        ],
                      ),
                    ],
                  ],
                ),
              ),

              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _isProcessing ? null : _resize,
                icon: _isProcessing
                    ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: theme.colorScheme.onPrimary))
                    : const Icon(Icons.photo_size_select_large_rounded, size: 18),
                label: Text(_isProcessing ? 'Resizing...' : 'Resize Image'),
              ),
            ],

            if (_errorMessage != null) ...[
              const SizedBox(height: 20),
              GlassCard(
                color: const Color(0xFFFF3B30).withValues(alpha: 0.08),
                padding: const EdgeInsets.all(16),
                child: Row(children: [
                  const Icon(Icons.error_outline_rounded, color: Color(0xFFFF3B30), size: 22),
                  const SizedBox(width: 12),
                  Expanded(child: Text(_errorMessage!, style: const TextStyle(fontSize: 14, color: Color(0xFFFF3B30)))),
                ]),
              ),
            ],

            if (_resultPath != null) ...[
              const SizedBox(height: 20),
              SuccessCard(
                title: 'Image Resized',
                subtitle: _resultPath!.split('/').last,
                extra: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _StatColumn(label: 'Before', value: '$_originalWidth×$_originalHeight', sub: _formatBytes(_originalFileSize ?? 0)),
                    Icon(Icons.arrow_forward_rounded, color: theme.colorScheme.primary, size: 20),
                    _StatColumn(label: 'After', value: '$_resultWidth×$_resultHeight', sub: _formatBytes(_resultFileSize ?? 0)),
                  ],
                ),
                actions: [
                  FilledButton.icon(
                    onPressed: () => SharePlus.instance.share(ShareParams(files: [XFile(_resultPath!)])),
                    icon: const Icon(Icons.ios_share_rounded, size: 18),
                    label: const Text('Share'),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildDimensionsCard(ThemeData theme) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Dimensions', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface)),
              const Spacer(),
              GestureDetector(
                onTap: () => setState(() => _maintainAspectRatio = !_maintainAspectRatio),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 200),
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: _maintainAspectRatio ? theme.colorScheme.primary.withValues(alpha: 0.1) : theme.colorScheme.onSurface.withValues(alpha: 0.05),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(_maintainAspectRatio ? Icons.lock_rounded : Icons.lock_open_rounded, size: 14,
                        color: _maintainAspectRatio ? theme.colorScheme.primary : theme.colorScheme.onSurface.withValues(alpha: 0.4)),
                      const SizedBox(width: 4),
                      Text('Ratio', style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600,
                        color: _maintainAspectRatio ? theme.colorScheme.primary : theme.colorScheme.onSurface.withValues(alpha: 0.4))),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(child: TextField(controller: _widthController, keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'Width', suffixText: 'px'), onChanged: _onWidthChanged)),
              Padding(padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Icon(Icons.close_rounded, size: 14, color: theme.colorScheme.outline)),
              Expanded(child: TextField(controller: _heightController, keyboardType: TextInputType.number,
                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                decoration: const InputDecoration(labelText: 'Height', suffixText: 'px'), onChanged: _onHeightChanged)),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8, runSpacing: 8,
            children: [
              _PresetPill('HD', () => _applyPreset(1280, 720)),
              _PresetPill('FHD', () => _applyPreset(1920, 1080)),
              _PresetPill('4K', () => _applyPreset(3840, 2160)),
              _PresetPill('1080²', () => _applyPreset(1080, 1080)),
              _PresetPill('256²', () => _applyPreset(256, 256)),
              _PresetPill('A4', () => _applyPreset(2480, 3508)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPercentageCard(ThemeData theme) {
    final pct = double.tryParse(_percentController.text) ?? 50;
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text('Scale', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface)),
              const Spacer(),
              Text('${pct.toStringAsFixed(0)}%', style: TextStyle(fontSize: 28, fontWeight: FontWeight.w700, color: theme.colorScheme.primary, letterSpacing: -1)),
            ],
          ),
          const SizedBox(height: 8),
          SliderTheme(
            data: SliderThemeData(
              trackHeight: 4,
              thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 12),
              overlayShape: const RoundSliderOverlayShape(overlayRadius: 20),
              activeTrackColor: theme.colorScheme.primary,
              inactiveTrackColor: theme.colorScheme.primary.withValues(alpha: 0.1),
            ),
            child: Slider(
              value: pct.clamp(5, 200), min: 5, max: 200, divisions: 39,
              onChanged: (v) => setState(() => _percentController.text = v.round().toString()),
            ),
          ),
          if (_originalWidth != null)
            Text('Result: ${(_originalWidth! * pct / 100).round()} × ${(_originalHeight! * pct / 100).round()} px',
              style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface.withValues(alpha: 0.4))),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [25, 50, 75, 100, 150].map((p) => _PresetPill('$p%', () => setState(() => _percentController.text = p.toString()))).toList()),
        ],
      ),
    );
  }

  Widget _buildFileSizeCard(ThemeData theme) {
    return GlassCard(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Target Size', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface)),
          const SizedBox(height: 4),
          Text('Image will be scaled to fit target', style: TextStyle(fontSize: 13, color: theme.colorScheme.onSurface.withValues(alpha: 0.4))),
          const SizedBox(height: 12),
          TextField(controller: _targetSizeController, keyboardType: TextInputType.number,
            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
            decoration: const InputDecoration(labelText: 'Target size', suffixText: 'KB')),
          const SizedBox(height: 12),
          Wrap(spacing: 8, children: [100, 250, 500, 1024, 2048].map((kb) =>
            _PresetPill(kb >= 1024 ? '${kb ~/ 1024} MB' : '$kb KB', () => setState(() => _targetSizeController.text = kb.toString()))
          ).toList()),
        ],
      ),
    );
  }
}

class _SourceTile extends StatelessWidget {
  final IconData icon;
  final String label;
  final Gradient gradient;
  final VoidCallback onTap;
  const _SourceTile({required this.icon, required this.label, required this.gradient, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.symmetric(vertical: 28),
      child: Column(
        children: [
          Container(padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(gradient: gradient, borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: (gradient as LinearGradient).colors.first.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4))]),
            child: Icon(icon, color: Colors.white, size: 24)),
          const SizedBox(height: 10),
          Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: -0.3)),
        ],
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String label;
  const _InfoPill({required this.icon, required this.label});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(color: theme.colorScheme.onSurface.withValues(alpha: 0.05), borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 14, color: theme.colorScheme.onSurface.withValues(alpha: 0.4)),
        const SizedBox(width: 6),
        Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: theme.colorScheme.onSurface.withValues(alpha: 0.6))),
      ]),
    );
  }
}

class _PresetPill extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _PresetPill(this.label, this.onTap);
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
        decoration: BoxDecoration(color: theme.colorScheme.primary.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(16)),
        child: Text(label, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: theme.colorScheme.primary)),
      ),
    );
  }
}

class _StatColumn extends StatelessWidget {
  final String label, value, sub;
  const _StatColumn({required this.label, required this.value, required this.sub});
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(children: [
      Text(label, style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface.withValues(alpha: 0.4), letterSpacing: 0.5)),
      const SizedBox(height: 4),
      Text(value, style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: theme.colorScheme.onSurface)),
      Text(sub, style: TextStyle(fontSize: 12, color: theme.colorScheme.onSurface.withValues(alpha: 0.4))),
    ]);
  }
}
