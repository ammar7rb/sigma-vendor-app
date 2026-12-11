import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/custom_app_bar_widget.dart';
import 'package:sixvalley_vendor_app/common/basewidgets/vendor_tint_block.dart';
import 'package:sixvalley_vendor_app/features/addProduct/screens/add_product_tab_view_screen.dart';
import 'package:sixvalley_vendor_app/features/product/domain/models/product_model.dart';
import 'package:sixvalley_vendor_app/features/product_details/screens/product_details_screen.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/profile_controller.dart';
import 'package:sixvalley_vendor_app/features/profile/controllers/vendor_workspace.dart';
import 'package:sixvalley_vendor_app/helper/price_converter.dart';
import 'package:sixvalley_vendor_app/localization/language_constrants.dart';
import 'package:sixvalley_vendor_app/theme/app_design.dart';
import 'package:sixvalley_vendor_app/utill/app_constants.dart';
import 'package:sixvalley_vendor_app/utill/images.dart';

/// The vendor's products workspace: search, stock alerts, views, and the
/// details/edit/delete actions of the website product list.
class VendorProductsScreen extends StatefulWidget {
  const VendorProductsScreen({super.key});

  @override
  State<VendorProductsScreen> createState() => _VendorProductsScreenState();
}

class _VendorProductsScreenState extends State<VendorProductsScreen> {
  static const int _pageSize = 20;
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final List<Product> _products = [];
  Set<int>? _inSlot;
  Timer? _debounce;
  String _search = '';
  int _page = 1;
  int _total = 0;
  int _request = 0;
  bool _loading = true;
  bool _loadingMore = false;
  bool _deleting = false;
  String? _error;

  bool get _isArabic => Localizations.localeOf(context).languageCode == 'ar';
  String _label(String arabic, String english) => _isArabic ? arabic : english;
  bool get _hasMore => _products.length < _total;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
    WidgetsBinding.instance.addPostFrameCallback((_) => _bootstrap());
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _searchController.dispose();
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  int? get _sellerId =>
      Provider.of<ProfileController>(context, listen: false).userId;

  Future<void> _bootstrap() async {
    if (!mounted) return;
    if (_sellerId == null) {
      await Provider.of<ProfileController>(context, listen: false)
          .getSellerInfo();
    }
    if (!mounted) return;
    if (_sellerId == null) {
      setState(() {
        _loading = false;
        _error = _label('تعذر تحميل بيانات المتجر.',
            'Could not load the store information.');
      });
      return;
    }
    await _load(reset: true);
  }

  void _onScroll() {
    if (!_scrollController.hasClients ||
        _loadingMore ||
        _loading ||
        !_hasMore) {
      return;
    }
    if (_scrollController.position.extentAfter < 320) {
      _load();
    }
  }

  Future<void> _load({bool reset = false}) async {
    if (!reset && (_loadingMore || _loading || !_hasMore)) return;
    final sellerId = _sellerId;
    if (sellerId == null) return;
    final request = ++_request;
    final requestedPage = reset ? 1 : _page + 1;
    setState(() {
      if (reset) {
        _loading = true;
        _loadingMore = false;
        _error = null;
      } else {
        _loadingMore = true;
      }
    });
    try {
      final slots = reset ? _slotProducts() : null;
      final response = await VendorWorkspace.instance.client.get(
        '/api/v3/seller/products/$sellerId/all-products',
        queryParameters: {
          'limit': _pageSize,
          'offset': requestedPage,
          if (_search.trim().isNotEmpty) 'search': _search.trim(),
          'filter_sort_by': 'latest',
        },
        options: Options(headers: {
          AppConstants.langKey: _isArabic ? 'sa' : 'en',
        }),
      );
      final data = Map<String, dynamic>.from(response.data as Map);
      final items = (data['products'] as List? ?? const [])
          .whereType<Map>()
          .map((item) => Product.fromJson(Map<String, dynamic>.from(item),
              fromGetProducts: true))
          .toList();
      final inSlot = slots == null ? _inSlot : await slots;
      if (!mounted || request != _request) return;
      setState(() {
        _inSlot = inSlot;
        _page = requestedPage;
        if (reset) _products.clear();
        _products.addAll(items);
        _total = int.tryParse('${data['total_size']}') ?? _products.length;
        _error = null;
      });
    } catch (error) {
      if (!mounted || request != _request) return;
      setState(() {
        if (reset) _products.clear();
        _error = _errorMessage(error);
      });
    } finally {
      if (mounted && request == _request) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  /// Products occupying a current advertising slot; null when unknown.
  Future<Set<int>?> _slotProducts() async {
    try {
      final response = await VendorWorkspace.instance.client
          .get('/api/v3/seller/packages/slots');
      return {
        for (final slot in response.data['slots'] as List)
          if (slot['capacity_status'] == 'occupied')
            (slot['product']['id'] as num).toInt()
      };
    } catch (_) {
      return null;
    }
  }

  String _errorMessage(Object error) {
    if (error is DioException && error.response?.data is Map) {
      final data = error.response!.data as Map;
      final errors = data['errors'];
      if (errors is Map && errors.isNotEmpty) {
        final first = errors.values.first;
        return first is List ? '${first.first}' : '$first';
      }
      if (data['message'] != null) return '${data['message']}';
    }
    return _label('تعذر تحميل المنتجات. تأكد من الاتصال وحاول مرة أخرى.',
        'Could not load products. Check your connection and try again.');
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 450), () {
      if (!mounted || value == _search) return;
      setState(() => _search = value);
      _load(reset: true);
    });
  }

