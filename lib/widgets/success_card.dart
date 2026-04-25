import 'package:flutter/material.dart';
import 'glass_card.dart';

class SuccessCard extends StatelessWidget {
  final String title;
  final String? subtitle;
  final Widget? extra;
  final List<Widget> actions;

  const SuccessCard({
    super.key,
    required this.title,
    this.subtitle,
    this.extra,
    required this.actions,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassCard(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: [const Color(0xFF34C759).withValues(alpha: 0.15), const Color(0xFF30D158).withValues(alpha: 0.05)],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_rounded, size: 36, color: Color(0xFF34C759)),
          ),
          const SizedBox(height: 16),
          Text(title, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w600, letterSpacing: -0.4)),
          if (subtitle != null) ...[
            const SizedBox(height: 4),
            Text(subtitle!, style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface.withValues(alpha: 0.5))),
          ],
          if (extra != null) ...[
            const SizedBox(height: 16),
            extra!,
          ],
          const SizedBox(height: 20),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: actions,
          ),
        ],
      ),
    );
  }
}
