import 'dart:io';
import 'package:flutter/material.dart';
import 'package:file_picker/file_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:open_file/open_file.dart';
import '../services/converter_service.dart';
import '../widgets/glass_card.dart';
import '../widgets/section_header.dart';
import '../widgets/success_card.dart';

class DocumentConverterScreen extends StatefulWidget {
  const DocumentConverterScreen({super.key});

  @override
  State<DocumentConverterScreen> createState() => _DocumentConverterScreenState();
}

class _DocumentConverterScreenState extends State<DocumentConverterScreen> {
  File? _selectedFile;
  DocFormat? _detectedFormat;
  DocFormat _targetFormat = DocFormat.pdf;
  bool _isConverting = false;
  String? _resultPath;
  String? _errorMessage;

  final Map<String, DocFormat> _extensionMap = {
    '.pdf': DocFormat.pdf, '.txt': DocFormat.txt, '.csv': DocFormat.csv,
    '.html': DocFormat.html, '.htm': DocFormat.html,
    '.md': DocFormat.markdown, '.markdown': DocFormat.markdown,
  };

  Future<void> _pickFile() async {
    final result = await FilePicker.pickFiles(
      type: FileType.custom,
      allowedExtensions: ['pdf', 'txt', 'csv', 'html', 'htm', 'md', 'markdown'],
    );
    if (result != null && result.files.single.path != null) {
      final file = File(result.files.single.path!);
      final ext = '.${result.files.single.extension?.toLowerCase() ?? ''}';
      setState(() {
        _selectedFile = file;
        _detectedFormat = _extensionMap[ext];
        _resultPath = null;
        _errorMessage = null;
        if (_detectedFormat == _targetFormat) {
          _targetFormat = DocFormat.values.firstWhere((f) => f != _detectedFormat);
        }
      });
    }
  }

  Future<void> _convert() async {
    if (_selectedFile == null || _detectedFormat == null) return;
    setState(() { _isConverting = true; _errorMessage = null; _resultPath = null; });
    try {
      final dir = await getApplicationDocumentsDirectory();
      final outputDir = '${dir.path}/converted';
      await Directory(outputDir).create(recursive: true);
      final path = await ConverterService.convert(
        inputFile: _selectedFile!, fromFormat: _detectedFormat!,
        toFormat: _targetFormat, outputDir: outputDir,
      );
      setState(() { _resultPath = path; _isConverting = false; });
    } catch (e) {
      setState(() { _errorMessage = e.toString(); _isConverting = false; });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Document Converter')),
      body: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 40),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            GlassCard(
              onTap: _pickFile,
              padding: const EdgeInsets.symmetric(vertical: 40, horizontal: 24),
              child: Column(
                children: [
                  Container(
                    padding: const EdgeInsets.all(18),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          theme.colorScheme.primary.withValues(alpha: 0.12),
                          theme.colorScheme.primary.withValues(alpha: 0.04),
                        ],
                      ),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      _selectedFile != null ? Icons.description_rounded : Icons.add_rounded,
                      size: 32,
                      color: theme.colorScheme.primary,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    _selectedFile != null ? _selectedFile!.path.split('/').last : 'Select a Document',
                    style: TextStyle(fontSize: 17, fontWeight: FontWeight.w600, letterSpacing: -0.4, color: theme.colorScheme.onSurface),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _selectedFile != null
                        ? 'Tap to change'
                        : 'PDF, TXT, CSV, HTML, Markdown',
                    style: TextStyle(fontSize: 14, color: theme.colorScheme.onSurface.withValues(alpha: 0.4)),
                  ),
                  if (_detectedFormat != null) ...[
                    const SizedBox(height: 12),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                        color: const Color(0xFF34C759).withValues(alpha: 0.12),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Text(
                        'Detected: ${_detectedFormat!.label}',
                        style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Color(0xFF34C759)),
                      ),
                    ),
                  ],
                ],
              ),
            ),

            if (_selectedFile != null) ...[
              const SizedBox(height: 24),
              const SectionHeader(title: 'Convert to'),
              GlassCard(
                padding: const EdgeInsets.all(16),
                child: Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: DocFormat.values.where((f) => f != _detectedFormat).map((format) {
                    final selected = _targetFormat == format;
                    return GestureDetector(
                      onTap: () => setState(() => _targetFormat = format),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 10),
                        decoration: BoxDecoration(
                          color: selected ? theme.colorScheme.primary : theme.colorScheme.primary.withValues(alpha: 0.06),
                          borderRadius: BorderRadius.circular(22),
                        ),
                        child: Text(
                          format.label,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                            color: selected ? Colors.white : theme.colorScheme.primary,
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),

              const SizedBox(height: 24),
              _AppleButton(
                label: _isConverting ? 'Converting...' : 'Convert',
                icon: _isConverting ? null : Icons.arrow_forward_rounded,
                isLoading: _isConverting,
                onPressed: _isConverting ? null : _convert,
              ),
            ],

            if (_errorMessage != null) ...[
              const SizedBox(height: 20),
              _ErrorBanner(message: _errorMessage!),
            ],

            if (_resultPath != null) ...[
              const SizedBox(height: 20),
              SuccessCard(
                title: 'Conversion Complete',
                subtitle: _resultPath!.split('/').last,
                actions: [
                  _AppleButton(
                    label: 'Open',
                    icon: Icons.open_in_new_rounded,
                    outlined: true,
                    compact: true,
                    onPressed: () => OpenFile.open(_resultPath!),
                  ),
                  const SizedBox(width: 12),
                  _AppleButton(
                    label: 'Share',
                    icon: Icons.ios_share_rounded,
                    compact: true,
                    onPressed: () => SharePlus.instance.share(ShareParams(files: [XFile(_resultPath!)])),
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

class _AppleButton extends StatelessWidget {
  final String label;
  final IconData? icon;
  final bool isLoading;
  final bool outlined;
  final bool compact;
  final VoidCallback? onPressed;

  const _AppleButton({
    required this.label,
    this.icon,
    this.isLoading = false,
    this.outlined = false,
    this.compact = false,
    this.onPressed,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (outlined) {
      return OutlinedButton.icon(
        onPressed: onPressed,
        icon: icon != null ? Icon(icon, size: 18) : const SizedBox.shrink(),
        label: Text(label),
        style: OutlinedButton.styleFrom(
          padding: compact ? const EdgeInsets.symmetric(horizontal: 20, vertical: 12) : null,
        ),
      );
    }
    return FilledButton.icon(
      onPressed: onPressed,
      icon: isLoading
          ? SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: theme.colorScheme.onPrimary))
          : (icon != null ? Icon(icon, size: 18) : const SizedBox.shrink()),
      label: Text(label),
      style: FilledButton.styleFrom(
        padding: compact ? const EdgeInsets.symmetric(horizontal: 20, vertical: 12) : null,
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return GlassCard(
      color: const Color(0xFFFF3B30).withValues(alpha: 0.08),
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded, color: Color(0xFFFF3B30), size: 22),
          const SizedBox(width: 12),
          Expanded(child: Text(message, style: const TextStyle(fontSize: 14, color: Color(0xFFFF3B30)))),
        ],
      ),
    );
  }
}
