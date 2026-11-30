import 'package:adv/Features/cart/data/models/cart_item_model.dart';
import 'package:adv/Features/cart/domain/repos/cart_repo.dart';
import 'package:adv/Features/orders/domain/entities/order_entity.dart';
import 'package:adv/Features/orders/domain/errors/order_failure.dart';
import 'package:adv/Features/orders/domain/repos/orders_repo.dart';
import 'package:adv/Features/profile/domain/entities/profile_entity.dart';
import 'package:adv/Features/profile/domain/repos/profile_repo.dart';
import 'package:adv/core/constant/app_strings.dart';
import 'package:adv/core/utils/syrian_phone.dart';
import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

part 'checkout_state.dart';

class CheckoutCubit extends Cubit<CheckoutState> {
  CheckoutCubit(this._ordersRepo, this._cartRepo, this._profileRepo)
    : super(const CheckoutInitial());

  final OrdersRepo _ordersRepo;
  final CartRepo _cartRepo;
  final ProfileRepo _profileRepo;

  bool _submitting = false;
  int? _deliveryFee;
  ProfileEntity? _profile;

  int? get deliveryFee => _deliveryFee;

  /// Loads the contact profile (once) and the delivery fee.
  Future<void> initialize() async {
    emit(CheckoutLoading(profile: _profile));
    await _loadProfileOnce();
    await loadDeliveryFee();
  }

  Future<void> loadDeliveryFee() async {
    emit(CheckoutLoading(profile: _profile));
    final result = await _ordersRepo.getDeliveryFee();
    result.fold(
      (failure) {
        _deliveryFee = null;
        emit(
          CheckoutFeeFailure(
            AppStrings.deliveryFeeLoadFailed,
            profile: _profile,
          ),
        );
      },
      (fee) {
        _deliveryFee = fee;
        emit(CheckoutReady(deliveryFee: fee, profile: _profile));
      },
    );
  }

  Future<void> _loadProfileOnce() async {
    if (_profile != null) return;
    final result = await _profileRepo.fetchProfile();
    result.fold((_) {
      // A missing/failed profile must not block checkout; leave the form
      // empty and allow a later initialize() (e.g. after sign-in) to retry.
    }, (profile) => _profile = profile);
  }

  Future<void> placeOrder({
    required List<CartItemModel> items,
    required String fullName,
    required String phone,
    String? deliveryArea,
    String? deliveryAddress,
    String? notes,
  }) async {
    if (_submitting) return;
    final fee = _deliveryFee;
    if (fee == null) return;

    final name = fullName.trim();
    final area = (deliveryArea ?? '').trim();
    final address = (deliveryAddress ?? '').trim();
    final normalizedPhone = normalizeSyrianPhone(phone);
    if (normalizedPhone == null ||
        name.isEmpty ||
        name.length > 100 ||
        area.length > 100 ||
        address.isEmpty ||
        address.length > 300) {
      emit(
        CheckoutFailure(
          OrderFailure(OrderFailure.invalidContact),
          deliveryFee: fee,
          profile: _profile,
        ),
      );
      return;
    }

    _submitting = true;
    emit(CheckoutSubmitting(deliveryFee: fee, profile: _profile));

    try {
      final result = await _ordersRepo.createOrder(
        items: items,
        customerName: name,
        customerPhone: normalizedPhone,
        deliveryArea: _nullIfEmpty(area),
        deliveryAddress: address,
        notes: _nullIfEmpty(notes),
      );
      await result.fold(
        (failure) async {
          final orderFailure =
              failure is OrderFailure
                  ? failure
                  : OrderFailure.fromMessage(failure.message);
          emit(
            CheckoutFailure(orderFailure, deliveryFee: fee, profile: _profile),
          );
        },
        (order) async {
          // The order already succeeded. Saving contact details is best-effort
          // and must never turn a successful order into a failure.
          await _profileRepo.saveContact(
            fullName: name,
            phone: normalizedPhone,
            deliveryArea: _nullIfEmpty(area),
            address: address,
          );

          final clearResult = await _cartRepo.clearCart();
          final warning = clearResult.fold(
            (failure) => AppStrings.cartClearWarning,
            (_) => null,
          );
          emit(CheckoutSuccess(order, warning: warning, profile: _profile));
        },
      );
    } finally {
      _submitting = false;
    }
  }

  static String? _nullIfEmpty(String? value) {
    final trimmed = value?.trim() ?? '';
    return trimmed.isEmpty ? null : trimmed;
  }
}
