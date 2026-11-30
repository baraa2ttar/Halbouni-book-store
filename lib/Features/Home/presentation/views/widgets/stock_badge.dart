import '../../../../../core/exports/ui_exports.dart';
import '../../../domain/entities/product_entity.dart';

/// Shows an "Out of stock" badge for inactive or zero-stock products.
///
/// Renders nothing when [product] is in stock, so callers can place it
/// unconditionally in a layout.
class StockBadge extends StatelessWidget {
  const StockBadge({super.key, required this.product});

  final ProductEntity product;

  @override
  Widget build(BuildContext context) {
    if (product.inStock) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: const Color(0x1AFF0000),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        AppStrings.outOfStock,
        style: AppTextStyles.textStyle14.copyWith(
          color: AppColor.redColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}
