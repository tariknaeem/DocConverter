import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import '../services/ocr_service.dart';
import '../services/converter_service.dart';
import '../widgets/glass_card.dart';
import '../widgets/section_header.dart';
import '../widgets/success_card.dart';

class PhotoToDocumentScreen extends StatefulWidget {
  const PhotoToDocumentScreen({super.key});

  @override
  State<PhotoToDocumentScreen> createState() => _PhotoToDocumentScreenState();
}

class _PhotoToDocumentScreenState extends State<PhotoToDocumentScreen> {
  File? _selectedImage;
  String? _extractedText;
  bool _isProcessing = false;
  bool _isSaving = false;
  String? _resultPath;
  String? _errorMessage;
  DocFormat _outputFormat = DocFormat.pdf;
  final _textController = TextEditingController();

  @override
  void dispose() {
    _textController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(source: source, imageQuality: 90);
    if (picked != null) {
      setState(() {
        _selectedImage = File(picked.path);
        _extractedText = null;
        _resultPath = null;
        _errorMessage = null;
      });
      await _extractText();
    }
  }

  Future<void> _extractText() async {
    if (_selectedImage == null) return;
    setState(() { _isProcessing = true; _errorMessage = null; });
    try {
      final text = await OcrService.extractText(_selectedImage!);
      setState(() { _extractedText = text; _textController.text = text; _isProcessing = false; });
    } catch (e) {
      setState(() { _errorMessage = 'OCR failed: $e'; _isProcessing = false; });
    }
  }

  Future<void> _saveDocument() async {
    final text = _textController.text.trim();
    if (text.isEmpty) return;
    setState(() { _isSaving = true; _errorMessage = null; });
    try {
      final dir = await getApplicationDocumentsDirectory();
      final outputDir = '${dir.path}/ocr_output';
      await Directory(outputDir).create(recursive: true);
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final tempFile = File('$outputDir/ocr_temp_$timestamp.txt');
      await tempFile.writeAsString(text);
      final outputPath = await ConverterService.convert(
        inputFile: tempFile, fromFormat: DocFormat.txt,
        toFormat: _outputFormat, outputDir: outputDir,
      );
      await tempFile.delete();
      setState(() { _resultPath = outputPath; _isSaving = false; });
    } catch (e) {
      setState(() { _errorMessage = 'Save failed: $e'; _isSaving = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Photo to Document')),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(child: _SourceTile(
                  icon: Icons.camera_alt_rounded,
                  label: 'Camera',
                  gradient: const LinearGradient(colors: [Color(0xFFFF9500), Color(0xFFFFCC00)]),
                  onTap: () => _pickImage(ImageSource.camera),
                )),
                const SizedBox(width: 12),
                Expanded(child: _SourceTile(
                  icon: Icons.photo_library_rounded,
                  label: 'Gallery',
                  gradient: const LinearGradient(colors: [Color(0xFF5856D6), Color(0xFFAF52DE)]),
                  onTap: () => _pickImage(ImageSource.gallery),
                )),
              ],
            ),

            if (_selectedImage != null) ...[
              const SizedBox(height: 20),
              GlassCard(
                child: Column(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
                      child: Image.file(_selectedImage!, height: 200, width: double.infinity, fit: BoxFit.cover),
                    ),
                    if (_isProcessing)
                      Padding(
                        padding: const EdgeInsets.all(24),
                        child: Column(
                          children: [
                            SizedBox(
                              width: 28, height: 28,
                              child: CircularProgressIndicator(strokeWidth: 2.5, color: theme.colorScheme.primary),
                            ),
                            const SizedBox(height: 12),
                            Text('Extracting text...', style: TextStyle(
                              fontSize: 14, color: theme.colorScheme.onSurface.withValues(alpha: 0.5),
                            )),
                          ],
                        ),
                      ),
                  ],
                ),
              ),
            ],

            if (_extractedText != null) ...[
              const SizedBox(height: 24),
              const SectionHeader(title: 'Extracted Text', subtitle: 'You can edit before saving'),
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: TextField(
                  controller: _textController,
                  maxLines: 10,
                  style: TextStyle(fontSize: 15, height: 1.5, color: theme.colorScheme.onSurface),
                  decoration: InputDecoration(
                    hintText: 'Extracted text appears here...',
                    hintStyle: TextStyle(color: theme.colorScheme.onSurface.withValues(alpha: 0.3)),
                    border: InputBorder.none,
                    filled: false,
                    contentPadding: EdgeInsets.zero,
                  ),
                ),
              ),

              const SizedBox(height: 24),
              const SectionHeader(title: 'Save as'),
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: DocFormat.values.map((format) {
                    final selected = _outputFormat == format;
                    return GestureDetector(
                      onTap: () => setState(() => _outputFormat = format),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        decoration: BoxDecoration(
                          color: selected ? theme.colorScheme.primary : theme.colorScheme.primary.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Text(format.label, style: TextStyle(
                          fontSize: 15, fontWeight: FontWeight.w600,
                          color: selected ? Colors.white : theme.colorScheme.primary,
                        )),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 24),
              FilledButton.icon(
                onPressed: _isSaving ? null : _saveDocument,
                icon: _isSaving
                    ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: theme.colorScheme.onPrimary))
                    : const Icon(Icons.save_rounded, size: 18),
                label: Text(_isSaving ? 'Saving...' : 'Save Document'),
              ),
            ],

            if (_errorMessage != null) ...[
              const SizedBox(height: 20),
              GlassCard(
                color: const Color(0xFFFF3B30).withValues(alpha: 0.08),
                padding: const EdgeInsets.all(16),
                child: Row(
                  children: [
                    const Icon(Icons.error_outline_rounded, color: Color(0xFFFF3B30), size: 22),
                    const SizedBox(width: 12),
                    Expanded(child: Text(_errorMessage!, style: const TextStyle(fontSize: 14, color: Color(0xFFFF3B30)))),
                  ],
                ),
              ),
            ],

            if (_resultPath != null) ...[
              const SizedBox(height: 20),
              SuccessCard(
                title: 'Document Saved',
                subtitle: _resultPath!.split('/').last,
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
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(gradient: gradient, borderRadius: BorderRadius.circular(14),
              boxShadow: [BoxShadow(color: (gradient as LinearGradient).colors.first.withValues(alpha: 0.3), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(height: 10),
          Text(label, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600, letterSpacing: -0.3)),
        ],
      ),
    );
  }
}
