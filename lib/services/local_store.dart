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

  Future<void> deleteCustomer(String customerId) async {
    customers.removeWhere((c) => c.id == customerId);
    entries.removeWhere((e) => e.customerId == customerId);
    await _save();
  }

  Future<void> deleteProduct(String productId) async {
    products.removeWhere((p) => p.id == productId);
    await _save();
  }

  Future<void> clearAll() async {
    customers.clear();
    products.clear();
    entries.clear();
    await _save();
  }

  Future<void> loadSampleData() async {
    customers.clear();
    products.clear();
    entries.clear();

    final now = DateTime.now();
    final ramesh = Customer(id: 'c_ramesh', name: 'Ramesh', phone: '9876543210', createdAt: now);
    final suresh = Customer(id: 'c_suresh', name: 'Suresh', phone: '9123456789', createdAt: now);
    final priya = Customer(id: 'c_priya', name: 'Priya', phone: '9840123456', createdAt: now);
    customers.addAll([ramesh, suresh, priya]);

    final rice = Product(id: 'p_rice', name: 'Rice', quantity: 25, unit: 'kg', lowStockAt: 10);
    final salt = Product(id: 'p_salt', name: 'Tata Salt', quantity: 2, unit: 'pcs', lowStockAt: 5, needsRestock: true);
    final sugar = Product(id: 'p_sugar', name: 'Sugar', quantity: 15, unit: 'kg', lowStockAt: 5);
    final toorDal = Product(id: 'p_toor', name: 'Toor Dal', quantity: 8, unit: 'kg', lowStockAt: 4);
    final oil = Product(id: 'p_oil', name: 'Sunflower Oil', quantity: 3, unit: 'litre', lowStockAt: 5);
    products.addAll([rice, salt, sugar, toorDal, oil]);

    entries.add(LedgerEntry(
      id: 'e_1',
      customerId: ramesh.id,
      type: EntryType.credit,
      amountPaise: 24000,
      createdAt: now.subtract(const Duration(hours: 3)),
      note: 'Grocery credit',
    ));
    entries.add(LedgerEntry(
      id: 'e_2',
      customerId: priya.id,
      type: EntryType.credit,
      amountPaise: 15000,
      createdAt: now.subtract(const Duration(days: 1)),
      note: 'Provisions',
    ));
    entries.add(LedgerEntry(
      id: 'e_3',
      customerId: priya.id,
      type: EntryType.payment,
      amountPaise: 5000,
      createdAt: now.subtract(const Duration(hours: 1)),
      note: 'Partial cash payment',
    ));

    await _save();
  }
}
