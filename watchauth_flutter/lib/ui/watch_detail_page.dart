import 'package:flutter/material.dart';

import '../api/api_exception.dart';
import '../api/nfc_api.dart';
import '../api/watches_api.dart';
import '../core/hash_utils.dart';
import '../models/watch_summary.dart';

class WatchDetailPage extends StatefulWidget {
  const WatchDetailPage({super.key, required this.watch});

  final WatchSummary watch;

  @override
  State<WatchDetailPage> createState() => _WatchDetailPageState();
}

class _WatchDetailPageState extends State<WatchDetailPage> {
  final _watchesApi = WatchesApi();
  final _nfcApi = NfcApi();

  final _newOwnerCtrl = TextEditingController();
  final _actingAsCtrl = TextEditingController();
  final _nfcPayloadCtrl = TextEditingController();

  bool _busy = false;
  late WatchSummary _current;

  @override
  void initState() {
    super.initState();
    _current = widget.watch;
    _actingAsCtrl.text = _current.currentOwner;
  }

  @override
  void dispose() {
    _newOwnerCtrl.dispose();
    _actingAsCtrl.dispose();
    _nfcPayloadCtrl.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _transfer() async {
    if (_busy) return;
    final newOwner = _newOwnerCtrl.text.trim();
    final actingAs = _actingAsCtrl.text.trim();
    if (newOwner.isEmpty) {
      _toast('Enter the new owner name.');
      return;
    }
    if (actingAs.isEmpty) {
      _toast('Enter who you are acting as (current owner).');
      return;
    }

    setState(() => _busy = true);
    try {
      final json = await _watchesApi.transfer(
        watchId: _current.watchId,
        newOwner: newOwner,
        actingAs: actingAs,
      );
      final updated = WatchSummary.fromJson(json);
      setState(() {
        _current = updated;
        _actingAsCtrl.text = updated.currentOwner;
      });
      _toast('Owner updated.');
    } on ApiException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyTap() async {
    if (_busy) return;
    final payload = _nfcPayloadCtrl.text;
    if (payload.trim().isEmpty) {
      _toast('Paste the NFC payload (or any text) to verify.');
      return;
    }
    setState(() => _busy = true);
    try {
      final nfcResponse = HashUtils.nfcResponseHash(payload);
      final res = await _nfcApi.verifyTap(
        watchId: _current.watchId,
        nfcResponse: nfcResponse,
        readCounter: DateTime.now().millisecondsSinceEpoch,
        deviceContext: 'app',
        approxLocation: '',
      );
      final ok = res['authentic'] == true;
      _toast(ok ? 'Authentic' : 'Not authentic');
    } on ApiException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Watch details')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: ListView(
          children: [
            Text('Watch ID: ${_current.watchId}'),
            const SizedBox(height: 6),
            Text('Model: ${_current.model}'),
            Text('Serial: ${_current.serialNo}'),
            Text('Owner: ${_current.currentOwner}'),
            Text('Status: ${_current.supplyChainStatus}'),
            const Divider(height: 32),

            const Text('Transfer', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _newOwnerCtrl,
              decoration: const InputDecoration(labelText: 'New owner'),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _actingAsCtrl,
              decoration: const InputDecoration(labelText: 'Acting as (current owner)'),
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _busy ? null : _transfer,
              child: Text(_busy ? 'Working…' : 'Transfer'),
            ),

            const Divider(height: 32),
            const Text('Verify NFC tap', style: TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 8),
            TextField(
              controller: _nfcPayloadCtrl,
              decoration: const InputDecoration(
                labelText: 'NFC payload (text)',
                hintText: 'Paste scanned payload here',
              ),
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: _busy ? null : _verifyTap,
              child: Text(_busy ? 'Working…' : 'Verify tap'),
            ),
          ],
        ),
      ),
    );
  }
}

