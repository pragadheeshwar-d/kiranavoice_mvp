import '../models/customer.dart';
import '../models/product.dart';
import '../models/ledger_entry.dart';
import 'local_store.dart';

enum CommandKind {
  addCredit,
  recordPayment,
  checkBalance,
  checkStock,
  addStock,
  addRestock,
  unknown,
}

class ParsedCommand {
  final CommandKind kind;
  final String? entityName;
  final double? amount;
  final String? message;
  const ParsedCommand(this.kind, {this.entityName, this.amount, this.message});
}

class CommandParser {
  static String _clean(String text) => text
      .toLowerCase()
      .replaceAll(RegExp(r'[,.!?]'), ' ')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();

  static final _amountPattern = RegExp(r'(\d+(?:\.\d+)?)');

  ParsedCommand parse(String transcript) {
    final t = _clean(transcript);
    if (t.isEmpty) return const ParsedCommand(CommandKind.unknown);

    final amountMatch = _amountPattern.firstMatch(t);
    final amount = amountMatch == null
        ? null
        : double.tryParse(amountMatch.group(1)!);

    if (_containsAny(t, ['balance', 'evlo', 'evalavu', 'kadan evlo'])) {
      return ParsedCommand(
        CommandKind.checkBalance,
        entityName: _extractBefore(t, ['balance', 'evlo', 'evalavu']),
      );
    }
    if (_containsAny(t, ['stock evlo', 'stock irukku', 'stock iruku'])) {
      return ParsedCommand(
        CommandKind.checkStock,
        entityName: _extractBefore(t, ['stock']),
      );
    }
    if (_containsAny(t, ['restock', 'order pannu', 'vaanga vendum'])) {
      return ParsedCommand(
        CommandKind.addRestock,
        entityName: _extractProductName(t),
      );
    }
    if (_containsAny(t, ['paid', 'payment', 'kuduthaar', 'kuduthan', 'settle'])) {
      return ParsedCommand(
        CommandKind.recordPayment,
        entityName: _extractPersonName(t, amountMatch),
        amount: amount,
      );
    }
    if (_containsAny(t, ['udhaar', 'kadan', 'credit']) &&
        amount != null) {
      return ParsedCommand(
        CommandKind.addCredit,
        entityName: _extractPersonName(t, amountMatch),
        amount: amount,
      );
    }
    if (_containsAny(t, ['stock', 'add pannu']) && amount != null) {
      return ParsedCommand(
        CommandKind.addStock,
        entityName: _extractProductName(t),
        amount: amount,
      );
    }
    return const ParsedCommand(
      CommandKind.unknown,
      message: 'Command puriyala. Please edit the text or use a supported example.',
    );
  }

  bool _containsAny(String t, List<String> words) =>
      words.any((word) => t.contains(word));

  String? _extractBefore(String t, List<String> markers) {
    var end = t.length;
    for (final marker in markers) {
      final i = t.indexOf(marker);
      if (i >= 0 && i < end) end = i;
    }
    final name = t.substring(0, end).replaceAll(
      RegExp(r'\b(what is|check|tell me|customer|oda|in|the)\b'),
      '',
    ).trim();
    return name.isEmpty ? null : name;
  }

  String? _extractPersonName(String t, RegExpMatch? amountMatch) {
    var value = t;
    if (amountMatch != null) {
      value = value.replaceRange(
        amountMatch.start,
        amountMatch.end,
        ' ',
      );
    }
    value = value
        .replaceAll(
          RegExp(r'\b(ku|kku|க்கு|for|customer|udhaar|kadan|credit|add|pannu|please|rupees|rooba|rs|paid|payment|kuduthaar|kuduthan|settle)\b'),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return value.isEmpty ? null : value;
  }

  String? _extractProductName(String t) {
    final value = t
        .replaceAll(_amountPattern, ' ')
        .replaceAll(
          RegExp(r'\b(stock|evlo|irukku|iruku|add|pannu|restock|order|please|the|of|vaanga|vendum|kg|liter|litre|pcs)\b'),
          ' ',
        )
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
    return value.isEmpty ? null : value;
  }

  Future<String> execute(ParsedCommand command, LocalStore store) async {
    switch (command.kind) {
      case CommandKind.addCredit:
      case CommandKind.recordPayment:
      case CommandKind.checkBalance:
        final customer = _findCustomer(command.entityName, store.customers);
        if (customer == null) {
          return command.entityName == null
              ? 'Customer name identify panna mudiyala.'
              : 'Customer "${command.entityName}" not found. First add the customer.';
        }
        if (command.kind == CommandKind.checkBalance) {
          final paise = store.balancePaise(customer.id);
          return '${customer.name} balance: ${_money(paise)} rupees.';
        }
        final amount = command.amount;
        if (amount == null || amount <= 0) return 'Amount correct-a sollunga.';
        final type = command.kind == CommandKind.addCredit
            ? EntryType.credit
            : EntryType.payment;
        try {
          await store.addLedgerEntry(
            customerId: customer.id,
            type: type,
            amountPaise: (amount * 100).round(),
          );
          return type == EntryType.credit
              ? '${customer.name} ku ${_money((amount * 100).round())} rupees udhaar add panniyachu.'
              : '${customer.name} payment ${_money((amount * 100).round())} rupees recorded.';
        } catch (e) {
          return e.toString().replaceFirst('Bad state: ', '');
        }
      case CommandKind.checkStock:
      case CommandKind.addStock:
      case CommandKind.addRestock:
        final product = _findProduct(command.entityName, store.products);
        if (product == null) {
          return command.entityName == null
              ? 'Product name identify panna mudiyala.'
              : 'Product "${command.entityName}" not found. First add the product.';
        }
        if (command.kind == CommandKind.checkStock) {
          return '${product.name} stock: ${product.quantity} ${product.unit}.';
        }
        if (command.kind == CommandKind.addRestock) {
          await store.markRestock(product.id, true);
          return '${product.name} restock list-la add panniyachu.';
        }
        final amount = command.amount;
        if (amount == null || amount <= 0) return 'Quantity correct-a sollunga.';
        await store.changeStock(product.id, amount);
        return '${product.name} stock updated. Current stock ${product.quantity + amount} ${product.unit}.';
      case CommandKind.unknown:
        return command.message ??
            'Command puriyala. Please try a supported command.';
    }
  }

  Customer? _findCustomer(String? name, List<Customer> customers) {
    if (name == null || name.trim().isEmpty) return null;
    final q = name.toLowerCase().trim();
    final exact = customers.where((c) => c.name.toLowerCase() == q);
    if (exact.length == 1) return exact.first;
    final partial = customers.where(
      (c) => c.name.toLowerCase().contains(q) || q.contains(c.name.toLowerCase()),
    ).toList();
    return partial.length == 1 ? partial.first : null;
  }

  Product? _findProduct(String? name, List<Product> products) {
    if (name == null || name.trim().isEmpty) return null;
    final q = name.toLowerCase().trim();
    final exact = products.where((p) => p.name.toLowerCase() == q);
    if (exact.length == 1) return exact.first;
    final partial = products.where(
      (p) => p.name.toLowerCase().contains(q) || q.contains(p.name.toLowerCase()),
    ).toList();
    return partial.length == 1 ? partial.first : null;
  }

  String _money(int paise) => (paise / 100).toStringAsFixed(2);
}
