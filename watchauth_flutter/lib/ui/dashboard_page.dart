import 'package:flutter/material.dart';

import '../api/api_exception.dart';
import '../api/watches_api.dart';
import '../core/partner_role.dart';
import '../models/watch_summary.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import '../widgets/luxury_background.dart';
import '../widgets/primary_button.dart';
import '../screens/nfc_scan_screen.dart';
import 'mint_page.dart';
import 'partner_watches_page.dart';

/// Optional premium dashboard layer.
///
/// Important: This does NOT change backend logic. It only routes to existing
/// pages/actions.
class DashboardPage extends StatefulWidget {
  const DashboardPage({super.key, required this.role});

  final String role; // 'CUSTOMER' or partner jwt role

  @override
  State<DashboardPage> createState() => _DashboardPageState();
}

class _DashboardPageState extends State<DashboardPage> {
  final _api = WatchesApi();
  late Future<List<WatchSummary>> _watches;

  @override
  void initState() {
    super.initState();
    _watches = _api.list();
  }

  @override
  Widget build(BuildContext context) {
    final isCustomer = widget.role.toUpperCase() == 'CUSTOMER';
    final partnerRole = isCustomer ? null : PartnerRoleX.fromJwt(widget.role);

    return Scaffold(
      extendBodyBehindAppBar: false,
      appBar: AppBar(
        title: const Text('Dashboard'),
      ),
      body: LuxuryBackground(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                isCustomer ? 'Customer overview' : '${partnerRole?.label ?? 'Partner'} overview',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 8),
              Text(
                'Luxury-grade visibility across the supply chain.',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
              ),
              const SizedBox(height: 16),
              FutureBuilder<List<WatchSummary>>(
                future: _watches,
                builder: (context, snap) {
                  final items = snap.data ?? const <WatchSummary>[];
                  final totalUnits = items.length;
                  final verified = items.where((w) => w.supplyChainStatus.isNotEmpty).length;
                  final alerts = 0; // backend does not expose alert count in current models
                  if (snap.hasError) {
                    final msg = snap.error is ApiException ? (snap.error as ApiException).message : 'Failed to load.';
                    return GlassCard(
                      child: Text(msg, style: Theme.of(context).textTheme.bodyMedium),
                    );
                  }
                  return Row(
                    children: [
                      Expanded(child: _metricCard('Total Units', '$totalUnits', Icons.watch_outlined)),
                      const SizedBox(width: 10),
                      Expanded(child: _metricCard('Verified', '$verified', Icons.verified_outlined)),
                      const SizedBox(width: 10),
                      Expanded(child: _metricCard('Alerts', '$alerts', Icons.warning_amber_rounded)),
                    ],
                  );
                },
              ),
              const SizedBox(height: 16),
              GlassCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text('Quick actions', style: Theme.of(context).textTheme.titleMedium),
                    const SizedBox(height: 12),
                    if (isCustomer) ...[
                      PrimaryButton(
                        label: 'Scan NFC',
                        icon: Icons.nfc_rounded,
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute<void>(builder: (_) => const NfcScanScreen()),
                        ),
                      ),
                    ] else ...[
                      PrimaryButton(
                        label: 'Create Unit',
                        icon: Icons.auto_awesome,
                        onPressed: partnerRole == PartnerRole.manufacturer
                            ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => const MintPage()))
                            : null,
                      ),
                      if (partnerRole == PartnerRole.manufacturer) ...[
                        const SizedBox(height: 10),
                        PrimaryButton(
                          label: 'Scan NFC Tag',
                          icon: Icons.nfc_rounded,
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute<void>(builder: (_) => const NfcScanScreen()),
                          ),
                        ),
                      ],
                      const SizedBox(height: 10),
                      PrimaryButton(
                        label: 'View Supply Chain',
                        icon: Icons.route_outlined,
                        onPressed: () => Navigator.push(
                          context,
                          MaterialPageRoute(builder: (_) => PartnerWatchesPage(role: partnerRole ?? PartnerRole.retailer)),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              const Spacer(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metricCard(String label, String value, IconData icon) {
    return GlassCard(
      padding: const EdgeInsets.all(14),
      borderRadius: 16,
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: AppColors.borderLight),
              color: AppColors.surfaceMuted,
            ),
            child: Icon(icon, color: AppColors.gold, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(color: AppColors.textSecondary, fontSize: 12)),
                const SizedBox(height: 4),
                Text(
                  value,
                  style: const TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: 18,
                    color: AppColors.textPrimary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

