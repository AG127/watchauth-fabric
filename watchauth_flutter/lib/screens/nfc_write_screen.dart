import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../api/api_exception.dart';
import '../api/nfc_api.dart';
import '../core/nfc_service.dart';
import '../models/nfc_write_api_result.dart';
import '../theme/app_colors.dart';
import '../widgets/luxury_background.dart';
import '../widgets/nfc_animation.dart';
import '../widgets/primary_button.dart';

enum _WriteState { ready, writing, binding, success, error }

/// Manufacturer flow: auto-write payload to NFC tag and bind tagId on backend.
class NfcWriteScreen extends StatefulWidget {
  const NfcWriteScreen({
    super.key,
    required this.watchId,
    this.onBound,
    this.autoStart = true,
  });

  final String watchId;
  final void Function(NfcWriteApiResult bound)? onBound;
  final bool autoStart;

  static Route<void> route({
    required String watchId,
    void Function(NfcWriteApiResult bound)? onBound,
    bool autoStart = true,
  }) {
    return PageRouteBuilder<void>(
      settings: const RouteSettings(name: 'NfcWrite'),
      transitionDuration: const Duration(milliseconds: 280),
      reverseTransitionDuration: const Duration(milliseconds: 220),
      pageBuilder: (context, animation, secondaryAnimation) {
        return NfcWriteScreen(watchId: watchId, onBound: onBound, autoStart: autoStart);
      },
      transitionsBuilder: (context, animation, secondaryAnimation, child) {
        final curved =
            CurvedAnimation(parent: animation, curve: Curves.easeOutCubic, reverseCurve: Curves.easeInCubic);
        return FadeTransition(
          opacity: curved,
          child: SlideTransition(
            position: Tween<Offset>(begin: const Offset(0, 0.04), end: Offset.zero).animate(curved),
            child: child,
          ),
        );
      },
    );
  }

  @override
  State<NfcWriteScreen> createState() => _NfcWriteScreenState();
}

class _NfcWriteScreenState extends State<NfcWriteScreen> {
  final _api = NfcApi();

  _WriteState _state = _WriteState.ready;
  String _message = '';
  String? _error;
  NfcWriteApiResult? _bound;

  @override
  void initState() {
    super.initState();
    _message = 'Preparing NFC write…';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (widget.autoStart) {
        _start();
      } else {
        setState(() {
          _state = _WriteState.ready;
          _message = 'Ready to write.';
        });
      }
    });
  }

  void _toast(String msg) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
  }

  Future<void> _start() async {
    if (_state == _WriteState.writing || _state == _WriteState.binding) return;

    final availability = await NfcService.availabilityError();
    if (!mounted) return;
    if (availability != null) {
      setState(() {
        _state = _WriteState.error;
        _error = availability;
        _message = 'NFC not available.';
      });
      return;
    }

    setState(() {
      _state = _WriteState.writing;
      _error = null;
      _message = 'Hold the phone near the NFC tag to write…';
    });

    try {
      final prep = await _api.prepareOrRegisterWrite(
        watchId: widget.watchId,
        userRole: 'MANUFACTURER',
      );

      if (!mounted) return;
      final payload = prep.payload;
      if (payload.trim().isEmpty) {
        throw Exception('Backend did not provide a payload to write.');
      }

      final outcome = await NfcService.writeWatchId(payload);
      if (!mounted) return;

      // User-facing confirmation *right after* the tag write succeeds (before backend binding).
      _toast('Payload written to NFC tag.');
      HapticFeedback.lightImpact();
      setState(() {
        _state = _WriteState.binding;
        _message = 'Payload written. Binding tag to unit…';
      });

      final bound = await _api.prepareOrRegisterWrite(
        watchId: widget.watchId,
        userRole: 'MANUFACTURER',
        tagId: outcome.tagId,
        payload: outcome.payload,
      );
      if (!mounted) return;

      setState(() {
        _state = _WriteState.success;
        _bound = bound;
        _message = bound.message ?? 'NFC tag written and bound successfully.';
      });
      HapticFeedback.mediumImpact();
      _toast('Payload written and tag bound.');
      widget.onBound?.call(bound);
    } on ApiException catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _WriteState.error;
        _error = e.message;
        _message = 'Failed.';
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _state = _WriteState.error;
        _error = e.toString().replaceFirst('Exception: ', '');
        _message = 'Failed.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final busy = _state == _WriteState.writing || _state == _WriteState.binding;
    final success = _state == _WriteState.success;
    final error = _state == _WriteState.error;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Write NFC tag'),
        automaticallyImplyLeading: !busy,
      ),
      body: LuxuryBackground(
        child: SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(22, 14, 22, 22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  'Bind unit to NFC tag',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  'This writes the unit payload to the tag and registers the tag ID on-chain for customer verification.',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 18),
                Expanded(
                  child: Center(
                    child: busy
                        ? const NfcPulseAnimation(size: 150)
                        : Icon(
                            success
                                ? Icons.check_circle_rounded
                                : error
                                    ? Icons.error_rounded
                                    : Icons.nfc_rounded,
                            size: 96,
                            color: success
                                ? AppColors.success
                                : error
                                    ? AppColors.danger
                                    : AppColors.gold,
                          ),
                  ),
                ),
                Text(
                  _message,
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 10),
                if (_error != null && _error!.trim().isNotEmpty)
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: AppColors.textSecondary),
                  ),
                if (_bound?.tagId != null && _bound!.tagId!.trim().isNotEmpty) ...[
                  const SizedBox(height: 12),
                  Text(
                    'Tag ID: ${_bound!.tagId}',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                  ),
                ],
                if (_bound?.payload != null && _bound!.payload.trim().isNotEmpty) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Payload: ${_bound!.payload}',
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: AppColors.textSecondary),
                  ),
                ],
                const SizedBox(height: 18),
                if (success)
                  PrimaryButton(
                    label: 'Done',
                    icon: Icons.check_rounded,
                    onPressed: () => Navigator.pop(context),
                  )
                else
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: busy
                              ? null
                              : () {
                                  Navigator.pop(context);
                                },
                          icon: const Icon(Icons.close_rounded),
                          label: const Text('Cancel'),
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: PrimaryButton(
                          label: busy ? 'Working…' : (error ? 'Retry' : 'Start'),
                          icon: Icons.nfc_rounded,
                          loading: busy,
                          onPressed: busy
                              ? null
                              : () async {
                                  _toast('Hold near the NFC tag.');
                                  await _start();
                                },
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

