import 'package:flutter/material.dart';
import 'package:confetti/confetti.dart';

class StreakMilestoneDialog extends StatefulWidget {
  final int streak;
  final String habitName;
  final String emoji;

  const StreakMilestoneDialog({
    super.key,
    required this.streak,
    required this.habitName,
    required this.emoji,
  });

  @override
  State<StreakMilestoneDialog> createState() => _StreakMilestoneDialogState();
}

class _StreakMilestoneDialogState extends State<StreakMilestoneDialog> {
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

  String _getMilestoneMessage() {
    if (widget.streak == 7) {
      return 'Week Warrior! 🔥';
    } else if (widget.streak == 30) {
      return 'Month Master! 🌟';
    } else if (widget.streak == 100) {
      return 'Century Club! 💎';
    }
    return 'Amazing Streak!';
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
                Text(widget.emoji, style: const TextStyle(fontSize: 56)),
                const SizedBox(height: 16),
                Text(
                  _getMilestoneMessage(),
                  style: Theme.of(context).textTheme.displayMedium?.copyWith(color: cs.onSurface),
                ),
                const SizedBox(height: 8),
                Text(
                  '${widget.streak} Day Streak!',
                  style: Theme.of(
                    context,
                  ).textTheme.displayLarge?.copyWith(color: cs.onSurface),
                ),
                const SizedBox(height: 8),
                Text(
                  '${widget.habitName} streak is on fire! 🔥',
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: cs.onSurfaceVariant),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 24),
                FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Keep Going!'),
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
