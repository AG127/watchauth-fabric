import 'package:flutter/material.dart';

import '../api/api_exception.dart';
import '../api/auth_api.dart';
import '../api/nfc_api.dart';
import '../api/watches_api.dart';
import '../core/hash_utils.dart';
import '../screens/nfc_result_screen.dart';
import '../screens/nfc_scan_screen.dart';
import '../models/watch_summary.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import '../widgets/luxury_background.dart';
import '../widgets/primary_button.dart';

class CustomerHomePage extends StatefulWidget {
  const CustomerHomePage({super.key});

  @override
  State<CustomerHomePage> createState() => _CustomerHomePageState();
}

class _CustomerHomePageState extends State<CustomerHomePage> {
  final _nfcApi = NfcApi();
  final _watchesApi = WatchesApi();
  final _watchIdCtrl = TextEditingController();
  final _payloadCtrl = TextEditingController();
  bool _busy = false;
  late Future<List<WatchSummary>> _mine;

  @override
  void initState() {
    super.initState();
    _mine = _watchesApi.mine();
  }

  void _reloadMine() {
    setState(() {
      _mine = _watchesApi.mine();
    });
  }

  @override
  void dispose() {
    _watchIdCtrl.dispose();
    _payloadCtrl.dispose();
    super.dispose();
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _verify() async {
    if (_busy) return;
    final watchId = _watchIdCtrl.text.trim();
    final payload = _payloadCtrl.text.trim();
    if (watchId.isEmpty) {
      _toast('Enter the watch ID.');
      return;
    }
    if (payload.isEmpty) {
      _toast('Paste the NFC payload (or any text).');
      return;
    }

    setState(() => _busy = true);
    try {
      final res = await _nfcApi.verifyTap(
        watchId: watchId,
        nfcResponse: HashUtils.nfcResponseHash(payload),
        readCounter: DateTime.now().millisecondsSinceEpoch,
        deviceContext: 'customer_app',
        approxLocation: '',
      );
      final ok = res['authentic'] == true;
      if (!mounted) return;
      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (_) => NfcResultScreen(
            authentic: ok,
            title: ok ? 'Authentic watch' : 'Counterfeit suspected',
            subtitle: ok
                ? 'This NFC verification matches ledger provenance.'
                : 'Verification failed. Do not proceed with the transaction.',
          ),
        ),
      );
    } on ApiException catch (e) {
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _openScanModal() async {
    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'NFC scan',
      barrierColor: Colors.black.withValues(alpha: 0.25),
      transitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, animation, secondaryAnimation) {
        return Center(
          child: Padding(
            padding: const EdgeInsets.all(18),
            child: GlassCard(
              borderRadius: 26,
              padding: const EdgeInsets.all(18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Text(
                        'Simulate NFC scan',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      const Spacer(),
                      IconButton(
                        onPressed: () => Navigator.pop(context),
                        icon: const Icon(Icons.close_rounded),
                        color: AppColors.textPrimary,
                        tooltip: 'Close',
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  _PulseScan(),
                  const SizedBox(height: 14),
                  TextField(
                    controller: _watchIdCtrl,
                    decoration: const InputDecoration(
                      labelText: 'Watch ID',
                      prefixIcon: Icon(Icons.qr_code_2_rounded),
                    ),
                    textInputAction: TextInputAction.next,
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: _payloadCtrl,
                    maxLines: 3,
                    decoration: const InputDecoration(
                      labelText: 'NFC payload (text)',
                      hintText: 'Paste scanned payload here',
                      prefixIcon: Icon(Icons.nfc_rounded),
                    ),
                  ),
                  const SizedBox(height: 14),
                  PrimaryButton(
                    label: 'Verify',
                    icon: Icons.shield_outlined,
                    loading: _busy,
                    onPressed: _busy
                        ? null
                        : () async {
                            Navigator.pop(context);
                            await _verify();
                          },
                  ),
                ],
              ),
            ),
          ),
        );
      },
      transitionBuilder: (context, animation, secondaryAnimation, child) {
        final curved =
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 0.06), end: Offset.zero).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: false,
      appBar: AppBar(
        title: const Text('Customer'),
        actions: [
          IconButton(
            onPressed: _busy ? null : _reloadMine,
            icon: const Icon(Icons.refresh_rounded),
            tooltip: 'Refresh',
          ),
          TextButton(
            onPressed: () async {
              await AuthApi().logout();
              if (!context.mounted) return;
              Navigator.pushNamedAndRemoveUntil(context, '/', (_) => false);
            },
            child: const Text('Logout'),
          ),
        ],
      ),
      body: LuxuryBackground(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
          child: ListView(
            children: [
              Text('My Watches', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                'Watches you have purchased.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              FutureBuilder<List<WatchSummary>>(
                future: _mine,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(child: Padding(padding: EdgeInsets.all(10), child: CircularProgressIndicator()));
                  }
                  if (snap.hasError) {
                    final msg = snap.error is ApiException ? (snap.error as ApiException).message : 'Failed to load.';
                    return GlassCard(child: Text(msg));
                  }
                  final items = snap.data ?? const <WatchSummary>[];
                  if (items.isEmpty) {
                    return GlassCard(
                      child: Text(
                        'No purchased watches yet.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                      ),
                    );
                  }
                  return Column(
                    children: items
                        .map(
                          (w) => Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: GlassCard(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.stretch,
                                children: [
                                  Row(
                                    children: [
                                      const Icon(Icons.watch_rounded, color: AppColors.gold),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              w.model.isEmpty ? '(no model)' : w.model,
                                              style: const TextStyle(fontWeight: FontWeight.w800),
                                            ),
                                            const SizedBox(height: 4),
                                            Text(
                                              'Serial: ${w.serialNo}',
                                              style: const TextStyle(color: AppColors.textSecondary),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  PrimaryButton(
                                    label: 'Scan NFC (this watch)',
                                    icon: Icons.nfc_rounded,
                                    onPressed: () => Navigator.push(
                                      context,
                                      MaterialPageRoute<void>(builder: (_) => const NfcScanScreen()),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        )
                        .toList(),
                  );
                },
              ),
              const SizedBox(height: 18),
              Text('NFC Verification', style: Theme.of(context).textTheme.titleLarge),
              const SizedBox(height: 8),
              Text(
                'Scan any watch to verify provenance on-chain.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        const Icon(Icons.nfc_rounded, color: AppColors.gold),
                        const SizedBox(width: 10),
                        Text('Ready to scan', style: Theme.of(context).textTheme.titleMedium),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      'Use your phone’s NFC to read the watch tag, or enter details manually.',
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                    ),
                    const SizedBox(height: 16),
                    PrimaryButton(
                      label: 'Scan any watch (NFC)',
                      icon: Icons.nfc_rounded,
                      loading: _busy,
                      onPressed: _busy
                          ? null
                          : () => Navigator.push(
                                context,
                                MaterialPageRoute<void>(builder: (_) => const NfcScanScreen()),
                              ),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.center,
                      child: TextButton(
                        onPressed: _busy ? null : _openScanModal,
                        child: const Text('Manual verification'),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        Expanded(
                          child: _statusButton(
                            label: 'Authentic',
                            color: AppColors.success,
                            icon: Icons.verified_rounded,
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: _statusButton(
                            label: 'Counterfeit',
                            color: AppColors.danger,
                            icon: Icons.warning_rounded,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _statusButton({required String label, required Color color, required IconData icon}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.borderLight),
        color: AppColors.surfaceMuted,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, size: 18, color: color.withValues(alpha: 0.85)),
          const SizedBox(width: 10),
          Text(label, style: const TextStyle(fontWeight: FontWeight.w600, color: AppColors.textPrimary)),
        ],
      ),
    );
  }
}

class _PulseScan extends StatefulWidget {
  @override
  State<_PulseScan> createState() => _PulseScanState();
}

class _PulseScanState extends State<_PulseScan> with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500))
    ..repeat();

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 110,
      child: Center(
        child: AnimatedBuilder(
          animation: _c,
          builder: (context, _) {
            final t = _c.value;
            final scale = 0.82 + (t * 0.28);
            final opacity = (1 - t).clamp(0.0, 1.0);
            return Stack(
              alignment: Alignment.center,
              children: [
                Transform.scale(
                  scale: scale,
                  child: Opacity(
                    opacity: opacity * 0.35,
                    child: Container(
                      width: 86,
                      height: 86,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        border: Border.all(color: AppColors.gold.withValues(alpha: 0.8), width: 2),
                      ),
                    ),
                  ),
                ),
                Container(
                  width: 64,
                  height: 64,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: AppColors.surfaceMuted,
                    border: Border.all(color: AppColors.borderLight),
                  ),
                  child: const Icon(Icons.nfc_rounded, color: AppColors.gold, size: 30),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

