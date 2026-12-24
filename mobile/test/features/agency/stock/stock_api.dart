import '../../../helpers/agency_api.dart';
import '../../../helpers/api_fixtures.dart';
import '../../../helpers/fakes.dart';

const itemDraps = '0199f5d2-0001-7000-8000-000000000001';
const itemBidon = '0199f5d2-0001-7000-8000-000000000002';
const itemCartouches = '0199f5d2-0001-7000-8000-000000000003';
const propertyPins = '0199f5d2-0002-7000-8000-000000000001';
const propertyZola = '0199f5d2-0002-7000-8000-000000000002';
const supplierTextile = '0199f5d2-0003-7000-8000-000000000001';

Map<String, Object?> itemJson({
  String id = itemDraps,
  String reference = 'ART-0001',
  String name = 'Draps 140 × 200',
  String category = 'linen',
  String unit = 'pièce',
  int quantity = 6,
  int minQuantity = 10,
  int? maxQuantity = 40,
  int unitCostMinor = 1490,
  Map<String, Object?>? supplier = const {
    'id': supplierTextile,
    'name': 'Blanc Textile Pro',
  },
  Map<String, Object?>? property = const {
    'id': propertyPins,
    'name': 'Résidence Les Palmiers',
  },
  String? location = 'Buanderie, étagère 3',
  String? barcode,
  String? notes = 'Laver à 60 °C',
  bool active = true,
  String? lastRestockAt = '2026-11-09T09:00:00+00:00',
}) => {
  'id': id,
  'reference': reference,
  'name': name,
  'category': category,
  'unit': unit,
  'quantity': quantity,
  'min_quantity': minQuantity,
  'max_quantity': maxQuantity,
  'unit_cost_minor': unitCostMinor,
  'currency': 'EUR',
  'value_minor': quantity * unitCostMinor,
  'supplier': supplier,
  'property': property,
  'unit_ref': null,
  'location': location,
  'barcode': barcode,
  'notes': notes,
  'active': active,
  'low': quantity < minQuantity,
  'last_restock_at': lastRestockAt,
  'created_at': '2026-09-04T09:12:00+00:00',
};

Map<String, Object?> movementJson({
  String id = '0199f5d2-0004-7000-8000-000000000001',
  String itemId = itemDraps,
  String itemName = 'Draps 140 × 200',
  String itemUnit = 'pièce',
  String kind = 'out',
  int quantity = -8,
  int before = 14,
  int after = 6,
  String? reason = 'Remise en état du studio S-02',
  String createdAt = '2026-11-21T09:00:00+00:00',
}) => {
  'id': id,
  'item': {'id': itemId, 'name': itemName, 'unit': itemUnit},
  'kind': kind,
  'quantity': quantity,
  'quantity_before': before,
  'quantity_after': after,
  'reason': reason,
  'notes': null,
  'property': {'id': propertyPins, 'name': 'Résidence Les Palmiers'},
  'actor': {
    'id': '0199f5d2-0005-7000-8000-000000000001',
    'name': 'Koffi Adjovi',
  },
  'created_at': createdAt,
};

Map<String, Object?> pageJson(
  List<Map<String, Object?>> data, {
  int page = 1,
  int lastPage = 1,
  int? total,
}) => {
  'data': data,
  'meta': {
    'page': page,
    'per_page': 25,
    'total': total ?? data.length,
    'last_page': lastPage,
  },
};

Map<String, Object?> statsJson() => {
  'data': {
    'total': 3,
    'active': 2,
    'low': 2,
    'value_minor': 11340,
    'currency': 'EUR',
    'by_category': [
      {'category': 'cleaning', 'count': 1},
      {'category': 'linen', 'count': 1},
    ],
    'top_consumed': [
      {'item_id': itemDraps, 'name': 'Draps 140 × 200', 'quantity': 12},
    ],
    'lows': [
      {
        'item_id': itemDraps,
        'name': 'Draps 140 × 200',
        'quantity': 6,
        'min_quantity': 10,
      },
      {
        'item_id': itemBidon,
        'name': 'Produit multi-surfaces 5 L',
        'quantity': 2,
        'min_quantity': 3,
      },
    ],
  },
};

