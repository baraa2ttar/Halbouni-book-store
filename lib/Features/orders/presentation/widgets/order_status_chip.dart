import 'package:adv/core/constant/app_strings.dart';
import 'package:flutter/material.dart';

/// The single place that maps server status values to labels and colours.
class OrderStatusChip extends StatelessWidget {
  const OrderStatusChip({super.key, required this.status});

  final String status;

  @override
  Widget build(BuildContext context) {
    final style = OrderStatusStyle.forStatus(status);
    return Container(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: 10,
        vertical: 5,
      ),
      decoration: BoxDecoration(
        color: style.color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        style.label,
        style: TextStyle(
          color: style.color,
          fontSize: 12,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }
}

class OrderStatusStyle {
  const OrderStatusStyle(this.label, this.color);

  final String label;
  final Color color;

  static OrderStatusStyle forStatus(String status) {
    switch (status.trim().toLowerCase()) {
      case 'pending':
        return const OrderStatusStyle(
          AppStrings.orderStatusPending,
          Color(0xFFF79201),
        );
      case 'confirmed':
        return const OrderStatusStyle(
          AppStrings.orderStatusConfirmed,
          Color(0xFF2753F3),
        );
      case 'out_for_delivery':
        return const OrderStatusStyle(
          AppStrings.orderStatusOutForDelivery,
          Color(0xFF7B61FF),
        );
      case 'delivered':
        return const OrderStatusStyle(
          AppStrings.orderStatusDelivered,
          Color(0xFF0EBE7E),
        );
      case 'cancelled':
        return const OrderStatusStyle(
          AppStrings.orderStatusCancelled,
          Color(0xFFEB5757),
        );
      default:
        return const OrderStatusStyle(
          AppStrings.orderStatusUnknown,
          Color(0xFF677294),
        );
    }
  }
}
