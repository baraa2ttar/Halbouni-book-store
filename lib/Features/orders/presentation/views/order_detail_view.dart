import 'package:adv/Features/orders/domain/entities/order_entity.dart';
import 'package:adv/Features/orders/domain/entities/order_item_entity.dart';
import 'package:adv/Features/orders/presentation/manager/order_detail_cubit/order_detail_cubit.dart';
import 'package:adv/Features/orders/presentation/utils/order_formatters.dart';
import 'package:adv/Features/orders/presentation/widgets/order_status_chip.dart';
import 'package:adv/core/exports/ui_exports.dart';
import 'package:adv/core/utils/currency_formatter.dart';
import 'package:adv/core/widgets/retry_button.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

class OrderDetailView extends StatelessWidget {
  const OrderDetailView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      appBar: AppBar(
        title: const Text(AppStrings.orderDetails),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: AppColor.titleColor,
        elevation: 0,
      ),
      body: BlocBuilder<OrderDetailCubit, OrderDetailState>(
        builder: (context, state) {
          if (state is OrderDetailInitial || state is OrderDetailLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is OrderDetailFailure) {
            return Center(
              child: RetryButton(
                message: state.message,
                onRetry: () => context.read<OrderDetailCubit>().retry(),
              ),
            );
          }
          if (state is OrderDetailLoaded) {
            return RefreshIndicator(
              onRefresh: () => context.read<OrderDetailCubit>().refresh(),
              child: _DetailBody(order: state.order),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

class _DetailBody extends StatelessWidget {
  const _DetailBody({required this.order});

  final OrderEntity order;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${AppStrings.orderReferenceLabel}: ${order.reference}',
                        style: AppTextStyles.textStyle18.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                    OrderStatusChip(status: order.status),
                  ],
                ),
                const SizedBox(height: 8),
                Text(
                  '${AppStrings.orderDateLabel}: '
                  '${formatOrderDate(order.createdAt)}',
                  style: AppTextStyles.textStyle14.copyWith(
                    color: AppColor.darkGreyColor,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.contactInformation,
                  style: AppTextStyles.textStyle16.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                if (order.customerName != null)
                  _InfoRow(
                    label: AppStrings.nameLabel,
                    value: order.customerName!,
                  ),
                if (order.customerPhone != null)
                  _InfoRow(
                    label: AppStrings.phoneDisplayLabel,
                    value: order.customerPhone!,
                  ),
                if (order.deliveryArea != null)
                  _InfoRow(
                    label: AppStrings.areaLabel,
                    value: order.deliveryArea!,
                  ),
                if (order.deliveryAddress != null)
                  _InfoRow(
                    label: AppStrings.addressLabel,
                    value: order.deliveryAddress!,
                  ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          _SectionCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  AppStrings.orderSummary,
                  style: AppTextStyles.textStyle16.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                ...order.items.map((item) => _ItemRow(item: item)),
                const Padding(
                  padding: EdgeInsetsDirectional.symmetric(vertical: 10),
                  child: Divider(height: 1),
                ),
                _AmountRow(
                  label: AppStrings.subtotalLabel,
                  value: formatSyp(order.itemsTotal),
                ),
                const SizedBox(height: 8),
                _AmountRow(
                  label: AppStrings.deliveryFeeLabel,
                  value:
                      order.deliveryFee == 0
                          ? AppStrings.free
                          : formatSyp(order.deliveryFee),
                ),
                const SizedBox(height: 8),
                _AmountRow(
                  label: AppStrings.totalLabel,
                  value: formatSyp(order.total),
                  emphasize: true,
                ),
              ],
            ),
          ),
          if (order.notes != null) ...[
            const SizedBox(height: 12),
            _SectionCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    AppStrings.orderNotesLabel,
                    style: AppTextStyles.textStyle16.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(order.notes!),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          _SectionCard(
            child: Row(
              children: [
                Icon(Icons.payments_outlined, color: AppColor.primaryColor),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    AppStrings.paymentCashOnDelivery,
                    style: AppTextStyles.textStyle16.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  const _ItemRow({required this.item});

  final OrderItemEntity item;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.productName.isEmpty
                      ? AppStrings.itemFallback
                      : item.productName,
                  style: AppTextStyles.textStyle16,
                ),
                const SizedBox(height: 2),
                Text(
                  '${item.quantity} × ${formatSyp(item.price)}',
                  style: AppTextStyles.textStyle14.copyWith(
                    color: AppColor.darkGreyColor,
                  ),
                ),
              ],
            ),
          ),
          Text(
            formatSyp(item.lineTotal),
            style: AppTextStyles.textStyle16.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.value,
    this.emphasize = false,
  });

  final String label;
  final String value;
  final bool emphasize;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(
          label,
          style:
              emphasize
                  ? AppTextStyles.textStyle16.copyWith(
                    fontWeight: FontWeight.w800,
                  )
                  : AppTextStyles.textStyle14.copyWith(
                    color: AppColor.darkGreyColor,
                  ),
        ),
        Text(
          value,
          style:
              emphasize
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

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 80,
            child: Text(
              label,
              style: AppTextStyles.textStyle14.copyWith(
                color: AppColor.darkGreyColor,
              ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsetsDirectional.all(16),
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
      child: child,
    );
  }
}
