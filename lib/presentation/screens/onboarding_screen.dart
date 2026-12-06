import 'package:flutter/material.dart';
import 'package:gap/gap.dart';
import 'package:hive_flutter/hive_flutter.dart';

import '../../core/constants/app_constants.dart';
import 'home_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentPage = 0;
  final Set<String> _selectedGoalIds = <String>{};

  late final List<OnboardingSlide> _slides = [
    const OnboardingSlide.story(
      emoji: '✨',
      title: 'Add Your Habits',
      description:
          'Create habits that light up your life. Choose an emoji, set your goal, and start glowing.',
    ),
    const OnboardingSlide.story(
      emoji: '🔥',
      title: 'Check In Daily',
      description:
          'One tap to check in. Watch your streaks grow and your Aura Score rise with every action.',
    ),
    const OnboardingSlide.story(
      emoji: '🌟',
      title: 'Glow Up',
      description:
          'Build consistency, unlock badges, and see your daily glow transform into lasting change.',
    ),
    OnboardingSlide.goalSelection(
      title: 'Choose Your Glow Goals',
      description:
          'Pick what you’d love to focus on first — we’ll tailor templates just for you.',
      goals: const [
        GlowGoal(
          id: 'energy',
          emoji: '⚡',
          title: 'Morning Energy',
          subtitle: 'Own your AM routine',
        ),
        GlowGoal(
          id: 'focus',
          emoji: '🎯',
          title: 'Deep Focus',
          subtitle: 'Block distractions & flow',
        ),
        GlowGoal(
          id: 'wellness',
          emoji: '🧘',
          title: 'Mind & Body',
          subtitle: 'Move & breathe daily',
        ),
        GlowGoal(
          id: 'creator',
          emoji: '🎨',
          title: 'Creator Glow',
          subtitle: 'Ship your art & ideas',
        ),
        GlowGoal(
          id: 'relationships',
          emoji: '💞',
          title: 'Heart Habits',
          subtitle: 'Stay close to your people',
        ),
      ],
    ),
  ];

  bool get _isOnLastPage => _currentPage == _slides.length - 1;

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _completeOnboarding() async {
    final settingsBox = Hive.box(AppConstants.settingsBox);
    await settingsBox.put('onboarding_completed', true);
    await settingsBox.put('glow_goals', _selectedGoalIds.toList());

    if (!mounted) return;
    Navigator.of(
      context,
    ).pushReplacement(MaterialPageRoute(builder: (_) => const HomeScreen()));
  }

  void _nextPage() {
    if (_isOnLastPage) {
      _completeOnboarding();
      return;
    }
    _pageController.nextPage(
      duration: const Duration(milliseconds: 320),
      curve: Curves.easeInOut,
    );
  }

  void _skip() {
    _completeOnboarding();
  }

  void _toggleGoal(String id) {
    setState(() {
      if (_selectedGoalIds.contains(id)) {
        _selectedGoalIds.remove(id);
      } else {
        _selectedGoalIds.add(id);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 8, 0),
              child: Row(
                children: [
                  Expanded(
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(999),
                      child: LinearProgressIndicator(
                        value: (_currentPage + 1) / _slides.length,
                        minHeight: 4,
                      ),
                    ),
                  ),
                  const Gap(12),
                  TextButton(
                    onPressed: _skip,
                    style: TextButton.styleFrom(
                      foregroundColor: cs.onSurfaceVariant,
                    ),
                    child: const Text('Skip'),
                  ),
                ],
              ),
            ),
            Expanded(
              child: PageView.builder(
                controller: _pageController,
                itemCount: _slides.length,
                onPageChanged: (index) => setState(() => _currentPage = index),
                itemBuilder: (context, index) => LayoutBuilder(
                  builder: (context, constraints) => SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    child: ConstrainedBox(
                      constraints: BoxConstraints(
                        minHeight: constraints.maxHeight - 32,
                      ),
                      child: Center(
                        child: _slides[index].type == OnboardingSlideType.story
                            ? _StorySlide(slide: _slides[index])
                            : _GoalSelectionSlide(
                                slide: _slides[index],
                                selectedGoalIds: _selectedGoalIds,
                                onToggleGoal: _toggleGoal,
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(
                _slides.length,
                (index) => AnimatedContainer(
                  duration: const Duration(milliseconds: 250),
                  width: _currentPage == index ? 20 : 8,
                  height: 8,
                  margin: const EdgeInsets.symmetric(horizontal: 3),
                  decoration: BoxDecoration(
                    color: _currentPage == index ? cs.primary : cs.outline,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: _isOnLastPage && _selectedGoalIds.isEmpty
                      ? () => _toggleGoal(_slides.last.goals!.first.id)
                      : _nextPage,
                  child: Text(
                    _isOnLastPage
                        ? (_selectedGoalIds.isEmpty
                              ? 'Surprise Me ✨'
                              : 'Finish & Glow ✨')
                        : 'Next',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _StorySlide extends StatelessWidget {
  const _StorySlide({required this.slide});

  final OnboardingSlide slide;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 112,
          height: 112,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: cs.primaryContainer,
            shape: BoxShape.circle,
          ),
          child: Text(slide.emoji ?? '', style: const TextStyle(fontSize: 52)),
        ),
        const Gap(28),
        Text(
          slide.title,
          textAlign: TextAlign.center,
          style: theme.textTheme.displayLarge?.copyWith(fontSize: 28),
        ),
        const Gap(12),
        Text(
          slide.description ?? '',
          textAlign: TextAlign.center,
          style: theme.textTheme.bodyLarge?.copyWith(
            height: 1.5,
            color: cs.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _GoalSelectionSlide extends StatelessWidget {
  const _GoalSelectionSlide({
    required this.slide,
    required this.selectedGoalIds,
    required this.onToggleGoal,
  });

  final OnboardingSlide slide;
  final Set<String> selectedGoalIds;
  final ValueChanged<String> onToggleGoal;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(slide.title, style: theme.textTheme.displayLarge),
        const Gap(8),
        Text(slide.description ?? '', style: theme.textTheme.bodyMedium),
        const Gap(16),
        for (final goal in slide.goals ?? <GlowGoal>[]) ...[
          _GlowGoalTile(
            goal: goal,
            isSelected: selectedGoalIds.contains(goal.id),
            onTap: () => onToggleGoal(goal.id),
          ),
          const Gap(8),
        ],
        const Gap(4),
        Text(
          selectedGoalIds.isEmpty
              ? 'No worries — tap “Surprise Me” and we’ll curate a starter pack.'
              : 'Nice picks! We’ll load habits that match your goals.',
          style: theme.textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _GlowGoalTile extends StatelessWidget {
  const _GlowGoalTile({
    required this.goal,
    required this.isSelected,
    required this.onTap,
  });

  final GlowGoal goal;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    return Material(
      color: isSelected ? cs.primaryContainer : cs.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: BorderSide(
          color: isSelected ? cs.primary : cs.outline,
          width: isSelected ? 1.5 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          child: Row(
            children: [
              Text(goal.emoji, style: const TextStyle(fontSize: 22)),
              const Gap(12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      goal.title,
                      style: theme.textTheme.titleMedium,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    Text(
                      goal.subtitle,
                      style: theme.textTheme.bodySmall,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ],
                ),
              ),
              if (isSelected) Icon(Icons.check_circle, color: cs.primary),
            ],
          ),
        ),
      ),
    );
  }
}

enum OnboardingSlideType { story, goal }

class OnboardingSlide {
  const OnboardingSlide._({
    required this.type,
    this.emoji,
    this.title = '',
    this.description,
    this.goals,
  });

  const OnboardingSlide.story({
    required String emoji,
    required String title,
    required String description,
  }) : this._(
         type: OnboardingSlideType.story,
         emoji: emoji,
         title: title,
         description: description,
       );

  OnboardingSlide.goalSelection({
    required String title,
    required String description,
    required List<GlowGoal> goals,
  }) : this._(
         type: OnboardingSlideType.goal,
         title: title,
         description: description,
         goals: goals,
       );

  final OnboardingSlideType type;
  final String? emoji;
  final String title;
  final String? description;
  final List<GlowGoal>? goals;
}

class GlowGoal {
  const GlowGoal({
    required this.id,
    required this.emoji,
    required this.title,
    required this.subtitle,
  });

  final String id;
  final String emoji;
  final String title;
  final String subtitle;
}
