import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import '../../../../core/constant/app_assets.dart';
import '../../../../core/constant/app_strings.dart';
import '../../../../core/constant/app_text_styles.dart';
import '../../../../core/exports/main_exports.dart';
import '../../../../core/utils/currency_formatter.dart';
import '../../../../core/widgets/custom_button.dart';
import '../../../../core/widgets/retry_button.dart';
import '../../data/models/cart_item_model.dart';
import '../manager/cart_cubit/cart_cubit.dart';
import 'widgets/cart_validation_banner.dart';

class CartViewBody extends StatefulWidget {
  const CartViewBody({super.key});

  @override
  State<CartViewBody> createState() => _CartViewBodyState();
}

class _CartViewBodyState extends State<CartViewBody> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CartCubit>().revalidateCart();
    });
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartCubit, CartState>(
      builder: (context, state) {
        if (state is CartLoading) {
          return const Center(child: CircularProgressIndicator());
        }
        if (state is CartFailure) {
          return Center(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(state.message, textAlign: TextAlign.center),
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => context.read<CartCubit>().loadCart(),
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColor.primaryColor,
                    ),
                    child: const Text('Retry'),
                  ),
                ],
              ),
            ),
          );
        }
        if (state is CartLoaded) {
          final items = state.items;
          final validationNotice = _validationNotice(context, state);

          if (items.isEmpty) {
            return Column(
              children: [
                if (state.isRevalidating) const LinearProgressIndicator(),
                validationNotice,
                const Expanded(
                  child: Center(
                    child: Text(
                      'Your cart is empty',
                      style: AppTextStyles.textStyle20,
                    ),
                  ),
                ),
              ],
            );
          }

          final itemCount = items.fold<int>(0, (sum, item) => sum + item.quantity);
          final subtotal = items.fold<double>(
            0,
            (sum, item) => sum + item.price * item.quantity,
          );

          return Column(
            children: [
              if (state.isRevalidating) const LinearProgressIndicator(),
              validationNotice,
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                  itemCount: items.length + 1,
                  itemBuilder: (context, index) {
                    if (index == items.length) {
                      return _OrderSummaryCard(
                        itemCount: itemCount,
                        subtotal: subtotal,
                      );
                    }
                    return _CartItemCard(
                      item: items[index],
                      availableStock:
                          state.stockByProductId[items[index].id],
                    );
                  },
                ),
              ),
              _CheckoutBar(enabled: state.canPlaceOrder),
            ],
          );
        }
        return const SizedBox.shrink();
      },
    );
  }

  Widget _validationNotice(BuildContext context, CartLoaded state) {
    if (state.validationError != null) {
      return RetryButton(
        message: state.validationError,
        onRetry: () => context.read<CartCubit>().revalidateCart(),
      );
    }

    final pending = state.pendingValidation;
    if (pending != null && pending.anyChanges) {
      return CartValidationBanner(
        result: pending,
        onAcknowledged: () =>
            context.read<CartCubit>().acknowledgeValidation(),
      );
    }

    return const SizedBox.shrink();
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({required this.item, this.availableStock});

  final CartItemModel item;
  final int? availableStock;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 12,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: SizedBox(
              width: 88,
              height: 88,
              child: CachedNetworkImage(
                imageUrl: item.imageUrl,
                fit: BoxFit.cover,
                placeholder: (_, __) =>
                    const Center(child: CircularProgressIndicator(strokeWidth: 2)),
                errorWidget: (_, __, ___) =>
                    Image.asset(AppAssets.book3, fit: BoxFit.cover),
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
                        item.name,
                        style: AppTextStyles.textStyle16.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                    GestureDetector(
                      onTap: () =>
                          context.read<CartCubit>().removeItem(item.id),
                      child: Icon(
                        Icons.close,
                        size: 18,
                        color: AppColor.darkGreyColor,
                      ),
                    ),
                  ],
                ),
                if (item.author.trim().isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    item.author,
                    style: TextStyle(
                      color: AppColor.darkGreyColor,
                      fontSize: 13,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
                const SizedBox(height: 8),
                Text(
                  formatSyp(item.price),
                  style: AppTextStyles.textStyle14.copyWith(
                    fontWeight: FontWeight.bold,
                    color: AppColor.primaryColor,
                  ),
                ),
                const SizedBox(height: 8),
                _QuantityStepper(
                  item: item,
                  availableStock: availableStock,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _QuantityStepper extends StatelessWidget {
  const _QuantityStepper({required this.item, this.availableStock});

  final CartItemModel item;
  final int? availableStock;

  @override
  Widget build(BuildContext context) {
    final limit = availableStock == null ? 20 : availableStock!.clamp(0, 20);
    final atCap = item.quantity >= limit;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            _StepperButton(
              icon: Icons.remove,
              onTap: () =>
                  context.read<CartCubit>().changeQuantity(item.id, -1),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Text('${item.quantity}', style: AppTextStyles.textStyle16),
            ),
            _StepperButton(
              icon: Icons.add,
              onTap: atCap
                  ? null
                  : () =>
                      context.read<CartCubit>().changeQuantity(item.id, 1),
            ),
          ],
        ),
        if (availableStock != null && availableStock! < 20) ...[
          const SizedBox(height: 4),
          Text(
            AppStrings.onlyNLeft(availableStock!),
            style: AppTextStyles.textStyle14.copyWith(
              color: AppColor.darkGreyColor,
            ),
          ),
        ],
      ],
    );
  }
}

