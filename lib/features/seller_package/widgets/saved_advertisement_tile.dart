import 'dart:ui' show ImageFilter;
import 'package:flutter/material.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/product_details/screens/product_details_screen.dart';
import 'package:sixvalley_vendor_app/features/addProduct/screens/add_product_tab_view_screen.dart';
import 'package:sixvalley_vendor_app/features/wallet/widgets/vendor_finance_ui.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/vendor_workspace.dart';
import 'package:sixvalley_vendor_app/utill/app_constants.dart';

Future<void> openSavedAdvertisement(
    BuildContext context, Map<String, dynamic> data,
    {bool edit = false}) async {
  final response = await VendorWorkspace.instance.client
      .get('${AppConstants.productDetails}${data['id']}');
  final product = Product.fromJson(Map<String, dynamic>.from(response.data));
  if (!context.mounted) return;
  await Navigator.push(
      context,
      MaterialPageRoute(
          builder: (_) => edit
              ? AddProductTabView(product: product, fromHome: false)
              : ProductDetailsScreen(productModel: product)));
}

class SavedAdvertisementTile extends StatelessWidget {
  final Map<String, dynamic> data;
  final VoidCallback onReturn;
  const SavedAdvertisementTile(
      {super.key, required this.data, required this.onReturn});
  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final workspace = data['vendor_workspace'] as Map? ?? {};
    Future<void> open({bool edit = false}) async {
      try {
        await openSavedAdvertisement(context, data, edit: edit);
        if (context.mounted) onReturn();
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context)
              .showSnackBar(SnackBar(content: Text(financeError(context, e))));
        }
      }
    }

    final hidden = workspace['advertising_visible'] == false;
    return Card(
        margin: const EdgeInsets.only(bottom: 10),
        clipBehavior: Clip.antiAlias,
        child: ListTile(
            onTap: () => open(),
            contentPadding: const EdgeInsetsDirectional.fromSTEB(14, 6, 6, 6),
            leading: ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: data['thumbnail_url'] != null
                    ? ImageFiltered(
                        enabled: hidden,
                        imageFilter: ImageFilter.blur(sigmaX: 4, sigmaY: 4),
                        child: Image.network('${data['thumbnail_url']}',
                            width: 52,
                            height: 52,
                            fit: BoxFit.cover,
                            errorBuilder: (_, __, ___) =>
                                const SizedBox.square(
                                    dimension: 52,
                                    child: Icon(Icons.image_outlined))))
                    : const SizedBox.square(
                        dimension: 52, child: Icon(Icons.image_outlined))),
            title: Text('${data['name']}',
                maxLines: 1, overflow: TextOverflow.ellipsis),
            subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                      '${financeMoney(context, data['unit_price'])} · ${data['product_view_count'] ?? 0} ${ar ? 'مشاهدة' : 'views'}'),
                  if (hidden)
                    Text(ar ? 'مخفي عن العملاء' : 'Hidden from customers',
                        style: TextStyle(
                            color: Theme.of(context).colorScheme.error,
                            fontSize: 12)),
                  if (workspace['legacy_exempt'] == true)
                    Text(
                        ar ? 'إعلان قديم مستثنى' : 'Legacy exempt advertisement',
                        style: const TextStyle(fontSize: 12)),
                ]),
            trailing: IconButton(
                tooltip: ar ? 'تعديل' : 'Edit',
                icon: const Icon(Icons.edit_outlined),
                onPressed: () => open(edit: true))));
  }
}

class VendorProductViews extends StatelessWidget {
  final Map<String, dynamic> data;
  const VendorProductViews({super.key, required this.data});

  @override
  Widget build(BuildContext context) {
    final ar = Localizations.localeOf(context).languageCode == 'ar';
    final additions = int.tryParse('${data['administrative_view_additions']}') ?? 0;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text('${ar ? 'عدد المشاهدات' : 'View count'}: ${data['product_view_count'] ?? 0}'),
      if (additions > 0)
        Text('${ar ? 'منها إضافات إدارية' : 'Including administrative additions'}: $additions',
            style: Theme.of(context).textTheme.bodySmall),
    ]);
  }
}
