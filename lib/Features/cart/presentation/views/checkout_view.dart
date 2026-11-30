import 'dart:async';

import 'package:adv/Features/cart/data/models/cart_item_model.dart';
import 'package:adv/Features/cart/presentation/manager/cart_cubit/cart_cubit.dart';
import 'package:adv/Features/cart/presentation/views/widgets/cart_validation_banner.dart';
import 'package:adv/Features/orders/domain/entities/order_entity.dart';
import 'package:adv/Features/orders/domain/errors/order_failure.dart';
import 'package:adv/Features/orders/presentation/manager/checkout_cubit/checkout_cubit.dart';
import 'package:adv/Features/orders/presentation/widgets/order_status_chip.dart';
import 'package:adv/Features/profile/domain/entities/profile_entity.dart';
import 'package:adv/core/exports/ui_exports.dart';
import 'package:adv/core/routing/app_router.dart';
import 'package:adv/core/utils/currency_formatter.dart';
import 'package:adv/core/utils/syrian_phone.dart';
import 'package:adv/core/widgets/custom_button.dart';
import 'package:adv/core/widgets/retry_button.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class CheckoutView extends StatefulWidget {
  const CheckoutView({super.key});

  @override
  State<CheckoutView> createState() => _CheckoutViewState();
}

class _CheckoutViewState extends State<CheckoutView> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _phoneController = TextEditingController();
  final _deliveryAreaController = TextEditingController();
  final _deliveryAddressController = TextEditingController();
  final _notesController = TextEditingController();
  final _notesFocusNode = FocusNode();

  StreamSubscription<AuthState>? _authSubscription;
  bool _formValid = false;
  bool _profilePrefilled = false;
  bool _showingSuccess = false;
  String? _contactError;

  @override
  void initState() {
    super.initState();
    _fullNameController.addListener(_onFieldChanged);
    _phoneController.addListener(_onFieldChanged);
    _deliveryAreaController.addListener(_onFieldChanged);
    _deliveryAddressController.addListener(_onFieldChanged);

    // Session can change while this screen is open (e.g. sign-in redirect
    // returns here) — reload the protected fee/profile and rebuild.
    _authSubscription = Supabase.instance.client.auth.onAuthStateChange.listen((
      data,
    ) {
      if (!mounted) return;
      if (data.event == AuthChangeEvent.signedIn) {
        context.read<CheckoutCubit>().initialize();
      }
      setState(() {});
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      context.read<CartCubit>().revalidateCart();
      context.read<CheckoutCubit>().initialize();
    });
  }

  @override
  void dispose() {
    _authSubscription?.cancel();
    _fullNameController.dispose();
    _phoneController.dispose();
    _deliveryAreaController.dispose();
    _deliveryAddressController.dispose();
    _notesController.dispose();
    _notesFocusNode.dispose();
    super.dispose();
  }

  void _onFieldChanged() {
    final valid = _isFormValid();
    final hadContactError = _contactError != null;
    if (hadContactError) _contactError = null;
    if ((valid != _formValid || hadContactError) && mounted) {
      setState(() => _formValid = valid);
    }
  }

  bool _isFormValid() {
    final name = _fullNameController.text.trim();
    final address = _deliveryAddressController.text.trim();
    final area = _deliveryAreaController.text.trim();
    return name.isNotEmpty &&
        name.length <= 100 &&
        normalizeSyrianPhone(_phoneController.text) != null &&
        area.length <= 100 &&
        address.isNotEmpty &&
        address.length <= 300;
  }

  void _prefillFromProfile(ProfileEntity profile) {
    if (_profilePrefilled) return;
    _profilePrefilled = true;
    _setIfEmpty(_fullNameController, profile.fullName);
    _setIfEmpty(_phoneController, profile.phone);
    _setIfEmpty(_deliveryAreaController, profile.deliveryArea);
    _setIfEmpty(_deliveryAddressController, profile.address);
    if (mounted) setState(() {});
  }

  void _setIfEmpty(TextEditingController controller, String? value) {
    if (value == null || value.trim().isEmpty) return;
    if (controller.text.trim().isNotEmpty) return;
    controller.text = value;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF7F7F7),
      appBar: AppBar(
        title: const Text(AppStrings.checkoutTitle),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: AppColor.titleColor,
        elevation: 0,
      ),
      body: BlocConsumer<CheckoutCubit, CheckoutState>(
        listener: _handleCheckoutState,
        builder: (context, checkoutState) {
          final session = Supabase.instance.client.auth.currentSession;
          if (session == null) return _buildSignInRequired(context);

          return BlocBuilder<CartCubit, CartState>(
            builder: (context, cartState) {
              if (cartState is CartInitial || cartState is CartLoading) {
                return const Center(child: CircularProgressIndicator());
              }
              if (cartState is CartFailure) {
                return Center(
                  child: RetryButton(
                    message: cartState.message,
                    onRetry: () => context.read<CartCubit>().loadCart(),
                  ),
                );
              }
              if (cartState is! CartLoaded) {
                return const SizedBox.shrink();
              }
              if (cartState.items.isEmpty) {
                return _buildEmptyCart(context);
              }
              return _buildCheckoutForm(context, cartState, checkoutState);
            },
          );
        },
      ),
    );
  }

  void _handleCheckoutState(BuildContext context, CheckoutState state) {
    final profile = state.profile;
    if (profile != null) _prefillFromProfile(profile);

    if (state is CheckoutSuccess) {
      if (_showingSuccess) return;
      _showingSuccess = true;
      context.read<CartCubit>().loadCart();
      _showSuccessDialog(
        context,
        state.order,
        warning: state.warning,
      ).whenComplete(() => _showingSuccess = false);
      return;
    }

    if (state is CheckoutFailure) {
      final cartState = context.read<CartCubit>().state;
      final items =
          cartState is CartLoaded ? cartState.items : const <CartItemModel>[];
      _handleOrderFailure(context, state.failure, items);
    }
  }

  void _handleOrderFailure(
    BuildContext context,
    OrderFailure failure,
    List<CartItemModel> items,
  ) {
    switch (failure.code) {
      case OrderFailure.outOfStock:
        final item = _findItem(items, failure.productId);
        final name = item?.name ?? AppStrings.itemFallback;
        context.read<CartCubit>().revalidateCart();
        _showSnackBar(
          context,
          AppStrings.outOfStockOrder(name, failure.available ?? 0),
        );
        return;
      case OrderFailure.productUnavailable:
        final item = _findItem(items, failure.productId);
        final name = item?.name ?? AppStrings.itemFallback;
        context.read<CartCubit>().revalidateCart();
        _showSnackBar(context, AppStrings.productUnavailableOrder(name));
        return;
      case OrderFailure.invalidContact:
        if (mounted) setState(() => _contactError = AppStrings.invalidContact);
        return;
      case OrderFailure.notAuthenticated:
        final redirect = Uri.encodeComponent(AppRouter.kCheckoutView);
        context.push('${AppRouter.kAuthSignIn}?redirect=$redirect');
        return;
      default:
        _showSnackBar(
          context,
          AppStrings.friendlyError,
          onRetry: () => _submitOrder(context),
        );
    }
  }

  CartItemModel? _findItem(List<CartItemModel> items, String? productId) {
    if (productId == null) return null;
    for (final item in items) {
      if (item.id == productId) return item;
    }
    return null;
  }

  void _showSnackBar(
    BuildContext context,
    String message, {
    VoidCallback? onRetry,
  }) {
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        action:
            onRetry == null
                ? null
                : SnackBarAction(label: AppStrings.retry, onPressed: onRetry),
      ),
    );
  }

  Widget _buildCheckoutForm(
    BuildContext context,
    CartLoaded cartState,
    CheckoutState checkoutState,
  ) {
    final items = cartState.items;
    final isSubmitting = checkoutState is CheckoutSubmitting;
    final fee = _feeFor(checkoutState);
    final feeError =
        checkoutState is CheckoutFeeFailure ? checkoutState.message : null;
    final feeLoading =
        checkoutState is CheckoutInitial || checkoutState is CheckoutLoading;
    final subtotal = items.fold<double>(
      0,
      (sum, item) => sum + item.price * item.quantity,
    );
    final canPlaceOrder =
        cartState.canPlaceOrder &&
        _formValid &&
        fee != null &&
        feeError == null &&
        !isSubmitting;

    return Column(
      children: [
        if (cartState.isRevalidating) const LinearProgressIndicator(),
        _validationNotice(context, cartState),
        Expanded(
          child: SingleChildScrollView(
            padding: const EdgeInsetsDirectional.fromSTEB(16, 16, 16, 8),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildContactCard(isSubmitting),
                const SizedBox(height: 12),
                _buildNotesCard(isSubmitting),
                const SizedBox(height: 12),
                _SectionCard(
                  child: Row(
                    children: [
                      Icon(
                        Icons.payments_outlined,
                        color: AppColor.primaryColor,
                      ),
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
                      const SizedBox(height: 12),
                      ...items.map((item) => _OrderLineItem(item: item)),
                      const Padding(
                        padding: EdgeInsetsDirectional.symmetric(vertical: 8),
                        child: Divider(height: 1),
                      ),
                      _AmountRow(
                        label: AppStrings.subtotalLabel,
                        value: formatSyp(subtotal),
                      ),
                      const SizedBox(height: 8),
                      _AmountRow(
                        label: AppStrings.deliveryFeeLabel,
                        value:
                            fee != null
                                ? (fee == 0 ? AppStrings.free : formatSyp(fee))
                                : (feeLoading
                                    ? AppStrings.calculating
                                    : AppStrings.notAvailable),
                      ),
                      if (fee != null) ...[
                        const SizedBox(height: 8),
                        _AmountRow(
                          label: AppStrings.totalLabel,
                          // Display-only mirror of the server's items + fee.
                          value: formatSyp(subtotal + fee),
                          emphasize: true,
                        ),
                      ],
                    ],
                  ),
                ),
                if (feeError != null)
                  RetryButton(
                    message: feeError,
                    onRetry:
                        () => context.read<CheckoutCubit>().loadDeliveryFee(),
                  ),
              ],
            ),
          ),
        ),
        Container(
          padding: const EdgeInsetsDirectional.all(16),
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
                text:
                    isSubmitting
                        ? AppStrings.placingOrder
                        : AppStrings.placeOrder,
                backgroundColor: AppColor.primaryColor,
                textColor: Colors.white,
                borderRadius: BorderRadius.circular(16),
                enabled: canPlaceOrder,
                onPressed: isSubmitting ? null : () => _submitOrder(context),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildContactCard(bool isSubmitting) {
    return _SectionCard(
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              AppStrings.contactInformation,
              style: AppTextStyles.textStyle16.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (_contactError != null) ...[
              const SizedBox(height: 8),
              Text(
                _contactError!,
                style: AppTextStyles.textStyle14.copyWith(
                  color: AppColor.redColor,
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _fullNameController,
              enabled: !isSubmitting,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              maxLength: 100,
              decoration: _fieldDecoration(
                label: AppStrings.fullNameLabel,
                hint: AppStrings.fullNameHint,
              ),
              validator: _validateFullName,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _phoneController,
              enabled: !isSubmitting,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              decoration: _fieldDecoration(
                label: AppStrings.phoneLabel,
                hint: AppStrings.phoneHint,
              ),
              validator: _validatePhone,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _deliveryAreaController,
              enabled: !isSubmitting,
              textCapitalization: TextCapitalization.words,
              textInputAction: TextInputAction.next,
              maxLength: 100,
              decoration: _fieldDecoration(
                label: AppStrings.deliveryAreaLabel,
                hint: AppStrings.deliveryAreaHint,
              ),
              validator: _validateDeliveryArea,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _deliveryAddressController,
              enabled: !isSubmitting,
              textCapitalization: TextCapitalization.sentences,
              textInputAction: TextInputAction.next,
              maxLength: 300,
              maxLines: 2,
              decoration: _fieldDecoration(
                label: AppStrings.deliveryAddressLabel,
                hint: AppStrings.deliveryAddressHint,
              ),
              validator: _validateDeliveryAddress,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNotesCard(bool isSubmitting) {
    return _SectionCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.notes_outlined, color: AppColor.primaryColor),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  AppStrings.deliveryNotesLabel,
                  style: AppTextStyles.textStyle16.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              IconButton(
                tooltip: AppStrings.deliveryNotesLabel,
                onPressed:
                    isSubmitting ? null : () => _notesFocusNode.requestFocus(),
                icon: Icon(Icons.edit_outlined, color: AppColor.darkGreyColor),
              ),
            ],
          ),
          TextField(
            controller: _notesController,
            focusNode: _notesFocusNode,
            enabled: !isSubmitting,
            maxLines: 3,
            decoration: _fieldDecoration(
              label: '',
              hint: AppStrings.deliveryNotesHint,
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _fieldDecoration({
    required String label,
    required String hint,
  }) {
    return InputDecoration(
      labelText: label.isEmpty ? null : label,
      hintText: hint,
      counterText: '',
      filled: true,
      fillColor: const Color(0xFFF7F7F7),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide.none,
      ),
    );
  }

  String? _validateFullName(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return AppStrings.fullNameRequired;
    if (text.length > 100) return AppStrings.fullNameTooLong;
    return null;
  }

  String? _validatePhone(String? value) {
    if ((value ?? '').trim().isEmpty) return AppStrings.phoneRequired;
    if (normalizeSyrianPhone(value!) == null) return AppStrings.phoneInvalid;
    return null;
  }

  String? _validateDeliveryArea(String? value) {
    final text = value?.trim() ?? '';
    if (text.length > 100) return AppStrings.deliveryAreaTooLong;
    return null;
  }

  String? _validateDeliveryAddress(String? value) {
    final text = value?.trim() ?? '';
    if (text.isEmpty) return AppStrings.deliveryAddressRequired;
    if (text.length > 300) return AppStrings.deliveryAddressTooLong;
    return null;
  }

  int? _feeFor(CheckoutState state) {
    if (state is CheckoutReady) return state.deliveryFee;
    if (state is CheckoutSubmitting) return state.deliveryFee;
    if (state is CheckoutFailure) return state.deliveryFee;
    return null;
  }

  void _submitOrder(BuildContext context) {
    if (!_formKey.currentState!.validate()) {
      if (_formValid && mounted) setState(() => _formValid = false);
      return;
    }
    final cartState = context.read<CartCubit>().state;
    final items =
        cartState is CartLoaded ? cartState.items : const <CartItemModel>[];
    context.read<CheckoutCubit>().placeOrder(
      items: items,
      fullName: _fullNameController.text,
      phone: _phoneController.text,
      deliveryArea: _deliveryAreaController.text,
      deliveryAddress: _deliveryAddressController.text,
      notes: _notesController.text,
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
        onAcknowledged: () => context.read<CartCubit>().acknowledgeValidation(),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildEmptyCart(BuildContext context) {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Text('Your cart is empty'),
          const SizedBox(height: 16),
          FilledButton(
            onPressed: () => context.go(AppRouter.kHomeView),
            style: FilledButton.styleFrom(
              backgroundColor: AppColor.primaryColor,
            ),
            child: const Text('Browse books'),
          ),
        ],
      ),
    );
  }

  Widget _buildSignInRequired(BuildContext context) {
    final redirect = Uri.encodeComponent(AppRouter.kCheckoutView);
    return Center(
      child: Padding(
        padding: EdgeInsetsDirectional.all(context.horizontalPadding),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.lock_outline, size: 64, color: AppColor.greyColor),
            const SizedBox(height: 16),
            const Text(
              'Sign in to complete your order',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton(
              onPressed:
                  () => context.push(
                    '${AppRouter.kAuthSignIn}?redirect=$redirect',
                  ),
              style: FilledButton.styleFrom(
                backgroundColor: AppColor.primaryColor,
                foregroundColor: Colors.white,
              ),
              child: const Text('Sign in'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showSuccessDialog(
    BuildContext context,
    OrderEntity order, {
    String? warning,
  }) {
    return showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text(AppStrings.orderPlacedTitle),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        '${AppStrings.orderReferenceLabel}: ${order.reference}',
                        style: AppTextStyles.textStyle16.copyWith(
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    OrderStatusChip(status: order.status),
                  ],
                ),
                const SizedBox(height: 16),
                _AmountRow(
                  label: AppStrings.itemsTotalLabel,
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
                const SizedBox(height: 16),
                Text(AppStrings.paymentCashOnDelivery),
                if (warning != null) ...[
                  const SizedBox(height: 8),
                  Text(
                    warning,
                    style: AppTextStyles.textStyle14.copyWith(
                      color: AppColor.darkGreyColor,
                    ),
                  ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.go(AppRouter.kHomeView);
              },
              child: const Text(AppStrings.backToHome),
            ),
            FilledButton(
              onPressed: () {
                Navigator.of(dialogContext).pop();
                context.go(AppRouter.kOrdersView);
              },
              child: const Text(AppStrings.viewMyOrders),
            ),
          ],
        );
      },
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

class _OrderLineItem extends StatelessWidget {
  const _OrderLineItem({required this.item});

  final CartItemModel item;

  @override
  Widget build(BuildContext context) {
    final lineTotal = item.price * item.quantity;
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(vertical: 8),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.name,
                  style: AppTextStyles.textStyle16,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                Text(
                  'Qty: ${item.quantity} × ${formatSyp(item.price)}',
                  style: TextStyle(
                    color: AppColor.darkGreyColor,
                    fontSize: context.fs(13),
                  ),
                ),
              ],
            ),
          ),
          Text(
            formatSyp(lineTotal),
            style: AppTextStyles.textStyle16.copyWith(
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}
