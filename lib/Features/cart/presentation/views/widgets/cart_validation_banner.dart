import '../../../../../core/exports/ui_exports.dart';
import '../../../domain/entities/cart_validation_result.dart';

/// Lists what a cart revalidation changed and gates ordering until the
/// customer acknowledges it.
class CartValidationBanner extends StatelessWidget {
  const CartValidationBanner({
    super.key,
    required this.result,
    required this.onAcknowledged,
  });

  final CartValidationResult result;
  final VoidCallback onAcknowledged;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF4E5),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColor.primaryColor.withAlpha(80)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline,
                size: 20,
                color: AppColor.primaryColor,
              ),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.cartUpdatedTitle,
                  style: AppTextStyles.textStyle16.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),
          if (result.removedNames.isNotEmpty) ...[
            const SizedBox(height: 8),
            _ChangeLine(
              label: AppStrings.removedUnavailable,
              names: result.removedNames,
            ),
          ],
          if (result.priceChangedNames.isNotEmpty) ...[
            const SizedBox(height: 6),
            _ChangeLine(
              label: AppStrings.priceUpdated,
              names: result.priceChangedNames,
            ),
          ],
          if (result.stockReducedNames.isNotEmpty) ...[
            const SizedBox(height: 6),
            _ChangeLine(
              label: AppStrings.quantityReduced,
              names: result.stockReducedNames,
            ),
          ],
          Align(
            alignment: AlignmentDirectional.centerEnd,
            child: TextButton(
              onPressed: onAcknowledged,
              child: const Text(AppStrings.reviewedCartChanges),
            ),
          ),
        ],
      ),
    );
  }
}

class _ChangeLine extends StatelessWidget {
  const _ChangeLine({required this.label, required this.names});

  final String label;
  final List<String> names;

  @override
  Widget build(BuildContext context) {
    return Text(
      '$label: ${names.join(', ')}',
      style: AppTextStyles.textStyle14.copyWith(
        color: AppColor.titleColor,
      ),
    );
  }
}
