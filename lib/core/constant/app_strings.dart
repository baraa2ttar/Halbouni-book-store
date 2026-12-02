/// Central place for user-facing strings.
///
/// English for now; Arabic/RTL comes later, so keep every user-facing string
/// here instead of hardcoding it. New strings are added incrementally; do not
/// refactor strings that already live elsewhere.
class AppStrings {
  AppStrings._();

  /// Currency suffix appended by `formatSyp`, e.g. "1,250 SYP".
  static const String sypSuffix = 'SYP';

  /// Heading shown above the description on the book details page when the
  /// product has a `book_details` row.
  static const String aboutThisBook = 'About this book';

  /// Heading shown above the description when the product has no book details.
  static const String descriptionHeading = 'Description';

  /// Toggle labels for the collapsible description.
  static const String readMore = 'Read more';
  static const String showLess = 'Show less';

  /// Friendly error shown when a list fails to load, with a Retry button.
  static const String retry = 'Retry';
  static const String friendlyError = 'Something went wrong. Please try again.';

  /// Shown when a category has no books yet.
  static const String noBooksInCategory = 'No books in this category yet';

  /// Stock and add-to-cart labels.
  static const String outOfStock = 'Out of stock';
  static const String addToCart = 'Add to Cart';

  /// Snackbar after a successful add-to-cart. `%s` is replaced by the name.
  static String addedToCart(String name) => '$name added to cart!';

  /// Shown under the quantity stepper when fewer than 20 units are available.
  static String onlyNLeft(int count) => 'Only $count left';

  /// Cart revalidation (fail closed, then review changes before ordering).
  static const String cartValidationFailed =
      'We could not check stock and prices right now. Please try again.';
  static const String cartUpdatedTitle = 'Your cart was updated';
  static const String removedUnavailable = 'Removed (no longer available)';
  static const String priceUpdated = 'Price updated';
  static const String quantityReduced = 'Quantity reduced to available stock';
  static const String reviewedCartChanges = "I've reviewed";

  // Checkout: contact details, delivery fee and totals.
  static const String checkoutTitle = 'Checkout';
  static const String fullNameLabel = 'Full name';
  static const String fullNameHint = 'Your full name';
  static const String phoneLabel = 'Phone number';
  static const String phoneHint = '09XXXXXXXX';
  static const String deliveryAreaLabel = 'Delivery area (optional)';
  static const String deliveryAreaHint = 'e.g. Mezzeh';
  static const String deliveryAddressLabel = 'Delivery address';
  static const String deliveryAddressHint = 'Street, building, floor...';
  static const String deliveryNotesLabel = 'Delivery notes';
  static const String deliveryNotesHint = 'Add delivery notes (optional)';
  static const String fullNameRequired = 'Full name is required';
  static const String fullNameTooLong =
      'Full name must be 100 characters or fewer';
  static const String phoneRequired = 'Phone number is required';
  static const String phoneInvalid =
      'Enter a valid Syrian mobile number (09XXXXXXXX)';
  static const String deliveryAreaTooLong =
      'Delivery area must be 100 characters or fewer';
  static const String deliveryAddressRequired = 'Delivery address is required';
  static const String deliveryAddressTooLong =
      'Delivery address must be 300 characters or fewer';
  static const String placeOrder = 'Place Order';
  static const String placingOrder = 'Placing order...';
  static const String orderSummary = 'Order summary';
  static const String subtotalLabel = 'Subtotal';
  static const String deliveryFeeLabel = 'Delivery fee';
  static const String totalLabel = 'Total';
  static const String free = 'Free';
  static const String calculating = 'Calculating...';
  static const String notAvailable = '—';
  static const String deliveryFeeLoadFailed =
      'We could not load the delivery fee right now. Please try again.';
  static const String paymentCashOnDelivery = 'Payment: cash on delivery';
  static const String itemsTotalLabel = 'Items total';
  static const String orderPlacedTitle = 'Order placed!';
  static const String orderReferenceLabel = 'Reference';
  static const String viewMyOrders = 'View my orders';
  static const String backToHome = 'Back to home';
  static const String signInToOrder = 'Please sign in to place your order.';
  static const String cartClearWarning =
      'Your order was placed, but we could not clear your cart. '
      'Please review it.';

