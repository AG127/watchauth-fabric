import 'package:flutter/material.dart';

import '../api/api_exception.dart';
import '../api/watches_api.dart';
import '../core/hash_utils.dart';
import '../core/partner_role.dart';
import '../models/watch_summary.dart';
import '../theme/app_colors.dart';
import '../screens/nfc_scan_screen.dart';

enum _PartnerAction {
  proposeTransfer,
  confirmSeller,
  confirmReceiver,
  verifyTransferStatus,
  sellToCustomer,
  verifyTap,
}

extension on _PartnerAction {
  String get label {
    return switch (this) {
      _PartnerAction.proposeTransfer => 'Propose transfer',
      _PartnerAction.confirmSeller => 'Confirm transfer (seller)',
      _PartnerAction.confirmReceiver => 'Confirm transfer (receiver)',
      _PartnerAction.verifyTransferStatus => 'Verify transfer status',
      _PartnerAction.sellToCustomer => 'Sell to customer',
      _PartnerAction.verifyTap => 'Scan & verify (NFC)',
    };
  }
}

class PartnerWatchDetailPage extends StatefulWidget {
  const PartnerWatchDetailPage({super.key, required this.role, required this.watch});

  final PartnerRole role;
  final WatchSummary watch;

  @override
  State<PartnerWatchDetailPage> createState() => _PartnerWatchDetailPageState();
}

class _PartnerWatchDetailPageState extends State<PartnerWatchDetailPage> {
  final _watchesApi = WatchesApi();

  final _newOwnerCtrl = TextEditingController();
  final _actingAsCtrl = TextEditingController();
  final _nfcPayloadCtrl = TextEditingController();
  final _customerIdCtrl = TextEditingController();

  bool _busy = false;
  late WatchSummary _current;
  late _PartnerAction _action;

  @override
  void initState() {
    super.initState();
    _current = widget.watch;
    _actingAsCtrl.text = _prefillActingAs(widget.role, _current);
    _action = _defaultActionForRole(widget.role, _current);
  }

  /// Distributor receiver-confirm uses pending recipient id (e.g. DIST-001 or RET-001).
  String _prefillActingAs(PartnerRole role, WatchSummary watch) {
    final pending = (watch.pendingTransferTo ?? '').trim();
    if (role == PartnerRole.distributor && pending.isNotEmpty) {
      return pending;
    }
    return watch.currentOwner;
  }