  Future<void> _open(Widget screen) async {
    await Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
    if (mounted) await _load(reset: true);
  }

  Future<void> _delete(Product product) async {
    if (_deleting) return;
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(_label('حذف المنتج؟', 'Delete product?')),
        content: Text(_label(
            'لا يمكن التراجع عن الحذف.', 'This cannot be undone.')),
        actions: [
          TextButton(
              onPressed: () => Navigator.pop(context, false),
              child: Text(getTranslated('cancel', context) ?? 'Cancel')),
          FilledButton(
              style: FilledButton.styleFrom(
                  backgroundColor: Theme.of(context).colorScheme.error),
              onPressed: () => Navigator.pop(context, true),
              child: Text(getTranslated('delete', context) ?? 'Delete')),
        ],
      ),
    );
    if (confirmed != true || product.id == null || !mounted) return;
    setState(() => _deleting = true);
    try {
      await VendorWorkspace.instance.client
          .delete('/api/v3/seller/products/delete/${product.id}');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(
              getTranslated('product_deleted_successfully', context) ??
                  _label('تم حذف المنتج.', 'Product deleted.'))));
      await _load(reset: true);
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(_errorMessage(error))));
    } finally {
      if (mounted) setState(() => _deleting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: CustomAppBarWidget(
        title: getTranslated('products', context) ?? 'Products',
        isBackButtonExist: true,
        addProductButton: false,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: Theme.of(context).primaryColor,
        foregroundColor: Colors.white,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        onPressed: () => _open(const AddProductTabView(fromHome: false)),
        label: Text(_label('إضافة منتج', 'Add product')),
      ),
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 760),
          child: RefreshIndicator(
            onRefresh: () => _load(reset: true),
            child: ListView(
              controller: _scrollController,
              physics: const AlwaysScrollableScrollPhysics(),
              // Bottom room so the floating action never covers a card.
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 96),
              children: [
                _searchField(),
                const SizedBox(height: 12),
                if (_loading) const LinearProgressIndicator(),
                if (_error != null && !_loading) ...[
                  const SizedBox(height: 24),
                  _message(
                    icon: Icons.cloud_off_outlined,
                    text: _error!,
                    action: TextButton(
                        onPressed: () => _load(reset: true),
                        child:
                            Text(getTranslated('retry', context) ?? 'Retry')),
                  ),
                ] else if (!_loading && _products.isEmpty) ...[
                  const SizedBox(height: 24),
                  _message(
                    icon: Icons.inventory_2_outlined,
                    text: _search.trim().isEmpty
                        ? _label('لا توجد منتجات.', 'No products.')
                        : _label('لا توجد نتائج.', 'No results.'),
                  ),
                ] else ...[
                  for (final product in _products)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: _card(product),
                    ),
                  if (_loadingMore)
                    const Padding(
                      padding: EdgeInsets.all(12),
                      child: Center(child: CircularProgressIndicator()),
                    ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _searchField() => TextField(
        controller: _searchController,
        onChanged: _onSearchChanged,
        textInputAction: TextInputAction.search,
        onSubmitted: (value) {
          _debounce?.cancel();
          if (value == _search) return;
          setState(() => _search = value);
          _load(reset: true);
        },
        decoration: InputDecoration(
          isDense: true,
          prefixIcon: const Icon(Icons.search),
          hintText: _label('ابحث باسم المنتج', 'Search by product name'),
          suffixIcon: _searchController.text.isEmpty
              ? null
              : IconButton(
                  icon: const Icon(Icons.close),
                  onPressed: () {
                    _debounce?.cancel();
                    _searchController.clear();
                    if (_search.isEmpty) return;
                    setState(() => _search = '');
                    _load(reset: true);
                  }),
        ),
      );

  Widget _card(Product product) {
    final theme = Theme.of(context);
    final stock = product.currentStock ?? 0;
    final lowStock = stock > 0 && stock <= 20;
    final stockColor = stock <= 0
        ? AppDesign.danger
        : (lowStock ? AppDesign.warning : AppDesign.success);
    final imageUrl = product.thumbnailFullUrl?.path ?? '';
    return Material(
      color: theme.cardColor,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDesign.radiusMedium),
        side: BorderSide(color: theme.dividerColor.withValues(alpha: .5)),
      ),
      child: InkWell(
        onTap: () => _open(ProductDetailsScreen(productModel: product)),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(AppDesign.radiusSmall),
                child: SizedBox(
                  width: 84,
                  height: 84,
                  child: imageUrl.isEmpty
                      ? Image.asset(Images.placeholderImage, fit: BoxFit.cover)
                      : FadeInImage.assetNetwork(
                          placeholder: Images.placeholderImage,
                          image: imageUrl,
                          fit: BoxFit.cover,
                          imageErrorBuilder: (_, __, ___) => Image.asset(
                              Images.placeholderImage,
                              fit: BoxFit.cover),
                        ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: Text(
                            product.name ?? '',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                        PopupMenuButton<String>(
                          padding: EdgeInsets.zero,
                          icon: const Icon(Icons.more_horiz),
                          onSelected: (value) => switch (value) {
                            'edit' => _open(AddProductTabView(
                                product: product, fromHome: false)),
                            'delete' => _delete(product),
                            _ => _open(
                                ProductDetailsScreen(productModel: product)),
                          },
                          itemBuilder: (_) => [
                            PopupMenuItem(
                                value: 'details',
                                child: Text(
                                    getTranslated('product_details', context) ??
                                        'Details')),
                            PopupMenuItem(
                                value: 'edit',
                                child: Text(
                                    getTranslated('edit', context) ?? 'Edit')),
                            PopupMenuItem(
                                value: 'delete',
                                child: Text(getTranslated('delete', context) ??
                                    'Delete')),
                          ],
                        ),
                      ],
                    ),
                    Text(
                        product.privateReference != null
                            ? 'AD-${product.privateReference}'
                            : 'P${product.id ?? ''}',
                        style: theme.textTheme.bodySmall),
                    const SizedBox(height: 4),
                    Text(
                      PriceConverter.convertPrice(
                          context, product.unitPrice ?? 0),
                      style: theme.textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w800,
                        color: AppDesign.foregroundAccent(theme.brightness),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Wrap(spacing: 6, runSpacing: 6, children: [
                      if (_inSlot != null)
                        _inSlot!.contains(product.id)
                            ? _chip(
                                icon: Icons.grid_view_outlined,
                                text: _label('في مساحة', 'In a slot'),
                                color: AppDesign.success)
                            : _chip(
                                icon: Icons.grid_off_outlined,
                                text: _label('خارج المساحات', 'Not in a slot'),
                                color: theme.hintColor),
                      _chip(
                        icon: stock <= 0
                            ? Icons.error_outline
                            : lowStock
                                ? Icons.warning_amber_outlined
                                : Icons.inventory_2_outlined,
                        text: '${_label('المخزون', 'Stock')}: $stock',
                        color: stockColor,
                      ),
                      _chip(
                        icon: Icons.visibility_outlined,
                        text: '${product.productViewCount ?? 0}',
                        color: AppDesign.primary,
                      ),
                    ]),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _chip(
      {required IconData icon, required String text, required Color color}) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
          color: color.withValues(alpha: dark ? .22 : .09),
          borderRadius: BorderRadius.circular(30)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Icon(icon, size: 13, color: dark ? Colors.white : color),
        const SizedBox(width: 4),
        Flexible(
            child: Text(text,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: dark ? Colors.white : color))),
      ]),
    );
  }

  Widget _message(
      {required IconData icon, required String text, Widget? action}) {
    final theme = Theme.of(context);
    return VendorTintCard(
      color: theme.colorScheme.primary,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(children: [
          Icon(icon, size: 36),
          const SizedBox(height: 10),
          Text(text, textAlign: TextAlign.center),
          if (action != null) ...[const SizedBox(height: 12), action],
        ]),
      ),
    );
  }
}
