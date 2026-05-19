import 'package:flutter/material.dart';

import '../api/api_exception.dart';
import '../api/nfc_api.dart';
import '../api/watches_api.dart';
import '../core/hash_utils.dart';
import '../core/nfc_service.dart';
import '../models/watch_summary.dart';
import '../screens/nfc_write_screen.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import '../widgets/luxury_background.dart';
import '../widgets/primary_button.dart';

class MintPage extends StatefulWidget {
  const MintPage({super.key});

  @override
  State<MintPage> createState() => _MintPageState();
}

class _MintPageState extends State<MintPage> {
  final _api = WatchesApi();
  final _nfcApi = NfcApi();
  final _serialCtrl = TextEditingController();
  final _modelCtrl = TextEditingController();
  final _hashCtrl = TextEditingController();
  bool _busy = false;
  bool _success = false;
  WatchSummary? _mintedWatch;
  String? _writeMessage;

  @override
  void dispose() {
    _serialCtrl.dispose();
    _modelCtrl.dispose();
    _hashCtrl.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  bool _is64HexNfcHash(String s) =>
      s.length == 64 && RegExp(r'^[0-9a-fA-F]{64}$').hasMatch(s);

  Future<void> _mint() async {
    if (_busy) return;
    final serial = _serialCtrl.text.trim();
    final model = _modelCtrl.text.trim();
    final hash = _hashCtrl.text.trim();
    if (serial.isEmpty || model.isEmpty || hash.isEmpty) {
      _toast('Fill all fields.');
      return;
    }
    final sanitized = HashUtils.sanitizeHex(hash);
    if (!_is64HexNfcHash(sanitized)) {
      _toast('NFC hash must be exactly 64 hexadecimal characters (0-9, a-f).');
      return;
    }
    setState(() => _busy = true);
    try {
      final j = await _api.mint(serialNo: serial, model: model, nfcHash: sanitized);
      final w = WatchSummary.fromJson(j);
      if (mounted) {
        setState(() {
          _success = true;
          _mintedWatch = w;
          _writeMessage = null;
        });
      }

      // Production UX: auto-write payload to NFC tag right after mint (mobile only).
      // This ensures customers can scan/verify immediately after manufacturing.
      if (mounted && NfcService.platformSupported) {
        await Navigator.push(
          context,
          NfcWriteScreen.route(
            watchId: w.watchId,
            onBound: (bound) {
              if (!mounted) return;
              setState(() {
                _writeMessage = bound.message ?? 'NFC tag written and bound successfully.';
              });
            },
          ),
        );
      }
    } on ApiException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _writeNfcTag() async {
    final watch = _mintedWatch;
    if (_busy || watch == null) return;
    setState(() {
      _busy = true;
      _writeMessage = 'Ready to write. Hold the phone near the NFC tag…';
    });
    try {
      final prep = await _nfcApi.prepareOrRegisterWrite(
        watchId: watch.watchId,
        userRole: 'MANUFACTURER',
      );
      final outcome = await NfcService.writeWatchId(prep.payload);
      final bound = await _nfcApi.prepareOrRegisterWrite(
        watchId: watch.watchId,
        userRole: 'MANUFACTURER',
        tagId: outcome.tagId,
        payload: outcome.payload,
      );
      if (!mounted) return;
      setState(() {
        _writeMessage = bound.message ?? 'NFC tag written successfully.';
      });
      _toast(_writeMessage!);
    } on ApiException catch (e) {
      _toast(e.message);
    } catch (e) {
      _toast(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _finishMint() {
    final watch = _mintedWatch;
    Navigator.pop(context, watch);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: false,
      appBar: AppBar(
        title: const Text('Create unit'),
      ),
      body: LuxuryBackground(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 20),
          child: ListView(
            children: [
              Text(
                'Mint a new watch unit',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _badge('Remaining units', 'N/A'),
                  const SizedBox(width: 10),
                  _badge('Role', 'MANUFACTURER'),
                ],
              ),
              const SizedBox(height: 16),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      'Unit details',
                      style: Theme.of(context).textTheme.titleMedium,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _modelCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Model Number',
                        prefixIcon: Icon(Icons.watch_outlined),
                      ),
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _serialCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Serial Number',
                        prefixIcon: Icon(Icons.confirmation_number_outlined),
                      ),
                      textInputAction: TextInputAction.next,
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      // Kept intact: backend field is still nfcHash.
                      controller: _hashCtrl,
                      decoration: const InputDecoration(
                        labelText: 'Warranty / NFC Hash (64 hex)',
                        hintText: 'Example: a1b2… (64 hex characters)',
                        prefixIcon: Icon(Icons.shield_outlined),
                      ),
                    ),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: _success ? 'Created' : 'Create Unit',
                      icon: _success ? Icons.check_circle_outline : Icons.auto_awesome,
                      loading: _busy,
                      onPressed: _busy ? null : _mint,
                    ),
                    if (_mintedWatch != null) ...[
                      const SizedBox(height: 12),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _writeNfcTag,
                        icon: const Icon(Icons.nfc_rounded),
                        label: const Text('Write NFC Tag'),
                      ),
                      const SizedBox(height: 10),
                      OutlinedButton.icon(
                        onPressed: _busy ? null : _finishMint,
                        icon: const Icon(Icons.check_rounded),
                        label: const Text('Done'),
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(height: 18),
              if (_mintedWatch != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GlassCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Created watch', style: Theme.of(context).textTheme.titleMedium),
                        const SizedBox(height: 10),
                        Text('Watch ID: ${_mintedWatch!.watchId}'),
                        const SizedBox(height: 6),
                        Text('Serial: ${_mintedWatch!.serialNo}'),
                        if (_writeMessage != null) ...[
                          const SizedBox(height: 10),
                          Text(
                            _writeMessage!,
                            style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                                  color: AppColors.success,
                                  fontWeight: FontWeight.w600,
                                ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: !_success
                    ? const SizedBox.shrink()
                    : Center(
                        key: const ValueKey('success'),
                        child: TweenAnimationBuilder<double>(
                          tween: Tween(begin: 0.7, end: 1),
                          duration: const Duration(milliseconds: 420),
                          curve: Curves.easeOutBack,
                          builder: (context, v, child) => Transform.scale(scale: v, child: child),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.borderLight),
                              color: AppColors.surfaceMuted,
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(Icons.check_circle, color: AppColors.success.withValues(alpha: 0.95)),
                                const SizedBox(width: 10),
                                Text(
                                  'Unit created successfully',
                                  style: Theme.of(context).textTheme.labelLarge,
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _badge(String label, String value) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: AppColors.borderLight),
          color: AppColors.surfaceMuted,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(label, style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary)),
            const SizedBox(height: 4),
            Text(value, style: Theme.of(context).textTheme.titleMedium?.copyWith(letterSpacing: 0.2)),
          ],
        ),
      ),
    );
  }
}

