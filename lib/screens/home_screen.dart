import 'package:flutter/material.dart';
import '../models/customer.dart';
import '../models/product.dart';
import '../models/ledger_entry.dart';
import '../services/local_store.dart';
import '../services/command_parser.dart';
import '../services/voice_service.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final LocalStore _store = LocalStore();
  final CommandParser _parser = CommandParser();
  final VoiceService _voice = VoiceService();
  final TextEditingController _commandController = TextEditingController();
  bool _ready = false;
  bool _busy = false;
  String _voiceStatus = 'Tap the microphone and speak in Tamil or Tanglish.';
  String _response = '';
  int _tab = 0;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    await _store.init();
    await _voice.initialize();
    if (mounted) setState(() => _ready = true);
  }

  @override
  void dispose() {
    _commandController.dispose();
    super.dispose();
  }

  int get _totalOutstanding => _store.customers.fold(
        0,
        (sum, c) => sum + _store.balancePaise(c.id),
      );

  Future<void> _listen() async {
    if (!_ready) return;
    setState(() => _voiceStatus = 'Listening…');
    await _voice.start(onResult: (text) {
      if (mounted) {
        setState(() {
          _commandController.text = text;
          _commandController.selection = TextSelection.collapsed(
            offset: text.length,
          );
          _voiceStatus = 'Voice captured. Review and process the command.';
        });
      }
    });
    if (mounted) setState(() {});
  }

  Future<void> _processCommand() async {
    final transcript = _commandController.text.trim();
    if (transcript.isEmpty || _busy) return;
    setState(() => _busy = true);
    try {
      final parsed = _parser.parse(transcript);
      final result = await _parser.execute(parsed, _store);
      if (!mounted) return;
      setState(() {
        _response = result;
        _voiceStatus = 'Command processed.';
      });
      await _voice.speak(result);
    } catch (e) {
      if (mounted) setState(() => _response = 'Error: $e');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _addCustomer() async {
    final name = TextEditingController();
    final phone = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add customer'),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, autofocus: true, decoration: const InputDecoration(labelText: 'Customer name')),
          TextField(controller: phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone (optional)')),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await _store.addCustomer(name.text, phone: phone.text);
        setState(() {});
      } catch (e) {
        _showMessage(e.toString());
      }
    }
    name.dispose();
    phone.dispose();
  }

  Future<void> _addProduct() async {
    final name = TextEditingController();
    final qty = TextEditingController(text: '0');
    final unit = TextEditingController(text: 'pcs');
    final low = TextEditingController(text: '5');
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Add product'),
        content: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min, children: [
          TextField(controller: name, autofocus: true, decoration: const InputDecoration(labelText: 'Product name')),
          TextField(controller: qty, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Opening quantity')),
          TextField(controller: unit, decoration: const InputDecoration(labelText: 'Unit (kg, litre, pcs)')),
          TextField(controller: low, keyboardType: const TextInputType.numberWithOptions(decimal: true), decoration: const InputDecoration(labelText: 'Low-stock threshold')),
        ])),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) {
      try {
        await _store.addProduct(
          name.text,
          quantity: double.tryParse(qty.text) ?? 0,
          unit: unit.text.trim().isEmpty ? 'pcs' : unit.text.trim(),
          lowStockAt: double.tryParse(low.text) ?? 5,
        );
        setState(() {});
      } catch (e) {
        _showMessage(e.toString());
      }
    }
    name.dispose(); qty.dispose(); unit.dispose(); low.dispose();
  }

  Future<void> _manualEntry(Customer customer, EntryType type) async {
    final amount = TextEditingController();
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(type == EntryType.credit ? 'Add udhaar' : 'Record payment'),
        content: TextField(
          controller: amount,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: const InputDecoration(labelText: 'Amount in ₹'),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save')),
        ],
      ),
    );
    if (ok == true) {
      final value = double.tryParse(amount.text);
      if (value == null || value <= 0) {
        _showMessage('Enter a valid amount.');
      } else {
        try {
          await _store.addLedgerEntry(
            customerId: customer.id,
            type: type,
            amountPaise: (value * 100).round(),
          );
          setState(() {});
        } catch (e) {
          _showMessage(e.toString());
        }
      }
    }
    amount.dispose();
  }

  Future<void> _changeStock(Product product, double delta) async {
    try {
      await _store.changeStock(product.id, delta);
      setState(() {});
    } catch (e) {
      _showMessage(e.toString());
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> _loadSampleData() async {
    await _store.loadSampleData();
    if (mounted) {
      setState(() {});
      _showMessage('Sample kirana data loaded! Try the voice commands.');
    }
  }

  Future<void> _clearAllData() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Clear all data?'),
        content: const Text('This will remove all customers, products, and ledger transactions.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Clear All'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _store.clearAll();
      if (mounted) {
        setState(() {});
        _showMessage('All data cleared.');
      }
    }
  }

  Future<void> _deleteCustomer(Customer customer) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${customer.name}?'),
        content: const Text('This will also remove all transactions for this customer.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _store.deleteCustomer(customer.id);
      if (mounted) {
        setState(() {});
        _showMessage('${customer.name} deleted.');
      }
    }
  }

  Future<void> _deleteProduct(Product product) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete ${product.name}?'),
        content: const Text('This will remove this product from inventory.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: Colors.red),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await _store.deleteProduct(product.id);
      if (mounted) {
        setState(() {});
        _showMessage('${product.name} deleted.');
      }
    }
  }

  String _rupees(int paise) => '₹${(paise / 100).toStringAsFixed(2)}';

  @override
  Widget build(BuildContext context) {
    if (!_ready) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    final pages = [_dashboard(), _customersPage(), _inventoryPage()];
    return Scaffold(
      appBar: AppBar(
        title: const Row(children: [
          Icon(Icons.storefront_rounded),
          SizedBox(width: 10),
          Text('KiranaVoice', style: TextStyle(fontWeight: FontWeight.w700)),
        ]),
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Center(child: Text('தமிழ் • Tanglish', style: Theme.of(context).textTheme.labelMedium)),
          ),
          PopupMenuButton<String>(
            tooltip: 'Options',
            icon: const Icon(Icons.more_vert),
            onSelected: (val) {
              if (val == 'demo') _loadSampleData();
              if (val == 'clear') _clearAllData();
            },
            itemBuilder: (context) => const [
              PopupMenuItem(
                value: 'demo',
                child: Row(children: [
                  Icon(Icons.auto_awesome, size: 20, color: Color(0xFF14532D)),
                  SizedBox(width: 10),
                  Text('Load Demo Data'),
                ]),
              ),
              PopupMenuItem(
                value: 'clear',
                child: Row(children: [
                  Icon(Icons.delete_outline, size: 20, color: Colors.red),
                  SizedBox(width: 10),
                  Text('Clear All Data'),
                ]),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(child: pages[_tab]),
      floatingActionButton: _tab == 1
          ? FloatingActionButton.extended(onPressed: _addCustomer, icon: const Icon(Icons.person_add_alt_1), label: const Text('Customer'))
          : _tab == 2
              ? FloatingActionButton.extended(onPressed: _addProduct, icon: const Icon(Icons.add_box_outlined), label: const Text('Product'))
              : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (value) => setState(() => _tab = value),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home), label: 'Home'),
          NavigationDestination(icon: Icon(Icons.people_outline), selectedIcon: Icon(Icons.people), label: 'Customers'),
          NavigationDestination(icon: Icon(Icons.inventory_2_outlined), selectedIcon: Icon(Icons.inventory_2), label: 'Inventory'),
        ],
      ),
    );
  }

  Widget _dashboard() {
    final lowStock = _store.products.where((p) => p.quantity <= p.lowStockAt).length;
    final restock = _store.products.where((p) => p.needsRestock).length;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Vanakkam! 👋', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 4),
        Text('Your shop, one voice command away.', style: TextStyle(color: Colors.grey.shade700)),
        const SizedBox(height: 16),
        LayoutBuilder(builder: (context, constraints) {
          final wide = constraints.maxWidth > 560;
          final cards = [
            _statCard('Total udhaar', _rupees(_totalOutstanding), Icons.account_balance_wallet_outlined),
            _statCard('Customers', '${_store.customers.length}', Icons.people_outline),
            _statCard('Low stock', '$lowStock items', Icons.warning_amber_rounded),
            _statCard('Restock list', '$restock items', Icons.shopping_cart_outlined),
          ];
          return GridView.count(
            crossAxisCount: wide ? 4 : 2,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            crossAxisSpacing: 10,
            mainAxisSpacing: 10,
            childAspectRatio: wide ? 1.25 : 1.55,
            children: cards,
          );
        }),
        const SizedBox(height: 20),
        Card(child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              const Expanded(child: Text('Voice assistant', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
              IconButton.filledTonal(
                onPressed: _listen,
                icon: const Icon(Icons.mic),
                tooltip: 'Start voice input',
              ),
            ]),
            Text(_voiceStatus, style: TextStyle(color: Colors.grey.shade700)),
            const SizedBox(height: 12),
            TextField(
              controller: _commandController,
              minLines: 2,
              maxLines: 3,
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                hintText: 'Example: Ramesh ku 240 rooba udhaar add pannu',
              ),
            ),
            const SizedBox(height: 10),
            SizedBox(width: double.infinity, child: FilledButton.icon(
              onPressed: _busy ? null : _processCommand,
              icon: _busy
                  ? const SizedBox(width: 16, height: 16, child: CircularProgressIndicator(strokeWidth: 2))
                  : const Icon(Icons.play_arrow),
              label: Text(_busy ? 'Processing…' : 'Process command'),
            )),
            if (_response.isNotEmpty) ...[
              const SizedBox(height: 12),
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(color: const Color(0xFFEAF6ED), borderRadius: BorderRadius.circular(12)),
                child: Text(_response, style: const TextStyle(fontWeight: FontWeight.w600)),
              ),
            ],
          ]),
        )),
        const SizedBox(height: 16),
        const Text('Try these commands', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 8),
        _example('Ramesh ku 240 rooba udhaar add pannu'),
        _example('Ramesh balance evlo'),
        _example('Rice stock evlo'),
        _example('Tata salt restock add pannu'),
        const SizedBox(height: 20),
        const Text('Recent ledger activity', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const SizedBox(height: 8),
        if (_store.entries.isEmpty)
          const _EmptyState(text: 'No transactions yet. Add a customer and record the first entry.')
        else
          ..._store.entries.reversed.take(5).map((entry) {
            final matchingCustomers = _store.customers.where((c) => c.id == entry.customerId).toList();
            final customer = matchingCustomers.isEmpty ? null : matchingCustomers.first;
            return ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(child: Icon(entry.type == EntryType.credit ? Icons.call_made : Icons.call_received)),
              title: Text(customer?.name ?? 'Unknown customer'),
              subtitle: Text(entry.type == EntryType.credit ? 'Udhaar added' : 'Payment received'),
              trailing: Text(
                '${entry.type == EntryType.credit ? '+' : '-'}${_rupees(entry.amountPaise)}',
                style: TextStyle(fontWeight: FontWeight.bold, color: entry.type == EntryType.credit ? Colors.red.shade700 : Colors.green.shade700),
              ),
            );
          }),
      ],
    );
  }

  Widget _statCard(String title, String value, IconData icon) => Card(
    child: Padding(
      padding: const EdgeInsets.all(14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Icon(icon, color: const Color(0xFF14532D)),
        Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(title, style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
      ]),
    ),
  );

  Widget _example(String text) => Padding(
    padding: const EdgeInsets.only(bottom: 6),
    child: InkWell(
      onTap: () {
        setState(() {
          _commandController.text = text;
          _commandController.selection = TextSelection.collapsed(offset: text.length);
        });
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10), border: Border.all(color: const Color(0xFFE5EDE6))),
        child: Row(children: [const Icon(Icons.lightbulb_outline, size: 17), const SizedBox(width: 8), Expanded(child: Text(text))]),
      ),
    ),
  );

  Widget _customersPage() {
    final sorted = [..._store.customers]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Customers', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (sorted.isEmpty)
          _EmptyState(
            text: 'No customers yet. Use the Customer button to add one or load sample data.',
            onAction: _loadSampleData,
            actionLabel: 'Load Sample Customers',
          )
        else
          ...sorted.map((customer) {
            final balance = _store.balancePaise(customer.id);
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(children: [
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CircleAvatar(child: Text(customer.name.isNotEmpty ? customer.name[0].toUpperCase() : '?')),
                    title: Text(customer.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                    subtitle: Text(customer.phone.isEmpty ? 'Customer ledger' : customer.phone),
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.end, children: [
                          Text(_rupees(balance), style: TextStyle(fontWeight: FontWeight.bold, color: balance > 0 ? Colors.red.shade700 : Colors.green.shade700)),
                          const Text('Outstanding', style: TextStyle(fontSize: 11)),
                        ]),
                        IconButton(
                          icon: const Icon(Icons.delete_outline, size: 20, color: Colors.grey),
                          tooltip: 'Delete customer',
                          onPressed: () => _deleteCustomer(customer),
                        ),
                      ],
                    ),
                  ),
                  Row(children: [
                    Expanded(child: OutlinedButton.icon(
                      onPressed: () => _manualEntry(customer, EntryType.credit),
                      icon: const Icon(Icons.add),
                      label: const Text('Add udhaar'),
                    )),
                    const SizedBox(width: 8),
                    Expanded(child: FilledButton.tonalIcon(
                      onPressed: balance > 0 ? () => _manualEntry(customer, EntryType.payment) : null,
                      icon: const Icon(Icons.payments_outlined),
                      label: const Text('Payment'),
                    )),
                  ]),
                ]),
              ),
            );
          }),
      ],
    );
  }

  Widget _inventoryPage() {
    final sorted = [..._store.products]..sort((a, b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text('Inventory', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (sorted.isEmpty)
          _EmptyState(
            text: 'No products yet. Use the Product button to add stock items or load sample data.',
            onAction: _loadSampleData,
            actionLabel: 'Load Sample Inventory',
          )
        else
          ...sorted.map((product) {
            final low = product.quantity <= product.lowStockAt;
            return Card(
              child: Padding(
                padding: const EdgeInsets.all(12),
                child: Column(children: [
                  Row(children: [
                    const CircleAvatar(child: Icon(Icons.inventory_2_outlined)),
                    const SizedBox(width: 12),
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(product.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                      Text('Low-stock alert at ${product.lowStockAt} ${product.unit}', style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
                    ])),
                    Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                      Text('${product.quantity} ${product.unit}', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                      if (low) const Text('LOW STOCK', style: TextStyle(color: Colors.red, fontSize: 10, fontWeight: FontWeight.bold)),
                    ]),
                    IconButton(
                      icon: const Icon(Icons.delete_outline, size: 20, color: Colors.grey),
                      tooltip: 'Delete product',
                      onPressed: () => _deleteProduct(product),
                    ),
                  ]),
                  const SizedBox(height: 10),
                  Row(children: [
                    IconButton(onPressed: () => _changeStock(product, -1), icon: const Icon(Icons.remove_circle_outline)),
                    const Text('1 unit'),
                    IconButton(onPressed: () => _changeStock(product, 1), icon: const Icon(Icons.add_circle_outline)),
                    const Spacer(),
                    TextButton.icon(
                      onPressed: () async {
                        await _store.markRestock(product.id, !product.needsRestock);
                        setState(() {});
                      },
                      icon: Icon(product.needsRestock ? Icons.check_circle : Icons.add_shopping_cart),
                      label: Text(product.needsRestock ? 'In restock list' : 'Add restock'),
                    ),
                  ]),
                ]),
              ),
            );
          }),
        if (sorted.any((p) => p.needsRestock)) ...[
          const SizedBox(height: 14),
          const Text('Restock list', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ...sorted.where((p) => p.needsRestock).map((p) => ListTile(
            contentPadding: EdgeInsets.zero,
            leading: const Icon(Icons.shopping_cart_outlined),
            title: Text(p.name),
            subtitle: Text('Current stock: ${p.quantity} ${p.unit}'),
          )),
        ],
      ],
    );
  }
}

class _EmptyState extends StatelessWidget {
  final String text;
  final VoidCallback? onAction;
  final String? actionLabel;
  const _EmptyState({required this.text, this.onAction, this.actionLabel});

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.all(24),
    decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: const Color(0xFFE5EDE6))),
    child: Column(children: [
      const Icon(Icons.store_mall_directory_outlined, size: 36, color: Color(0xFF14532D)),
      const SizedBox(height: 10),
      Text(text, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade700)),
      if (onAction != null && actionLabel != null) ...[
        const SizedBox(height: 14),
        FilledButton.tonalIcon(
          onPressed: onAction,
          icon: const Icon(Icons.auto_awesome, size: 18),
          label: Text(actionLabel!),
        ),
      ],
    ]),
  );
}
