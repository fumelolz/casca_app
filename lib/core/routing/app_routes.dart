abstract final class AppRoutes {
  static const splash = '/splash';
  static const login = '/login';
  static const forgotPassword = '/forgot-password';
  static const setPassword = '/set-password';
  static const register = '/register';
  static const home = '/home';
  static const pos = '/pos';
  static const businesses = '/businesses';
  static const preferences = '/preferences';
  static const products = '/products';
  static const productNew = '/products/new';
  static const comboNew = '/products/combos/new';
  static const comboEdit = '/products/combos/:comboId/edit';
  static const productEdit = '/products/:productId/edit';
  static const productDetail = '/products/:productId';
  static const productCategories = '/categories';
  static const modifierGroups = '/modifier-groups';
  static const modifierGroupNew = '/modifier-groups/new';
  static const modifierGroupEdit = '/modifier-groups/:groupId/edit';
  static const stores = '/stores';
  static const inventoryCounts = '/inventory-counts';
  static const inventoryCountDetail = '/inventory-counts/:countId';
  static const inventoryCountSettings = '/inventory-count-settings';
  static const appearance = '/appearance';
  static const customers = '/customers';
  static const referrers = '/referrers';
  static const referrerDetail = '/referrers/:referrerId';
  static const employees = '/employees';
  static const employeeDetail = '/employees/:employeeId';
  static const roles = '/roles';
  static const roleNew = '/roles/new';
  static const roleDetail = '/roles/:roleId';
  static const roleCopyParameter = 'copiarDe';
  static const printers = '/printers';
  static const printerTabParameter = 'tipo';
  static const labelPrinters = '$printers?$printerTabParameter=etiquetas';
  static const cashRegisters = '/cash-register/registers';
  static const cashSettings = '/cash-settings';

  static const quotes = '/quotes';
  static const quoteNew = '/quotes/new';
  static const quoteDetail = '/quotes/:quoteId';
  static const quoteEdit = '/quotes/:quoteId/edit';
  static const quoteCopyParameter = 'copiarDe';

  static const sales = '/sales';
  static const saleDetail = '/sales/:saleId';
  static const saleShiftParameter = 'turno';
  static const saleReferrerParameter = 'referidor';

  static const priceLists = '/price-lists';
  static const priceListDetail = '/price-lists/:priceListId';

  static const currentShift = '/cash-register/current-shift';

  static const shiftHistory = '/cash-register/shift-history';
  static const shiftDetail = '/cash-register/shift-history/:shiftId';

  static const guestRoutes = {login, forgotPassword, setPassword, register};

  static String shiftDetailFor(String shiftId) => '$shiftHistory/$shiftId';

  static String saleDetailFor(
    String saleId, {
    String? shiftId,
    String? referrerId,
  }) {
    final origin = {
      saleShiftParameter: ?shiftId,
      saleReferrerParameter: ?referrerId,
    };
    return Uri(
      path: '$sales/$saleId',
      queryParameters: origin.isEmpty ? null : origin,
    ).toString();
  }

  static String inventoryCountFor(String countId) {
    return '$inventoryCounts/$countId';
  }

  static String quoteFor(String quoteId) => '$quotes/$quoteId';

  static String quoteEditFor(String quoteId) => '$quotes/$quoteId/edit';

  static String quoteCopyOf(String quoteId) {
    return '$quoteNew?$quoteCopyParameter=$quoteId';
  }

  static String referrerFor(String referrerId) => '$referrers/$referrerId';

  static String employeeFor(String employeeId) => '$employees/$employeeId';

  static String roleFor(String roleId) => '$roles/$roleId';

  static String roleCopyOf(String roleId) {
    return '$roleNew?$roleCopyParameter=$roleId';
  }

  static String priceListFor(String priceListId) => '$priceLists/$priceListId';

  static String productEditFor(String productId) => '/products/$productId/edit';

  static String comboEditFor(String comboId) =>
      '/products/combos/$comboId/edit';

  static String modifierGroupEditFor(String groupId) =>
      '$modifierGroups/$groupId/edit';

  static String productDetailFor(String productId) => '$products/$productId';

  static bool isFormRoute(String location) {
    return location == productNew ||
        location == comboNew ||
        RegExp(r'^/products/combos/[^/]+/edit$').hasMatch(location) ||
        location == modifierGroupNew ||
        RegExp(r'^/modifier-groups/[^/]+/edit$').hasMatch(location) ||
        location == quoteNew ||
        RegExp(r'^/quotes/[^/]+/edit$').hasMatch(location) ||
        RegExp(r'^/products/[^/]+/edit$').hasMatch(location) ||
        RegExp(r'^/price-lists/[^/]+$').hasMatch(location) ||
        RegExp(r'^/roles/[^/]+$').hasMatch(location);
  }

  static String setPasswordFor({required String email}) {
    return Uri(
      path: setPassword,
      queryParameters: {'email': email, 'recovery': '1'},
    ).toString();
  }
}
