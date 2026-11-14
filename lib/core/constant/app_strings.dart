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
}
