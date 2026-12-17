import 'dart:async';

typedef ProductImageLoadCallback = Future<void> Function(int productId);

/// Owns the delayed product-image refresh so editor disposal and product
/// switching cancel pending work before it reaches the shared image controller.
class ProductImageLoadScheduler {
  Timer? _timer;
  int _generation = 0;

  void schedule({
    required int productId,
    required Duration delay,
    required bool Function() isActive,
    required ProductImageLoadCallback load,
  }) {
    _timer?.cancel();
    final generation = ++_generation;
    _timer = Timer(delay, () {
      _timer = null;
      if (generation != _generation || !isActive()) return;
      load(productId);
    });
  }

  void cancel() {
    _generation++;
    _timer?.cancel();
    _timer = null;
  }

  void dispose() => cancel();
}