  // Order failure messages (server codes are never shown to customers).
  static const String invalidContact =
      'Please check your name, phone and address';
  static const String emptyCartOrder =
      'Your cart is empty. Please add a book before ordering.';
  static const String invalidItemOrder =
      'One of the items in your cart is no longer valid. Please review your cart.';
  static const String itemFallback = 'This item';
  static String outOfStockOrder(String name, int available) =>
      available <= 0
          ? '$name is out of stock. Your cart was updated — please review it.'
          : 'Only $available of $name left. Your cart was updated — please review it.';
  static String productUnavailableOrder(String name) =>
      '$name is no longer available and was removed from your cart.';

  // My orders.
  static const String myOrders = 'My orders';
  static const String orderDetails = 'Order details';
  static const String noOrdersYet = 'No orders yet';
  static const String orderNotFound = 'Order not found';
  static const String contactInformation = 'Contact information';
  static const String orderNotesLabel = 'Notes';
  static const String nameLabel = 'Name';
  static const String areaLabel = 'Area';
  static const String addressLabel = 'Address';
  static const String phoneDisplayLabel = 'Phone';
  static const String orderDateLabel = 'Placed on';
  static const String orderStatusPending = 'Received';
  static const String orderStatusConfirmed = 'Confirmed';
  static const String orderStatusOutForDelivery = 'Out for delivery';
  static const String orderStatusDelivered = 'Delivered';
  static const String orderStatusCancelled = 'Cancelled';
  static const String orderStatusUnknown = 'Unknown';

  // Account security: password reset and account deletion.
  static const String forgotPassword = 'Forgot password?';
  static const String resetPasswordTitle = 'Reset password';
  static const String resetPasswordIntro =
      'Enter your email and we will send you a code.';
  static const String resetCodeLabel = 'Reset code';
  static const String resetCodeHint = 'Code from your email';
  static const String newPasswordLabel = 'New password';
  static const String confirmNewPasswordLabel = 'Confirm new password';
  static const String sendResetCode = 'Send code';
  static const String resendResetCode = 'Resend code';
  static String resendResetCodeIn(int seconds) =>
      '$resendResetCode ($seconds)';
  static const String resetPasswordAction = 'Reset password';
  static const String continueAction = 'Continue';
  static const String passwordResetCodeSent =
      'If an account exists for this email, we sent a code';
  static const String passwordResetSuccess =
      'Your password has been reset. You are signed in.';
  static const String passwordResetCodeRequired = 'Enter the code from your email';
  static const String passwordResetCodeInvalid = 'Enter the code from your email';
  static const String passwordResetConfirmMismatch =
      'Passwords do not match';
  static const String passwordResetInvalidCode =
      'The code is incorrect or has expired. Please request a new one.';
  static const String passwordResetRateLimit =
      'Too many attempts. Please wait a moment before trying again.';
  static const String passwordResetNetworkError =
      'We could not reach the server. Please try again.';
  static const String passwordFieldName = 'Password';
  static const String passwordsFieldName = 'Passwords';
  static const String emailFieldName = 'Email';

  static const String deleteAccount = 'Delete account';
  static const String deleteAccountDialogTitle = 'Delete account?';
  static const String deleteAccountDialogMessage =
      'Your profile is deleted. Past orders are kept without your personal '
      'details. This cannot be undone.';
  static const String deleteAccountConfirmationHint = 'Type DELETE to confirm';
  static const String deleteAccountConfirmationWord = 'DELETE';
  static const String deleteAccountConfirm = 'Delete my account';
  static const String cancel = 'Cancel';
  static const String accountDeleted = 'Your account was deleted';
  static const String openOrdersDeletionBlocked =
      'You have an order in progress. You can delete your account after it is '
      'delivered or cancelled.';
  static const String adminAccountCannotBeDeleted =
      'This account cannot be deleted from the app.';
  static const String signInToContinue = 'Please sign in to continue.';
}
