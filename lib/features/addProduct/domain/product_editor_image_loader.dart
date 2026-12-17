import 'package:sixvalley_vendor_app/features/addProduct/controllers/add_product_image_controller.dart';
import 'package:sixvalley_vendor_app/features/addProduct/domain/product_image_load_scheduler.dart';

/// Owns one product editor's delayed image refresh and request identity so a
/// closing editor cannot cancel or overwrite work started by another editor.
class ProductEditorImageLoader {
  final ProductImageLoadScheduler _scheduler = ProductImageLoadScheduler();
  final Object owner = Object();
  AddProductImageController? _controller;
  bool Function()? _isMounted;
  int? _productId;

  void attach({
    required AddProductImageController controller,
    required bool Function() isMounted,
  }) {
    _controller = controller;
    _isMounted = isMounted;
  }

  void beginSession(int? productId, {bool notify = false}) {
    _productId = productId;
    _scheduler.cancel();
    _controller?.beginProductImageSession(
      owner: owner,
      productId: productId?.toString(),
      notify: notify && _isActive(),
    );
  }

  void loadForProduct(int? productId, {bool notify = true}) {
    _productId = productId;
    final controller = _controller;
    _scheduler.cancel();
    controller?.beginProductImageSession(
      owner: owner,
      productId: productId?.toString(),
      notify: notify && _isActive(),
    );
    if (productId == null) return;
    _scheduler.schedule(
      productId: productId,
      delay: const Duration(milliseconds: 800),
      isActive: () => _isActive() && _productId == productId,
      load: (id) async {
        if (!_isActive() || _productId != id) return;
        final imageController = _controller;
        if (imageController == null) return;
        if (!_isActive() || _productId != id) return;
        await imageController.getProductImage(id.toString(),
            isStorePreviousImage: true, isUpdate: true, owner: owner);
      },
    );
  }

  void detachAndInvalidate({bool notify = true}) {
    _productId = null;
    _scheduler.cancel();
    _controller?.invalidatePendingProductImageRequests(
        owner: owner, notify: notify);
  }

  void dispose() {
    detachAndInvalidate(notify: false);
    _isMounted = null;
    _controller = null;
  }

  bool _isActive() => _isMounted?.call() ?? false;
}
