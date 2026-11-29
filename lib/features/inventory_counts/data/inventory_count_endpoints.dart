abstract final class InventoryCountEndpoints {
  static const String counts = '/api/v1/inventory-counts';
  static const String approvalThreshold = '$counts/approval-threshold';
  static const String catalog = '/api/v1/pos/catalog';
  static const String exactItem = '$catalog/exact';
  static const String categories = '/api/v1/categories';

  static String byId(String countId) => '$counts/$countId';

  static String review(String countId) => '${byId(countId)}/review';

  static String uncounted(String countId) => '${byId(countId)}/uncounted';

  static String scan(String countId) => '${byId(countId)}/scan';

  static String quantity(String countId, String productId) {
    return '${byId(countId)}/items/$productId/quantity';
  }

  static String complete(String countId) => '${byId(countId)}/complete';

  static String recount(String countId) => '${byId(countId)}/recount';

  static String cancel(String countId) => '${byId(countId)}/cancel';
}
