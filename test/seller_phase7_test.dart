import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('production startup and dashboard do not depend on preview-only code',
      () {
    final mainSource = File('lib/main.dart').readAsStringSync();
    final dashboard =
        File('lib/features/dashboard/screens/dashboard_screen.dart')
            .readAsStringSync();
    final home = File('lib/features/home/screens/home_page_screen.dart')
        .readAsStringSync();
    expect(mainSource, contains('if (!kIsWeb)'));
    expect(dashboard, contains('HomePageScreen'));
    expect(dashboard, isNot(contains('SellerDashboardOverviewWidget')));
    expect(home, contains('SellerDashboardOverviewWidget'));
    expect(dashboard, isNot(contains('vendor-stage1-preview')));
    expect(home, isNot(contains('vendor-stage1-preview')));
  });

  test('shipping dispute action is last and uses warning styling', () {
    final source = File(
            'lib/features/order_details/widgets/seller_shipping_assignment_widget.dart')
        .readAsStringSync();
    final action = source.lastIndexOf("tr('shipping_due_support_action')");
    final history = source.indexOf("tr('seller_journey_proof_history')");
    expect(action, greaterThan(history));
    expect(source, contains('foregroundColor: AppDesign.warning'));
    expect(source, contains('width: double.infinity'));
  });

  test('wallet distinguishes restricted balances and invoice receivables', () {
    final finance =
        File('lib/features/wallet/screens/seller_finance_screen.dart')
            .readAsStringSync();
    for (final key in ['available_balance', 'payments_balance']) {
      expect(finance, contains(key));
    }
    final invoices = File('lib/features/wallet/screens/vendor_invoices_screen.dart')
        .readAsStringSync();
    expect(invoices, contains("summary['total_receivables']"));
    expect(invoices, contains("summary['settled_total']"));
  });

  test('phase previews remove order-detail floating action and shipping note',
      () {
    final phase3 =
        File('E:/xampp/htdocs/ba/public/vendor-stage1-preview/phase3.html')
            .readAsStringSync();
    final details = phase3.substring(
        phase3.indexOf('const details='), phase3.indexOf('const support='));
    expect(details, isNot(contains(r'${floating}')));
    expect(phase3, contains('اعتراض على الطلب أو تقديم بلاغ'));
    final phase6 =
        File('E:/xampp/htdocs/ba/public/vendor-stage1-preview/phase6.html')
            .readAsStringSync();
    expect(phase6, isNot(contains('إعدادات الشحن تدار من المنصة')));
    expect(phase6, contains('الرصيد المستحق'));
  });

  test('phase seven responsive breakpoints cover phone and tablet', () {
    final menu = File('lib/features/menu/widgets/vendor_menu_widget.dart')
        .readAsStringSync();
    final profile =
        File('lib/features/profile/screens/seller_profile_screen.dart')
            .readAsStringSync();
    expect(menu, contains('constraints.maxWidth >= 700'));
    expect(profile, contains('constraints.maxWidth >= 700'));
  });

  test('dashboard keeps financial details in wallet and invoices', () {
    final source =
        File('lib/features/home/widgets/seller_dashboard_overview_widget.dart')
            .readAsStringSync();
    expect(
        File('lib/features/menu/widgets/vendor_menu_widget.dart')
            .readAsStringSync(),
        contains('VendorInvoicesScreen'));
    expect(source, isNot(contains('VendorInvoicesScreen')));
    expect(
        File('lib/features/dashboard/screens/dashboard_screen.dart')
            .readAsStringSync(),
        contains('SellerFinanceScreen'));
    // The home wallet block shows both balances; invoices stay in the menu.
    expect(source, contains("money('operating')"));
    expect(source, isNot(contains('seller_wallet_total')));
  });

  test('purchase and insurance wallets have independent funding targets', () {
    final funding =
        File('lib/features/wallet/screens/seller_balance_funding_screen.dart')
            .readAsStringSync();
    final dashboard =
        File('lib/features/wallet/screens/seller_finance_screen.dart')
            .readAsStringSync();
    final repository =
        File('lib/features/wallet/domain/repositories/wallet_repository.dart')
            .readAsStringSync();
    expect(dashboard, isNot(contains("fund('insurance')")));
    expect(funding, contains("'wallet_target': 'operating'"));
    expect(repository, contains("'wallet_target': walletTarget"));
  });

  test('finance records expose shipping and insurance availability dates', () {
    final finance =
        File('lib/features/wallet/screens/seller_finance_screen.dart')
            .readAsStringSync();
    expect(finance, isNot(contains("row['return_at']")));
    expect(finance, isNot(contains("totals['next_return_amount']")));
  });

  test('home header holds the logo only', () {
    final home = File('lib/features/home/screens/home_page_screen.dart')
        .readAsStringSync();
    // Notifications and messages are blocks on the home page, not header icons.
    expect(home, isNot(contains('VendorNavigationActions')));
    expect(home, isNot(contains('Icons.translate_rounded')));
  });

  test('vendor navigation uses unified vector icons', () {
    final dashboard =
        File('lib/features/dashboard/screens/dashboard_screen.dart')
            .readAsStringSync();
    expect(dashboard, contains('Icons.home_outlined'));
    expect(dashboard, contains('Icons.receipt_long_outlined'));
    expect(dashboard, isNot(contains('child: Image.asset(icon')));
  });
}
