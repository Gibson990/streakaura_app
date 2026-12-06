import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:gap/gap.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import '../../core/platform_info.dart';
import '../../services/payment_service.dart';
import '../../services/apple_payment_service.dart';
import '../../services/razorpay_payment_service.dart';
import '../../features/pro/premium_gate.dart';

class PaywallScreen extends ConsumerStatefulWidget {
  const PaywallScreen({super.key});

  @override
  ConsumerState<PaywallScreen> createState() => _PaywallScreenState();
}

class _PaywallScreenState extends ConsumerState<PaywallScreen> {
  bool _isLoading = false;
  String? _errorMessage;
  bool _selectedAnnual = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(
          'Upgrade to Premium',
          maxLines: 2,
          style: Theme.of(context).textTheme.titleMedium?.copyWith(
            fontSize: 18,
            fontWeight: FontWeight.w700,
          ),
        ),
        actions: [
          TextButton(
            onPressed: kIsWeb ? null : _restorePurchases,
            child: const Text('Restore'),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Header
            Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 20.0,
                vertical: 28.0,
              ),
              decoration: BoxDecoration(
                color: Theme.of(context).colorScheme.primaryContainer,
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  const Text(
                    '🌟',
                    style: TextStyle(fontSize: 48),
                  ),
                  const Gap(16),
                  Text(
                    'Unlock Your Full Glow',
                    style: Theme.of(context).textTheme.displayLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                    textAlign: TextAlign.center,
                  ),
                  const Gap(8),
                  Text(
                    'Unlimited habits, templates, widgets & more',
                    style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
            const Gap(32),
            
            // Subscription Options
            Text(
              'Choose Your Plan',
              style: Theme.of(context).textTheme.displayMedium,
            ),
            const Gap(16),
            
            // Monthly Plan
            _SubscriptionCard(
              title: 'Monthly',
              price: '\$4.99',
              period: 'per month',
              isSelected: !_selectedAnnual,
              onTap: () => setState(() => _selectedAnnual = false),
              savings: null,
            ),
            const Gap(12),
            
            // Annual Plan
            _SubscriptionCard(
              title: 'Annual',
              price: '\$29.99',
              period: 'per year',
              isSelected: _selectedAnnual,
              onTap: () => setState(() => _selectedAnnual = true),
              savings: 'Save 50%',
            ),
            const Gap(32),
            
            // Features Comparison
            Text(
              'Premium Features',
              style: Theme.of(context).textTheme.displayMedium,
            ),
            const Gap(16),
            _FeatureItem(icon: '✨', text: 'Unlimited habits'),
            _FeatureItem(icon: '📄', text: 'PDF progress reports'),
            _FeatureItem(icon: '🎨', text: 'Glow Templates'),
            _FeatureItem(icon: '📱', text: 'Home & Lock screen widgets'),
            _FeatureItem(icon: '🎯', text: 'Advanced analytics'),
            const Gap(32),
            
            // Error Message
            if (_errorMessage != null)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.error.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  _errorMessage!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (_errorMessage != null) const Gap(16),
            
            // Purchase Button
            FilledButton(
              onPressed: (_isLoading || kIsWeb) ? null : _handlePurchase,
              child: _isLoading
                  ? SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Theme.of(context).colorScheme.onPrimary,
                      ),
                    )
                  : Text(
                      kIsWeb
                          ? 'Payments are not available on web'
                          : isIOSPlatform
                          ? 'Subscribe with Apple Pay'
                          : 'Subscribe with UPI',
                    ),
            ),
            const Gap(16),
            
            // Terms & Privacy
            Wrap(
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: [
                TextButton(
                  onPressed: () {
                    // TODO: Open terms URL
                  },
                  child: const Text('Terms of Service'),
                ),
                Text(
                  ' • ',
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
                TextButton(
                  onPressed: () {
                    // TODO: Open privacy URL
                  },
                  child: const Text('Privacy Policy'),
                ),
              ],
            ),
            const Gap(8),
            Text(
              'Subscription auto-renews. Cancel anytime in App Store settings.',
              style: Theme.of(context).textTheme.bodySmall,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _handlePurchase() async {
    // Show payment method selection dialog
    if (!mounted) return;
    
    final paymentMethod = await showDialog<String>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('Choose Payment Method'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.apple),
              title: const Text('Apple Pay'),
              subtitle: const Text('Pay with Apple Pay'),
              onTap: () => Navigator.of(ctx).pop('apple'),
            ),
            if (isAndroidPlatform) ...[
              const Divider(),
              ListTile(
                leading: const Icon(Icons.account_balance_wallet),
                title: const Text('UPI'),
                subtitle: const Text('Pay with UPI'),
                onTap: () => Navigator.of(ctx).pop('upi'),
              ),
            ],
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text('Cancel'),
          ),
        ],
      ),
    );

    if (paymentMethod == null) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      PaymentService paymentService;
      if (paymentMethod == 'apple' || isIOSPlatform) {
        paymentService = ApplePaymentService();
      } else {
        paymentService = RazorpayPaymentService();
      }

      final success = _selectedAnnual
          ? await paymentService.purchaseAnnual()
          : await paymentService.purchaseMonthly();

      if (success && mounted) {
        // Refresh premium status
        PremiumGate.refresh();
        
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Welcome to Premium! ✨'),
          ),
        );
      } else if (mounted) {
        setState(() {
          _errorMessage = 'Purchase cancelled or failed. Please try again.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Error: ${e.toString()}';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _restorePurchases() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final paymentService = PaymentService.instance;
      final restored = await paymentService.restorePurchases();

      if (restored && mounted) {
        PremiumGate.refresh();
        Navigator.of(context).pop();
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Purchases restored! ✨'),
          ),
        );
      } else if (mounted) {
        setState(() {
          _errorMessage = 'No purchases found to restore.';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Error restoring: ${e.toString()}';
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }
}

class _SubscriptionCard extends StatelessWidget {
  final String title;
  final String price;
  final String period;
  final bool isSelected;
  final VoidCallback onTap;
  final String? savings;

  const _SubscriptionCard({
    required this.title,
    required this.price,
    required this.period,
    required this.isSelected,
    required this.onTap,
    this.savings,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(20.0),
        decoration: BoxDecoration(
          color: isSelected
              ? Theme.of(context).colorScheme.primaryContainer
              : Theme.of(context).colorScheme.surface,
          border: Border.all(
            color: isSelected
                ? Theme.of(context).colorScheme.primary
                : Theme.of(context).colorScheme.outline,
            width: isSelected ? 2 : 1,
          ),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          children: [
            Container(
              width: 24,
              height: 24,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                border: Border.all(
                  color: isSelected
                      ? Theme.of(context).colorScheme.primary
                      : Theme.of(context).colorScheme.outline,
                  width: 2,
                ),
                color: isSelected
                    ? Theme.of(context).colorScheme.primary
                    : Colors.transparent,
              ),
              child: isSelected
                  ? Icon(
                      Icons.check,
                      size: 16,
                      color: Theme.of(context).colorScheme.onPrimary,
                    )
                  : null,
            ),
            const Gap(16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 8,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        title,
                        style: Theme.of(context).textTheme.displayMedium,
                      ),
                      if (savings != null) ...[
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 4,
                          ),
                          decoration: BoxDecoration(
                            color: Theme.of(context).colorScheme.primary,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Text(
                            savings!,
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(context).colorScheme.onPrimary,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const Gap(4),
                  Wrap(
                    crossAxisAlignment: WrapCrossAlignment.end,
                    children: [
                      Text(
                        price,
                        style: Theme.of(context).textTheme.displayLarge?.copyWith(
                              fontSize: 28,
                            ),
                      ),
                      const SizedBox(width: 4),
                      Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text(
                          period,
                          style: Theme.of(context).textTheme.bodyMedium,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeatureItem extends StatelessWidget {
  final String icon;
  final String text;

  const _FeatureItem({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: Row(
        children: [
          Text(icon, style: const TextStyle(fontSize: 24)),
          const Gap(12),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyLarge,
            ),
          ),
          Icon(
            Icons.check_circle,
            color: Theme.of(context).colorScheme.primary,
            size: 20,
          ),
        ],
      ),
    );
  }
}
