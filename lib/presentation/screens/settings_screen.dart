import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import '../../core/constants/app_constants.dart';
import '../../features/pro/premium_gate.dart';
import '../../services/pdf_service.dart';
import '../../services/gamification_service.dart' as gamification;
import '../../providers/habit_provider.dart';
import '../../providers/theme_provider.dart';
import 'badges_screen.dart';
import 'templates_screen.dart';
import 'paywall_screen.dart';
import 'profile_screen.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final habits = ref.watch(habitsListProvider);
    final isPremium = PremiumGate.isPremium;
    final themeMode = ref.watch(themeModeProvider);
    final themeNotifier = ref.read(themeModeProvider.notifier);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16.0),
        children: [
          Text('Account', style: Theme.of(context).textTheme.displayMedium),
          const Gap(16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.person),
              title: const Text('Profile'),
              subtitle: const Text('Manage your account details'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const ProfileScreen()),
                );
              },
            ),
          ),
          const Gap(32),
          // Premium Status Card
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        isPremium ? Icons.star : Icons.star_border,
                        color: isPremium
                            ? Theme.of(context).colorScheme.primary
                            : Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                      const Gap(12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isPremium ? 'Premium Active' : 'Free Plan',
                              style: Theme.of(context).textTheme.displayMedium,
                            ),
                            Text(
                              isPremium
                                  ? 'Unlimited habits & features'
                                  : '${habits.length}/${AppConstants.freeHabitLimit} habits',
                              style: Theme.of(context).textTheme.bodyMedium,
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  if (!isPremium) ...[
                    const Gap(16),
                    FilledButton.icon(
                      onPressed: () {
                        Navigator.of(context).push(
                          MaterialPageRoute(
                            builder: (_) => const PaywallScreen(),
                          ),
                        );
                      },
                      icon: const Icon(Icons.upgrade),
                      label: const Text('Upgrade to Premium'),
                    ),
                  ],
                ],
              ),
            ),
          ),
          const Gap(32),
          _buildAppearanceSection(context, themeMode, themeNotifier),
          const Gap(32),
          // Templates Section
          Text('Templates', style: Theme.of(context).textTheme.displayMedium),
          const Gap(16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.auto_awesome),
              title: const Text('Glow Templates'),
              subtitle: const Text('Pre-made habit packs to get started'),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(context).push(
                  MaterialPageRoute(builder: (_) => const TemplatesScreen()),
                );
              },
            ),
          ),
          const Gap(32),
          // Badges Section
          Text(
            'Achievements',
            style: Theme.of(context).textTheme.displayMedium,
          ),
          const Gap(16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.emoji_events),
              title: const Text('View Badges'),
              subtitle: Text(
                '${badgeStatuses(habits).where((b) => b.unlocked).length} of ${gamification.GamificationService.allBadges.length} unlocked',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: () {
                Navigator.of(
                  context,
                ).push(MaterialPageRoute(builder: (_) => const BadgesScreen()));
              },
            ),
          ),
          const Gap(24),
          // Export Section
          Text(
            'Export & Backup',
            style: Theme.of(context).textTheme.displayMedium,
          ),
          const Gap(12),
          Card(
            child: ListTile(
              leading: const Icon(Icons.picture_as_pdf),
              title: const Text('Export Habit Report'),
              subtitle: Text(
                isPremium
                    ? 'Generate PDF report of your progress'
                    : 'Premium feature - Upgrade to export',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              trailing: const Icon(Icons.chevron_right),
              onTap: isPremium
                  ? () async {
                      if (!context.mounted) return;
                      try {
                        final pdfBytes = await PdfService.generateHabitReport(
                          habits: habits,
                        );
                        if (!context.mounted) return;
                        await PdfService.sharePdf(
                          context,
                          pdfBytes,
                          'StreakAura_Report.pdf',
                        );
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(context).showSnackBar(
                          const SnackBar(
                            content: Text('Report exported successfully!'),
                          ),
                        );
                      } catch (e) {
                        if (!context.mounted) return;
                        ScaffoldMessenger.of(
                          context,
                        ).showSnackBar(SnackBar(content: Text('Error: $e')));
                      }
                    }
                  : () {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Upgrade to Premium to export reports'),
                        ),
                      );
                    },
            ),
          ),
          const Gap(32),
          // About Section
          Text('About', style: Theme.of(context).textTheme.displayMedium),
          const Gap(16),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('App Version'),
              subtitle: const Text('1.0.0'),
            ),
          ),
          const Gap(8),
          Card(
            child: ListTile(
              leading: const Icon(Icons.favorite),
              title: const Text('Made with ❤️'),
              subtitle: Text(AppConstants.tagline),
            ),
          ),
          const Gap(48),
        ],
      ),
    );
  }

  Widget _buildAppearanceSection(
    BuildContext context,
    ThemeMode themeMode,
    ThemeModeNotifier themeNotifier,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Appearance', style: Theme.of(context).textTheme.displayMedium),
        const Gap(16),
        Card(
          child: Column(
            children: [
              SwitchListTile(
                value: themeMode == ThemeMode.dark,
                onChanged: themeNotifier.toggleDarkMode,
                title: const Text('Dark Mode'),
                subtitle: const Text('Switch between light and dark themes'),
                secondary: const Icon(Icons.dark_mode),
              ),
              ListTile(
                leading: const Icon(Icons.brightness_medium),
                title: const Text('System Default'),
                subtitle: const Text('Follow your device theme settings'),
                trailing: themeMode == ThemeMode.system
                    ? Icon(Icons.check, color: Theme.of(context).colorScheme.primary)
                    : null,
                onTap: () => themeNotifier.setThemeMode(ThemeMode.system),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
