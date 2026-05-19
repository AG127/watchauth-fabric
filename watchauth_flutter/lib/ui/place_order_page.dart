import 'package:flutter/material.dart';

import '../api/api_exception.dart';
import '../api/orders_api.dart';

class PlaceOrderPage extends StatefulWidget {
  const PlaceOrderPage({super.key});

  @override
  State<PlaceOrderPage> createState() => _PlaceOrderPageState();
}

class _PlaceOrderPageState extends State<PlaceOrderPage> {
  final _api = OrdersApi();
  final _modelCtrl = TextEditingController();
  final _qtyCtrl = TextEditingController(text: '1');
  final _notesCtrl = TextEditingController();
  bool _busy = false;

  @override
  void dispose() {
    _modelCtrl.dispose();
    _qtyCtrl.dispose();
    _notesCtrl.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _submit() async {
    if (_busy) return;
    final model = _modelCtrl.text.trim();
    final qty = int.tryParse(_qtyCtrl.text.trim()) ?? 0;
    if (model.isEmpty) return _toast('Enter the watch model.');
    if (qty <= 0) return _toast('Quantity must be 1 or more.');

    setState(() => _busy = true);
    try {
      final res = await _api.placeOrder(model: model, quantity: qty, notes: _notesCtrl.text.trim());
      final id = (res['orderId'] ?? '').toString();
      _toast(id.isEmpty ? 'Order placed.' : 'Order placed: $id');
      if (!mounted) return;
      Navigator.pop(context);
    } on ApiException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Place order')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            TextField(
              controller: _modelCtrl,
              decoration: const InputDecoration(labelText: 'Model'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _qtyCtrl,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(labelText: 'Quantity'),
            ),
            const SizedBox(height: 10),
            TextField(
              controller: _notesCtrl,
              maxLines: 3,
              decoration: const InputDecoration(labelText: 'Notes (optional)'),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: _busy ? null : _submit,
              child: Text(_busy ? 'Placing…' : 'Place order'),
            ),
          ],
        ),
      ),
    );
  }
}