  @override
  void dispose() {
    _newOwnerCtrl.dispose();
    _actingAsCtrl.dispose();
    _nfcPayloadCtrl.dispose();
    _customerIdCtrl.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  _PartnerAction _defaultActionForRole(PartnerRole role, WatchSummary watch) {
    final transferPending = watch.supplyChainStatus.toUpperCase() == 'DELIVERY_PENDING' ||
        (watch.pendingTransferTo ?? '').trim().isNotEmpty;
    return switch (role) {
      PartnerRole.manufacturer => _PartnerAction.proposeTransfer,
      PartnerRole.distributor => () {
          if (!transferPending) return _PartnerAction.proposeTransfer;
          final owner = watch.currentOwner.trim().toUpperCase();
          // Inbound from manufacturer: accept as receiver first.
          if (owner.startsWith('MFR')) return _PartnerAction.confirmReceiver;
          // Outbound to retailer: confirm seller, then receiver (actingAs = pending id).
          return _PartnerAction.confirmSeller;
        }(),
      PartnerRole.retailer => _PartnerAction.sellToCustomer,
    };
  }

  List<_PartnerAction> _actionsForRole(PartnerRole role) {
    // Keep it simple: show only actions this role is expected to perform.
    // (Backend may not enforce; UI still guides users.)
    return switch (role) {
      PartnerRole.manufacturer => const [
          _PartnerAction.proposeTransfer,
          _PartnerAction.confirmSeller,
          _PartnerAction.verifyTransferStatus,
          _PartnerAction.verifyTap,
        ],
      // Distributor: receive from manufacturer, transfer to retailer, confirm seller + receiver.
      PartnerRole.distributor => const [
          _PartnerAction.proposeTransfer,
          _PartnerAction.confirmSeller,
          _PartnerAction.confirmReceiver,
          _PartnerAction.verifyTransferStatus,
        ],
      // Retailer: sell only (distributor completes transfer confirmations on chain).
      PartnerRole.retailer => const [
          _PartnerAction.verifyTransferStatus,
          _PartnerAction.sellToCustomer,
        ],
    };
  }

  Future<void> _proposeTransfer() async {
    if (_busy) return;
    final newOwner = _newOwnerCtrl.text.trim();
    final actingAs = _actingAsCtrl.text.trim();
    if (newOwner.isEmpty) return _toast('Enter the next owner.');
    if (actingAs.isEmpty) return _toast('Enter who you are acting as (current owner).');

    setState(() => _busy = true);
    try {
      final json = await _watchesApi.proposeDualOrgTransfer(
        watchId: _current.watchId,
        newOwner: newOwner,
        actingAs: actingAs,
      );
      final updated = WatchSummary.fromJson(json);
      setState(() {
        _current = updated;
        _actingAsCtrl.text = updated.currentOwner;
      });
      _toast('Transfer proposed.');
    } on ApiException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmSeller() async {
    if (_busy) return;
    final actingAs = _actingAsCtrl.text.trim();
    if (actingAs.isEmpty) return _toast('Enter who you are acting as (current owner).');

    setState(() => _busy = true);
    try {
      final json = await _watchesApi.confirmSeller(watchId: _current.watchId, actingAs: actingAs);
      final updated = WatchSummary.fromJson(json);
      setState(() {
        _current = updated;
        _actingAsCtrl.text = updated.currentOwner;
      });
      _toast('Seller confirmed.');
    } on ApiException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _confirmReceiver() async {
    if (_busy) return;
    final actingAs = _actingAsCtrl.text.trim();
    if (actingAs.isEmpty) return _toast('Enter who you are acting as (receiver).');

    setState(() => _busy = true);
    try {
      final json = await _watchesApi.confirmReceiver(watchId: _current.watchId, actingAs: actingAs);
      final updated = WatchSummary.fromJson(json);
      setState(() {
        _current = updated;
        _actingAsCtrl.text = _prefillActingAs(widget.role, updated);
        if (widget.role == PartnerRole.distributor) {
          _action = _defaultActionForRole(widget.role, updated);
        }
      });
      _toast('Receiver confirmed.');
    } on ApiException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _verifyTap() async {
    if (_busy) return;
    // Production UX: Scan NFC tag and verify automatically (no manual payload paste).
    await Navigator.push(context, MaterialPageRoute<void>(builder: (_) => const NfcScanScreen()));
  }

  Future<void> _sellToCustomer() async {
    if (_busy) return;
    final customerId = _customerIdCtrl.text.trim();
    final actingAs = _actingAsCtrl.text.trim();
    if (customerId.isEmpty) return _toast('Enter the customer ID.');
    if (actingAs.isEmpty) return _toast('Enter who you are acting as (retailer/current owner).');

    if (_current.supplyChainStatus.toUpperCase() == 'SOLD') {
      return _toast('This watch is already sold.');
    }
    final pending = (_current.pendingTransferTo ?? '').trim();
    if (pending.isNotEmpty || _current.supplyChainStatus.toUpperCase() == 'DELIVERY_PENDING') {
      return _toast(
        pending.isEmpty
            ? 'Distributor must finish the transfer (seller + receiver confirm) before you can sell.'
            : 'Transfer to $pending is pending. Ask the distributor to confirm seller and receiver.',
      );
    }
    if (actingAs != _current.currentOwner) {
      return _toast('Acting as must match owner (${_current.currentOwner}).');
    }

    setState(() => _busy = true);
    try {
      final hash = HashUtils.sha256Hex(customerId);
      final json = await _watchesApi.soldToCustomer(
        watchId: _current.watchId,
        customerIdHash: hash,
        actingAs: actingAs,
        saleTimestampIso: DateTime.now().toIso8601String(),
      );
      final updated = WatchSummary.fromJson(json);
      setState(() {
        _current = updated;
        _actingAsCtrl.text = updated.currentOwner;
      });
      _toast('Marked as sold.');
    } on ApiException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showTransferStatus() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final res = await _watchesApi.dualOrgStatus(watchId: _current.watchId);
      final currentOwner = (res['currentOwner'] ?? '').toString();
      final pending = (res['pendingTransferTo'] ?? '').toString();
      // Be defensive about response keys; earlier contract/backends may have used different names.
      final seller = (res['sellerConfirmed'] ?? res['sellerTransferConfirmed']) == true;
      final receiver = (res['receiverConfirmed'] ?? res['receiverTransferConfirmed']) == true;
      final sc = (res['supplyChainStatus'] ?? '').toString();

      if (!mounted) return;
      await showDialog<void>(
        context: context,
        builder: (_) => AlertDialog(
          title: const Text('Transfer status'),
          content: Text(
            'Current owner: $currentOwner\n'
            'Pending to: ${pending.isEmpty ? '(none)' : pending}\n'
            'Seller confirmed: $seller\n'
            'Receiver confirmed: $receiver\n'
            'Supply chain status: $sc',
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text('OK')),
          ],
        ),
      );
    } on ApiException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final actions = _actionsForRole(widget.role);

    return Scaffold(
      appBar: AppBar(title: Text('${widget.role.label} • Watch')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.primaryContainer,
                          borderRadius: BorderRadius.circular(14),
                        ),
                        child: Icon(Icons.watch, color: Theme.of(context).colorScheme.onPrimaryContainer),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              _current.model.isEmpty ? '(no model)' : _current.model,
                              style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16),
                            ),
                            const SizedBox(height: 4),
                            Text('Serial: ${_current.serialNo}', style: const TextStyle(color: AppColors.textSecondary)),
                          ],
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                        decoration: BoxDecoration(
                          color: Theme.of(context).colorScheme.secondaryContainer,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _current.supplyChainStatus,
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color: Theme.of(context).colorScheme.onSecondaryContainer,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text('Owner: ${_current.currentOwner}', style: const TextStyle(color: AppColors.textPrimary)),
                  const SizedBox(height: 6),
                  Text(
                    'Watch ID: ${_current.watchId}',
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
          ),

          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('What do you want to do?', style: TextStyle(fontWeight: FontWeight.w800)),
                  const SizedBox(height: 10),
                  DropdownButtonFormField<_PartnerAction>(
                    initialValue: _action,
                    items: actions.map((a) => DropdownMenuItem(value: a, child: Text(a.label))).toList(),
                    onChanged: _busy ? null : (v) => setState(() => _action = v ?? _action),
                  ),
                ],
              ),
            ),
          ),

          const SizedBox(height: 4),

            if (_action == _PartnerAction.proposeTransfer) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Propose transfer', style: TextStyle(fontWeight: FontWeight.w800)),
                      if (widget.role == PartnerRole.distributor) ...[
                        const SizedBox(height: 8),
                        Text(
                          'To send to a retailer, set next owner to their id (e.g. RET-001), then confirm seller and receiver as distributor.',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      TextField(
                        controller: _newOwnerCtrl,
                        decoration: InputDecoration(
                          labelText: 'Next owner (newOwner)',
                          hintText: widget.role == PartnerRole.distributor ? 'RET-001' : 'DIST-001',
                        ),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _actingAsCtrl,
                        decoration: const InputDecoration(labelText: 'Acting as (current owner)'),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _busy ? null : _proposeTransfer,
                          child: Text(_busy ? 'Working…' : 'Propose transfer'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            if (_action == _PartnerAction.confirmSeller) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Confirm transfer (seller)', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _actingAsCtrl,
                        decoration: const InputDecoration(labelText: 'Acting as (seller/current owner)'),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _busy ? null : _confirmSeller,
                          child: Text(_busy ? 'Working…' : 'Confirm seller'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            if (_action == _PartnerAction.confirmReceiver) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Confirm transfer (receiver)', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      if ((_current.pendingTransferTo ?? '').trim().isNotEmpty)
                        Text(
                          'Use pending recipient: ${_current.pendingTransferTo}',
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.onSurfaceVariant,
                            fontSize: 13,
                          ),
                        ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _actingAsCtrl,
                        decoration: InputDecoration(
                          labelText: 'Acting as (receiver)',
                          hintText: (_current.pendingTransferTo ?? '').trim().isNotEmpty
                              ? _current.pendingTransferTo
                              : _current.currentOwner,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _busy ? null : _confirmReceiver,
                          child: Text(_busy ? 'Working…' : 'Confirm receiver'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            if (_action == _PartnerAction.verifyTransferStatus) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Verify transfer', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _busy ? null : _showTransferStatus,
                          child: Text(_busy ? 'Working…' : 'Show status'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            if (_action == _PartnerAction.sellToCustomer) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Sell to customer', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 8),
                      Text(
                        'Sell only after the distributor completed transfer to you (Owner matches your retailer id, no pending transfer).',
                        style: TextStyle(color: Theme.of(context).colorScheme.onSurfaceVariant, fontSize: 13),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _customerIdCtrl,
                        decoration: const InputDecoration(labelText: 'Customer ID'),
                      ),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _actingAsCtrl,
                        decoration: InputDecoration(
                          labelText: 'Acting as (must match owner)',
                          hintText: _current.currentOwner,
                        ),
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _busy ? null : _sellToCustomer,
                          child: Text(_busy ? 'Working…' : 'Mark sold'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],

            if (_action == _PartnerAction.verifyTap) ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Verify NFC tap', style: TextStyle(fontWeight: FontWeight.w800)),
                      const SizedBox(height: 10),
                      TextField(
                        controller: _nfcPayloadCtrl,
                        decoration: const InputDecoration(
                          labelText: 'NFC payload (text)',
                          hintText: 'Paste scanned payload here',
                        ),
                        maxLines: 3,
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        child: FilledButton(
                          onPressed: _busy ? null : _verifyTap,
                          child: Text(_busy ? 'Working…' : 'Verify tap'),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
        ],
      ),
    );
  }
}

