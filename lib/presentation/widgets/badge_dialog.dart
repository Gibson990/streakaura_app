import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';
import '../../services/gamification_service.dart' as gamification;

class BadgeDialog extends StatefulWidget {
  final gamification.Badge badge;

  const BadgeDialog({
    super.key,
    required this.badge,
  });

  @override
  State<BadgeDialog> createState() => _BadgeDialogState();
}

class _BadgeDialogState extends State<BadgeDialog> {
  late ConfettiController _confettiController;

  @override
  void initState() {
    super.initState();
    _confettiController = ConfettiController(
      duration: const Duration(seconds: 3),
    );
    // Play confetti when dialog appears
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _confettiController.play();
    });
  }

  @override
  void dispose() {
    _confettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final confettiColors = [
      cs.primary,
      cs.onPrimaryContainer,
      cs.primaryContainer,
      cs.onSurfaceVariant,
    ];
    return Dialog(
      child: Stack(
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: cs.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  widget.badge.emoji,
                  style: const TextStyle(fontSize: 56),
                ),
                const SizedBox(height: 16),
                Text(
                  'Badge Unlocked!',
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(color: cs.onSurface),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.badge.name,
                  style: Theme.of(context).textTheme.displayLarge?.copyWith(color: cs.onSurface),
                ),
                const SizedBox(height: 8),
                Text(
                  widget.badge.description,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Awesome!'),
                ),
              ],
            ),
          ),
          // Confetti from top
          Align(
            alignment: Alignment.topCenter,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirection: 1.5708, // 90 degrees (straight down)
              maxBlastForce: 5,
              minBlastForce: 2,
              emissionFrequency: 0.05,
              numberOfParticles: 50,
              gravity: 0.1,
              colors: confettiColors,
            ),
          ),
          // Confetti from center
          Align(
            alignment: Alignment.center,
            child: ConfettiWidget(
              confettiController: _confettiController,
              blastDirectionality: BlastDirectionality.explosive,
              colors: confettiColors,
            ),
          ),
        ],
      ),
    );
  }
}

