import 'package:flutter/material.dart';
import '../widgets/glass_card.dart';
import 'document_converter_screen.dart';
import 'photo_to_document_screen.dart';
import 'image_resizer_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  late final List<AnimationController> _controllers;
  late final List<Animation<double>> _fadeAnimations;
  late final List<Animation<Offset>> _slideAnimations;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(4, (i) => AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    ));
    _fadeAnimations = _controllers.map((c) => CurvedAnimation(parent: c, curve: Curves.easeOut)).toList();
    _slideAnimations = _controllers.map((c) => Tween<Offset>(
      begin: const Offset(0, 0.15),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: c, curve: Curves.easeOutCubic))).toList();

    _staggerAnimations();
  }

  void _staggerAnimations() async {
    for (var i = 0; i < _controllers.length; i++) {
      await Future.delayed(const Duration(milliseconds: 80));
      if (mounted) _controllers[i].forward();
    }
  }

  @override
  void dispose() {
    for (final c in _controllers) c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      body: CustomScrollView(
        physics: const BouncingScrollPhysics(),
        slivers: [
          SliverToBoxAdapter(
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'DocConverter',
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.8,
                        color: theme.colorScheme.onSurface,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Convert, optimize & resize',
                      style: TextStyle(
                        fontSize: 17,
                        color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                        letterSpacing: -0.4,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                _animatedChild(0, _buildFeatureTile(
                  context,
                  icon: Icons.arrow_forward_rounded,
                  iconBg: const LinearGradient(colors: [Color(0xFF007AFF), Color(0xFF00C6FF)]),
                  title: 'Document Converter',
                  subtitle: 'PDF, TXT, CSV, HTML, Markdown',
                  onTap: () => _navigate(context, const DocumentConverterScreen()),
                )),
                const SizedBox(height: 12),
                _animatedChild(1, _buildFeatureTile(
                  context,
                  icon: Icons.document_scanner_rounded,
                  iconBg: const LinearGradient(colors: [Color(0xFFFF9500), Color(0xFFFFCC00)]),
                  title: 'Photo to Document',
                  subtitle: 'OCR text extraction from images',
                  onTap: () => _navigate(context, const PhotoToDocumentScreen()),
                )),
                const SizedBox(height: 12),
                _animatedChild(2, _buildFeatureTile(
                  context,
                  icon: Icons.photo_size_select_large_rounded,
                  iconBg: const LinearGradient(colors: [Color(0xFFFF2D55), Color(0xFFFF6482)]),
                  title: 'Image Resizer',
                  subtitle: 'Resize by dimensions, %, or file size',
                  onTap: () => _navigate(context, const ImageResizerScreen()),
                )),
                const SizedBox(height: 28),
                _animatedChild(3, _buildFormatsSection(context)),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _animatedChild(int index, Widget child) {
    return FadeTransition(
      opacity: _fadeAnimations[index],
      child: SlideTransition(position: _slideAnimations[index], child: child),
    );
  }

  Widget _buildFeatureTile(
    BuildContext context, {
    required IconData icon,
    required Gradient iconBg,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    final theme = Theme.of(context);
    return GlassCard(
      onTap: onTap,
      padding: const EdgeInsets.all(16),
      child: Row(
        children: [
          Container(
            width: 52,
            height: 52,
            decoration: BoxDecoration(
              gradient: iconBg,
              borderRadius: BorderRadius.circular(14),
              boxShadow: [
                BoxShadow(
                  color: (iconBg as LinearGradient).colors.first.withValues(alpha: 0.3),
                  blurRadius: 12,
                  offset: const Offset(0, 4),
                ),
              ],
            ),
            child: Icon(icon, color: Colors.white, size: 24),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w600,
                  letterSpacing: -0.4,
                  color: theme.colorScheme.onSurface,
                )),
                const SizedBox(height: 2),
                Text(subtitle, style: TextStyle(
                  fontSize: 14,
                  color: theme.colorScheme.onSurface.withValues(alpha: 0.45),
                  letterSpacing: -0.2,
                )),
              ],
            ),
          ),
          Icon(Icons.chevron_right_rounded, color: theme.colorScheme.onSurface.withValues(alpha: 0.2), size: 22),
        ],
      ),
    );
  }

  Widget _buildFormatsSection(BuildContext context) {
    final theme = Theme.of(context);
    final formats = [
      ('PDF', const Color(0xFFFF3B30)),
      ('TXT', const Color(0xFF007AFF)),
      ('CSV', const Color(0xFF34C759)),
      ('HTML', const Color(0xFFFF9500)),
      ('Markdown', const Color(0xFFAF52DE)),
      ('Image', const Color(0xFF5AC8FA)),
    ];

    return GlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: theme.colorScheme.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(Icons.layers_rounded, size: 18, color: theme.colorScheme.primary),
              ),
              const SizedBox(width: 10),
              Text('Supported Formats', style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                letterSpacing: -0.3,
                color: theme.colorScheme.onSurface,
              )),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: formats.map((f) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
              decoration: BoxDecoration(
                color: f.$2.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(f.$1, style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                color: f.$2,
                letterSpacing: -0.2,
              )),
            )).toList(),
          ),
        ],
      ),
    );
  }

  void _navigate(BuildContext context, Widget screen) {
    Navigator.push(context, PageRouteBuilder(
      pageBuilder: (_, __, ___) => screen,
      transitionsBuilder: (_, animation, __, child) {
        return FadeTransition(
          opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut),
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0.05, 0), end: Offset.zero)
                .animate(CurvedAnimation(parent: animation, curve: Curves.easeOutCubic)),
            child: child,
          ),
        );
      },
      transitionDuration: const Duration(milliseconds: 350),
    ));
  }
}
