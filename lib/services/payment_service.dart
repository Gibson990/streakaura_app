import '../core/platform_info.dart';
import 'apple_payment_service.dart';
import 'razorpay_payment_service.dart';

/// Abstract payment service interface
abstract class PaymentService {
  Future<bool> purchaseMonthly();
  Future<bool> purchaseAnnual();
  Future<bool> restorePurchases();
  
  static PaymentService get instance {
    if (isIOSPlatform) {
      return ApplePaymentService();
    } else {
      return RazorpayPaymentService();
    }
  }
}

