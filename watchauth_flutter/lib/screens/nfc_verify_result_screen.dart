import 'package:flutter/material.dart';

import '../models/nfc_verify_api_result.dart';
import '../widgets/luxury_background.dart';
import '../widgets/primary_button.dart';
import '../widgets/result_card.dart';

/// Full-screen result after {@code /api/nfc/verify} (uses [ResultCard]).
class NfcVerifyResultScreen extends StatelessWidget {
  const NfcVerifyResultScreen({super.key, required this.result});

  final NfcVerifyApiResult result;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Verification')),
      body: LuxuryBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (result.isAuthentic)
                ResultCard.authentic(
                  watchId: result.watchId ?? '—',
                  brand: result.brand ?? '—',
                  model: result.model ?? '—',
                  owner: result.owner ?? '—',
                  timestamp: result.timestamp ?? '—',
                )
              else
                ResultCard.counterfeit(),
              const SizedBox(height: 24),
              PrimaryButton(
                label: 'Done',
                icon: Icons.check_rounded,
                onPressed: () => Navigator.pop(context),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// Fade transition from scan flow.
  static Route<void> route(NfcVerifyApiResult result) {
    return PageRouteBuilder<void>(
      settings: const RouteSettings(name: 'NfcVerifyResult'),
      transitionDuration: const Duration(milliseconds: 340),
      reverseTransitionDuration: const Duration(milliseconds: 280),
      pageBuilder: (context, animation, secondaryAnimation) {
        return NfcVerifyResultScreen(result: result);
      },
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        return FadeTransition(opacity: CurvedAnimation(parent: animation, curve: Curves.easeOut), child: child);
      },
    );
  }
}
