import 'package:flutter/material.dart';
import 'package:sixvalley_vendor_app/features/addProduct/screens/add_product_tab_view_screen.dart';

/// The only header action: a labelled "add product" button.
class VendorAddProductButton extends StatelessWidget {
  const VendorAddProductButton({super.key});

  @override
  Widget build(BuildContext context) => Padding(
      padding: const EdgeInsetsDirectional.only(end: 12),
      child: Center(
          child: ElevatedButton(
              style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: Theme.of(context).colorScheme.primary,
                  foregroundColor: Theme.of(context).colorScheme.onPrimary,
                  minimumSize: const Size(0, 36),
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  tapTargetSize: MaterialTapTargetSize.shrinkWrap),
              onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                      builder: (_) =>
                          const AddProductTabView(fromHome: false))),
              child: Text(
                  Localizations.localeOf(context).languageCode == 'ar'
                      ? 'إضافة منتج'
                      : 'Add product'))));
}

/// Kept for the funding screen, which still uses the old name.
class VendorAddProductAction extends VendorAddProductButton {
  const VendorAddProductAction({super.key});
}
