import 'enums.dart';

class ShoppingItem {
  final String id;
  final String name;
  final double quantity;
  final double unitPrice;
  final CurrencyCode currency;
  final bool checked;

  const ShoppingItem({
    required this.id,
    required this.name,
    this.quantity = 1,
    required this.unitPrice,
    this.currency = CurrencyCode.usd,
    this.checked = false,
  });

  double get lineTotal => quantity * unitPrice;

  ShoppingItem copyWith({
    String? id,
    String? name,
    double? quantity,
    double? unitPrice,
    CurrencyCode? currency,
    bool? checked,
  }) {
    return ShoppingItem(
      id: id ?? this.id,
      name: name ?? this.name,
      quantity: quantity ?? this.quantity,
      unitPrice: unitPrice ?? this.unitPrice,
      currency: currency ?? this.currency,
      checked: checked ?? this.checked,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'quantity': quantity,
        'unitPrice': unitPrice,
        'currency': currency.name,
        'checked': checked,
      };

  factory ShoppingItem.fromJson(Map<String, dynamic> json) => ShoppingItem(
        id: json['id'] as String,
        name: json['name'] as String,
        quantity: (json['quantity'] as num?)?.toDouble() ?? 1,
        unitPrice: (json['unitPrice'] as num).toDouble(),
        currency: CurrencyCode.fromString(
          (json['currency'] as String?) ?? 'usd',
        ),
        checked: (json['checked'] as bool?) ?? false,
      );
}

class ShoppingListGroup {
  final String id;
  final String name;
  final DateTime createdAt;
  final List<ShoppingItem> items;

  const ShoppingListGroup({
    required this.id,
    required this.name,
    required this.createdAt,
    this.items = const [],
  });

  ShoppingListGroup copyWith({
    String? id,
    String? name,
    DateTime? createdAt,
    List<ShoppingItem>? items,
  }) =>
      ShoppingListGroup(
        id: id ?? this.id,
        name: name ?? this.name,
        createdAt: createdAt ?? this.createdAt,
        items: items ?? this.items,
      );

  Map<String, dynamic> toJson() => {
        'id': id,
        'name': name,
        'createdAt': createdAt.toIso8601String(),
        'items': items.map((e) => e.toJson()).toList(),
      };

  factory ShoppingListGroup.fromJson(Map<String, dynamic> json) =>
      ShoppingListGroup(
        id: json['id'] as String,
        name: (json['name'] as String?) ?? 'Lista de compras',
        createdAt: json['createdAt'] != null
            ? DateTime.parse(json['createdAt'] as String)
            : DateTime.now(),
        items: (json['items'] as List<dynamic>? ?? [])
            .map((e) => ShoppingItem.fromJson(e as Map<String, dynamic>))
            .toList(),
      );
}
