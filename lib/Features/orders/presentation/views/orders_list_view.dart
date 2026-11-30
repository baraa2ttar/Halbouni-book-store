import 'package:adv/Features/orders/domain/entities/order_entity.dart';
import 'package:adv/Features/orders/presentation/manager/orders_list_cubit/orders_list_cubit.dart';
import 'package:adv/Features/orders/presentation/utils/order_formatters.dart';
import 'package:adv/Features/orders/presentation/widgets/order_status_chip.dart';
import 'package:adv/core/exports/ui_exports.dart';
import 'package:adv/core/routing/app_router.dart';
import 'package:adv/core/utils/currency_formatter.dart';
import 'package:adv/core/widgets/retry_button.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

class OrdersListView extends StatelessWidget {
  const OrdersListView({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      appBar: AppBar(
        title: const Text(AppStrings.myOrders),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: AppColor.titleColor,
        elevation: 0,
      ),
      body: BlocBuilder<OrdersListCubit, OrdersListState>(
        builder: (context, state) {
          if (state is OrdersListInitial || state is OrdersListLoading) {
            return const Center(child: CircularProgressIndicator());
          }
          if (state is OrdersListFailure) {
            return Center(
              child: RetryButton(
                message: state.message,
                onRetry: () => context.read<OrdersListCubit>().loadOrders(),
              ),
            );
          }
          if (state is OrdersListEmpty) {
            return RefreshIndicator(
              onRefresh: () => context.read<OrdersListCubit>().refresh(),
              child: ListView(
                physics: const AlwaysScrollableScrollPhysics(),
                children: [
                  SizedBox(height: MediaQuery.sizeOf(context).height * 0.3),
                  Center(
                    child: Text(
                      AppStrings.noOrdersYet,
                      style: AppTextStyles.textStyle16.copyWith(
                        color: AppColor.darkGreyColor,
                      ),
                    ),
                  ),
                ],
              ),
            );
          }
          if (state is OrdersListLoaded) {
            return RefreshIndicator(
              onRefresh: () => context.read<OrdersListCubit>().refresh(),
              child: ListView.separated(
                physics: const AlwaysScrollableScrollPhysics(),
                padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 24),
                itemCount: state.orders.length,
                separatorBuilder: (_, __) => const SizedBox(height: 12),
                itemBuilder:
                    (context, index) => _OrderCard(order: state.orders[index]),
              ),
            );
          }
          return const SizedBox.shrink();
        },
      ),
    );
  }
}

class _OrderCard extends StatelessWidget {
  const _OrderCard({required this.order});

  final OrderEntity order;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => context.push(AppRouter.orderDetailPath(order.id)),
        child: Padding(
          padding: const EdgeInsetsDirectional.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '${AppStrings.orderReferenceLabel}: '
                      '${shortOrderReference(order.id)}',
                      style: AppTextStyles.textStyle16.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                  OrderStatusChip(status: order.status),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                formatOrderDate(order.createdAt),
                style: AppTextStyles.textStyle14.copyWith(
                  color: AppColor.darkGreyColor,
                ),
              ),
              const SizedBox(height: 12),
              Align(
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  formatSyp(order.total),
                  style: AppTextStyles.textStyle16.copyWith(
                    fontWeight: FontWeight.w800,
                    color: AppColor.primaryColor,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
