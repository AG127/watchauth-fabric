import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../api/api_exception.dart';
import '../api/nfc_api.dart';
import '../core/jwt_utils.dart';
import '../core/nfc_service.dart';
import '../services/token_storage.dart';
import '../theme/app_colors.dart';
import '../widgets/luxury_background.dart';
import '../widgets/nfc_animation.dart';
import '../widgets/primary_button.dart';
import 'nfc_verify_result_screen.dart';

/// NFC read → {@code POST /api/nfc/verify} → [NfcVerifyResultScreen].
///
/// Allowed roles: **MANUFACTURER**, **CUSTOMER**, **RETAILER**, **DISTRIBUTOR** (JWT).
/// Others see **Access Denied** and pop.
class NfcScanScreen extends StatefulWidget {
  const NfcScanScreen({super.key});

  @override
  State<NfcScanScreen> createState() => _NfcScanScreenState();
}

class _NfcScanScreenState extends State<NfcScanScreen> {
  final _nfcApi = NfcApi();
  final _tokens = TokenStorage();

  bool _sessionActive = false;
  bool _apiBusy = false;
  bool _accessChecked = false;

  static bool _platformSupportsNfc() {
    return !kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.android || defaultTargetPlatform == TargetPlatform.iOS);
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _ensureRoleAccess());
  }

  Future<void> _ensureRoleAccess() async {
    final token = await _tokens.readAccessToken();
    final role = JwtUtils.claimString(token ?? '', 'role')?.trim().toUpperCase() ?? '';
    if (!mounted) return;
    if (role != 'MANUFACTURER' && role != 'CUSTOMER' && role != 'RETAILER' && role != 'DISTRIBUTOR') {
      await showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (ctx) => AlertDialog(
          title: const Text('Access Denied'),
          content: const Text('NFC verification is only available for Manufacturer, Distributor, Retailer and Customer accounts.'),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('OK'),
            ),
          ],
        ),
      );
      if (mounted) Navigator.pop(context);
      return;
    }
    setState(() => _accessChecked = true);
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _runVerify(String tagId, String userRole) async {
    setState(() => _apiBusy = true);
    try {
      final result = await _nfcApi.verifyNfcTag(tagId: tagId, userRole: userRole);
      if (!mounted) return;
      await Navigator.push(context, NfcVerifyResultScreen.route(result));
    } on ApiException catch (e) {
      if (!mounted) return;
      _toast(e.message);
    } finally {
      if (mounted) setState(() => _apiBusy = false);
    }
  }

  Future<void> _startNfcSession() async {
    if (!_accessChecked) return;

    final token = await _tokens.readAccessToken();
    final userRole = JwtUtils.claimString(token ?? '', 'role')?.trim().toUpperCase() ?? '';
    if (userRole != 'MANUFACTURER' && userRole != 'CUSTOMER' && userRole != 'RETAILER' && userRole != 'DISTRIBUTOR') {
      _toast('Access Denied');
      return;
    }
    if (!_platformSupportsNfc()) {
      _toast('NFC is only available on Android and iOS devices.');
      return;
    }

    setState(() => _sessionActive = true);
    try {
      final value = await NfcService.readPayloadOrTagId();
      if (kDebugMode) {
        // ignore: avoid_print
        print('NfcScanScreen: readPayloadOrTagId() -> "$value" (len=${value.length}) role=$userRole');
      }
      if (!mounted) return;
      await _runVerify(value, userRole);
    } catch (e) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('NfcScanScreen: start session error=$e');
      }
      if (mounted) _toast(e.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _sessionActive = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _sessionActive || _apiBusy;

    return Scaffold(
      appBar: AppBar(title: const Text('NFC scan')),
      body: LuxuryBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 8, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 12),
                Text(
                  'Scan NFC Tag',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.headlineSmall?.copyWith(
                        color: AppColors.textPrimary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                const SizedBox(height: 10),
                Text(
                  'Hold your phone near the watch',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodyLarge?.copyWith(color: AppColors.textSecondary),
                ),
                const Spacer(),
                if (_sessionActive || _apiBusy)
                  const Center(
                    child: Padding(
                      padding: EdgeInsets.only(bottom: 24),
                      child: CircularProgressIndicator(color: AppColors.gold),
                    ),
                  )
                else
                  const NfcPulseAnimation(size: 132),
                const Spacer(),
                PrimaryButton(
                  label: _apiBusy
                      ? 'Verifying…'
                      : _sessionActive
                          ? 'Reading tag…'
                          : 'Start NFC scan',
                  icon: Icons.nfc_rounded,
                  loading: busy,
                  onPressed: (!_accessChecked || busy) ? null : _startNfcSession,
                ),
                const SizedBox(height: 12),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