class _StepperButton extends StatelessWidget {
  const _StepperButton({required this.icon, this.onTap});

  final IconData icon;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(8),
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: const Color(0xFFF4F4F4),
          borderRadius: BorderRadius.circular(8),
        ),
        child: Icon(
          icon,
          size: 16,
          color: enabled ? AppColor.titleColor : AppColor.lightGreyColor,
        ),
      ),
    );
  }
}

class _OrderSummaryCard extends StatelessWidget {
  const _OrderSummaryCard({
    required this.itemCount,
    required this.subtotal,
  });

  final int itemCount;
  final double subtotal;

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(top: 8, bottom: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: const [
          BoxShadow(
            color: Color(0x14000000),
            blurRadius: 12,
            offset: Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _SummaryRow(label: 'Product', value: '$itemCount'),
          const SizedBox(height: 10),
          _SummaryRow(
            label: 'Subtotal',
            value: formatSyp(subtotal),
          ),
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 12),
            child: Divider(height: 1),
          ),
          _SummaryRow(
            label: 'TOTAL',
            value: formatSyp(subtotal),
            emphasize: true,
          ),
        ],
      ),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  const _SummaryRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    final style = emphasize
        ? AppTextStyles.textStyle16.copyWith(fontWeight: FontWeight.w800)
        : AppTextStyles.textStyle14.copyWith(color: AppColor.darkGreyColor);
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(
          value,
          style: emphasize
              ? AppTextStyles.textStyle16.copyWith(
                  fontWeight: FontWeight.w800,
                  color: AppColor.primaryColor,
                )
              : AppTextStyles.textStyle14.copyWith(
                  fontWeight: FontWeight.w600,
                ),
        ),
      ],
    );
  }
}

class _CheckoutBar extends StatelessWidget {
  const _CheckoutBar({required this.enabled});

  final bool enabled;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
      decoration: const BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black12,
            blurRadius: 8,
            offset: Offset(0, -2),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: SizedBox(
          width: double.infinity,
          child: CustomButton(
            text: 'Checkout',
            backgroundColor: AppColor.primaryColor,
            textColor: Colors.white,
            borderRadius: BorderRadius.circular(16),
            enabled: enabled,
            onPressed: () => context.push(AppRouter.kCheckoutView),
          ),
        ),
      ),
    );
  }
}
