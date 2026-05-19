import 'package:flutter/material.dart';

import '../api/api_exception.dart';
import '../api/auth_api.dart';
import '../api/watches_api.dart';
import '../core/partner_role.dart';
import '../models/watch_summary.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import '../widgets/luxury_background.dart';
import 'mint_page.dart';
import 'place_order_page.dart';
import 'partner_watch_detail_page.dart';

class PartnerWatchesPage extends StatefulWidget {
  const PartnerWatchesPage({super.key, required this.role});

  final PartnerRole role;

  @override
  State<PartnerWatchesPage> createState() => _PartnerWatchesPageState();
}

class _PartnerWatchesPageState extends State<PartnerWatchesPage> {
  final _api = WatchesApi();
  late Future<List<WatchSummary>> _future;

  void _reload() {
    setState(() {
      _future = widget.role == PartnerRole.manufacturer ? _api.list() : _api.mine();
    });
  }

  @override
  void initState() {
    super.initState();
    _future = widget.role == PartnerRole.manufacturer ? _api.list() : _api.mine();
  }

  @override
  Widget build(BuildContext context) {
    final canMint = widget.role == PartnerRole.manufacturer;
    final canOrder = widget.role == PartnerRole.retailer;
    return Scaffold(
      extendBodyBehindAppBar: false,
      appBar: AppBar(
        title: Text('${widget.role.label} • Watches'),
        actions: [
          IconButton(
            onPressed: _reload,
            icon: const Icon(Icons.refresh),
            tooltip: 'Refresh',
          ),
          if (canOrder)
            TextButton(
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (_) => const PlaceOrderPage()));
              },
              child: const Text('Order'),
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
      floatingActionButton: canMint
          ? FloatingActionButton(
              onPressed: () async {
                final minted = await Navigator.push<WatchSummary>(
                  context,
                  MaterialPageRoute(builder: (_) => const MintPage()),
                );
                if (minted != null && mounted) {
                  _reload();
                }
              },
              backgroundColor: AppColors.gold,
              foregroundColor: Colors.white,
              child: const Icon(Icons.add_rounded),
            )
          : null,
      body: LuxuryBackground(
        child: FutureBuilder<List<WatchSummary>>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: AppColors.gold));
            }
            if (snap.hasError) {
              final msg = snap.error is ApiException ? (snap.error as ApiException).message : 'Failed to load watches.';
              return Center(child: Text(msg));
            }
            final items = snap.data ?? const <WatchSummary>[];
            if (items.isEmpty) {
              return Center(
                child: Text(
                  'No watches found.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                ),
              );
            }
            return ListView.builder(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 22),
              itemCount: items.length,
              itemBuilder: (context, i) {
                final w = items[i];
                return Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: GlassCard(
                    padding: const EdgeInsets.all(14),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(16),
                      onTap: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (_) => PartnerWatchDetailPage(role: widget.role, watch: w),
                          ),
                        );
                      },
                      child: Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(16),
                              border: Border.all(color: AppColors.glassBorder),
                              color: AppColors.surfaceMuted,
                            ),
                            child: const Icon(Icons.watch_rounded, color: AppColors.gold),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  w.model.isEmpty ? '(no model)' : w.model,
                                  style: const TextStyle(fontWeight: FontWeight.w800),
                                ),
                                const SizedBox(height: 6),
                                Text(
                                  'Serial: ${w.serialNo}',
                                  style: const TextStyle(color: AppColors.textSecondary),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'Owner: ${w.currentOwner}',
                                  style: const TextStyle(color: AppColors.textSecondary),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: AppColors.glassBorder),
                              color: AppColors.surfaceMuted,
                            ),
                            child: Text(
                              w.supplyChainStatus,
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                color: AppColors.textPrimary,
                                letterSpacing: 0.2,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

