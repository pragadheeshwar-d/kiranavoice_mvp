import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../models/customer.dart';
import '../models/product.dart';
import '../models/ledger_entry.dart';

class LocalStore {
  static const _customersKey = 'kv_customers_v1';
  static const _productsKey = 'kv_products_v1';
  static const _entriesKey = 'kv_entries_v1';

  late SharedPreferences _prefs;
  final List<Customer> customers = [];
  final List<Product> products = [];
  final List<LedgerEntry> entries = [];

  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
    _loadList(_customersKey, customers, Customer.fromJson);
    _loadList(_productsKey, products, Product.fromJson);
    _loadList(_entriesKey, entries, LedgerEntry.fromJson);
  }

  void _loadList<T>(
    String key,
    List<T> target,
    T Function(Map<String, dynamic>) decode,
  ) {
    final raw = _prefs.getString(key);
    if (raw == null) return;
    try {
      final decoded = jsonDecode(raw) as List<dynamic>;
      target.addAll(decoded.map((e) => decode(Map<String, dynamic>.from(e))));
    } catch (_) {
      // Ignore corrupt data rather than crashing the app; user can continue.
    }
  }

  Future<void> _save() async {
    await _prefs.setString(
      _customersKey,
      jsonEncode(customers.map((e) => e.toJson()).toList()),
    );
    await _prefs.setString(
      _productsKey,
      jsonEncode(products.map((e) => e.toJson()).toList()),
    );
    await _prefs.setString(
      _entriesKey,
      jsonEncode(entries.map((e) => e.toJson()).toList()),
    );
  }

  String _id() => '${DateTime.now().microsecondsSinceEpoch}';

  Future<Customer> addCustomer(String name, {String phone = ''}) async {
    final clean = name.trim();
    if (clean.isEmpty) throw ArgumentError('Customer name is required');
    final existing = customers.where(
      (c) => c.name.toLowerCase() == clean.toLowerCase(),
    );
    if (existing.isNotEmpty) throw StateError('Customer already exists');
    final customer = Customer(
      id: _id(),
      name: clean,
      phone: phone.trim(),
      createdAt: DateTime.now(),
    );
    customers.add(customer);
    await _save();
    return customer;
  }

  Future<Product> addProduct(
    String name, {
    double quantity = 0,
    String unit = 'pcs',
    double lowStockAt = 5,
  }) async {
    final clean = name.trim();
    if (clean.isEmpty) throw ArgumentError('Product name is required');
    final existing = products.where(
      (p) => p.name.toLowerCase() == clean.toLowerCase(),
    );
    if (existing.isNotEmpty) throw StateError('Product already exists');
    final product = Product(
      id: _id(),
      name: clean,
      quantity: quantity,
      unit: unit,
      lowStockAt: lowStockAt,
    );
    products.add(product);
    await _save();
    return product;
  }

  int balancePaise(String customerId) {
    var balance = 0;
    for (final entry in entries.where((e) => e.customerId == customerId)) {
      balance += entry.type == EntryType.credit
          ? entry.amountPaise
          : -entry.amountPaise;
    }
    return balance;
  }

  Future<void> addLedgerEntry({
    required String customerId,
    required EntryType type,
    required int amountPaise,
    String note = '',
  }) async {
    if (!customers.any((c) => c.id == customerId)) {
      throw StateError('Customer not found');
    }
    if (amountPaise <= 0) throw ArgumentError('Amount must be positive');
    if (type == EntryType.payment && balancePaise(customerId) < amountPaise) {
      throw StateError('Payment is greater than outstanding balance');
    }
    entries.add(LedgerEntry(
      id: _id(),
      customerId: customerId,
      type: type,
      amountPaise: amountPaise,
      createdAt: DateTime.now(),
      note: note,
    ));
    await _save();
  }

  Future<void> changeStock(String productId, double delta) async {
    final index = products.indexWhere((p) => p.id == productId);
    if (index < 0) throw StateError('Product not found');
    final next = products[index].quantity + delta;
    if (next < 0) throw StateError('Stock cannot become negative');
    products[index] = products[index].copyWith(quantity: next);
    await _save();
  }

  Future<void> markRestock(String productId, bool value) async {
    final index = products.indexWhere((p) => p.id == productId);
    if (index < 0) throw StateError('Product not found');
    products[index] = products[index].copyWith(needsRestock: value);
    await _save();
  }
}