/// Serveur simulé du stock : lectures aux formes des Resources Laravel,
/// écritures répondant 201/200 ; `script` impose la réponse suivante d'une route
/// (`METHODE /chemin` relatif à l'organisation).
class StockApi() {
  String roles = 'agency/roles_manager';
  final Map<String, List<Object?>> script = {};
  List<Map<String, Object?>> items = [
    itemJson(),
    itemJson(
      id: itemBidon,
      reference: 'ART-0002',
      name: 'Produit multi-surfaces 5 L',
      category: 'cleaning',
      unit: 'bidon',
      quantity: 2,
      minQuantity: 3,
      maxQuantity: 12,
      unitCostMinor: 1890,
      supplier: null,
      property: null,
    ),
    itemJson(
      id: itemCartouches,
      reference: 'ART-0003',
      name: 'Cartouches d’encre HP 305',
      category: 'office',
      unit: 'boîte',
      quantity: 0,
      minQuantity: 2,
      maxQuantity: 6,
      active: false,
      supplier: null,
      property: null,
    ),
  ];
  List<Map<String, Object?>> movements = [
    movementJson(),
    movementJson(
      id: '0199f5d2-0004-7000-8000-000000000002',
      kind: 'in',
      quantity: 10,
      before: 4,
      after: 14,
      reason: 'Commande Blanc Textile Pro',
      createdAt: '2026-11-09T09:00:00+00:00',
    ),
  ];

  Object? call(RecordedCall call) {
    final prefix = '/org/$agencyOrgId';
    if (!call.path.startsWith(prefix)) return null;
    final rest = call.path.substring(prefix.length);
    final queued = script['${call.method} $rest'];
    if (queued != null && queued.isNotEmpty) return queued.removeAt(0);
    final route = rest.split('/').where((s) => s.isNotEmpty).toList();
    if (call.method == 'GET') {
      return switch (route) {
        [] => {
          'data': {'id': agencyOrgId, 'currency': 'EUR'},
        },
        ['parties'] => {
          'data': [
            {
              'id': supplierTextile,
              'display_name': 'Blanc Textile Pro',
              'kind': 'organization',
              'primary_email': 'commandes@blanc-textile.example',
              'primary_phone': null,
            },
          ],
        },
        ['roles'] => apiFixture(roles),
        ['inventory', 'items'] => _items(call.query ?? const {}),
        ['inventory', 'items', final id] => _item(id),
        ['inventory', 'items', _, 'movements'] => pageJson(movements),
        ['inventory', 'movements'] => _movements(call.query ?? const {}),
        ['inventory', 'stats'] => statsJson(),
        _ => agencyApi(call),
      };
    }
    return switch ((call.method, route)) {
      ('POST', ['inventory', 'items']) => {
        'data': itemJson(id: itemBidon, name: 'Nouvel article'),
      },
      ('POST', ['inventory', 'movements']) => {'data': movementJson()},
      ('PATCH', ['inventory', 'items', final id]) => _item(id),
      _ => null,
    };
  }

  Object? _items(Map<String, Object?> query) {
    var rows = items;
    final search = query['search'];
    if (search is String) {
      rows = [
        for (final row in rows)
          if ('${row['name']}'.toLowerCase().contains(search.toLowerCase()))
            row,
      ];
    }
    if (query['low'] == 1) {
      rows = [
        for (final row in rows)
          if (row['low'] == true) row,
      ];
    }
    final category = query['category'];
    if (category is String) {
      rows = [
        for (final row in rows)
          if (row['category'] == category) row,
      ];
    }
    return pageJson(rows);
  }

  Object? _item(String id) => {
    'data': items.firstWhere((row) => row['id'] == id),
  };

  Object? _movements(Map<String, Object?> query) {
    final kind = query['kind'];
    return pageJson([
      for (final row in movements)
        if (kind == null || row['kind'] == kind) row,
    ]);
  }
}
