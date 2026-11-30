/// First 8 characters of an order id, uppercase. Used everywhere a short
/// customer-facing reference is shown.
String shortOrderReference(String id) {
  final trimmed = id.trim();
  if (trimmed.isEmpty) return '';
  final short = trimmed.length <= 8 ? trimmed : trimmed.substring(0, 8);
  return short.toUpperCase();
}

/// Plain date/time formatting (no intl package in this project).
String formatOrderDate(DateTime date) {
  const months = [
    'Jan',
    'Feb',
    'Mar',
    'Apr',
    'May',
    'Jun',
    'Jul',
    'Aug',
    'Sep',
    'Oct',
    'Nov',
    'Dec',
  ];
  final local = date.toLocal();
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '${local.day} ${months[local.month - 1]} ${local.year}, $hour:$minute';
}
