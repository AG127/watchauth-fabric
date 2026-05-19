import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';

import '../api/api_exception.dart';
import '../api/auth_api.dart';
import '../core/app_api_config.dart';
import '../core/jwt_utils.dart';
import '../core/partner_role.dart';
import 'customer_home_page.dart';
import 'partner_watches_page.dart';
import '../theme/app_colors.dart';
import '../widgets/glass_card.dart';
import '../widgets/luxury_background.dart';
import '../widgets/primary_button.dart';
import '../widgets/role_toggle_switch.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {
  final _customerFormKey = GlobalKey<FormState>();
  final _partnerFormKey = GlobalKey<FormState>();
  final _apiBaseCtrl = TextEditingController();
  final _userCtrl = TextEditingController();
  final _passCtrl = TextEditingController();
  final _adminNameCtrl = TextEditingController();

  bool _loading = false;
  bool _showPassword = false;
  PartnerRole _selectedPartnerRole = PartnerRole.manufacturer;
  int _modeIndex = 0; // 0 customer, 1 partner

  @override
  void initState() {
    super.initState();
    _apiBaseCtrl.text = AppApiConfig.serverUrlFieldText;
    _apiBaseCtrl.addListener(() {
      if (mounted) setState(() {});
    });
  }

  Future<void> _clearApiOverride() async {
    _apiBaseCtrl.clear();
    await AppApiConfig.applyServerUrlOverride('');
    if (mounted) setState(() {});
  }

  void _useUsbBackendUrl() {
    _apiBaseCtrl.text = 'http://127.0.0.1:8080';
    setState(() {});
  }

  @override
  void dispose() {
    _apiBaseCtrl.dispose();
    _userCtrl.dispose();
    _passCtrl.dispose();
    _adminNameCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit({required bool isCustomer}) async {
    if (_loading) return;
    final key = isCustomer ? _customerFormKey : _partnerFormKey;
    if (!(key.currentState?.validate() ?? false)) return;
    final ok = await AppApiConfig.applyServerUrlOverride(_apiBaseCtrl.text);
    if (!ok) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
            'Invalid API URL. Example: https://abc123.ngrok-free.app or leave empty for the build default.',
          ),
        ),
      );
      return;
    }
    if (kDebugMode) {
      // ignore: avoid_print
      print('Login UI: API origin -> ${AppApiConfig.origin}');
    }
    setState(() => _loading = true);
    try {
      if (kDebugMode) {
        // ignore: avoid_print
        print('LOGIN STARTED');
      }
      final tokens = await AuthApi().login(username: _userCtrl.text.trim(), password: _passCtrl.text);
      if (kDebugMode) {
        // ignore: avoid_print
        print('Login UI: tokens received (access length=${tokens.accessToken.length})');
      }

      final role = JwtUtils.claimString(tokens.accessToken, 'role');
      if (kDebugMode) {
        // ignore: avoid_print
        print('Login UI: JWT role claim: ${role ?? "(null)"}');
      }

      if (role == null || role.isEmpty) {
        throw ApiException('Login worked, but the account role could not be read. Please try again.');
      }
      if (isCustomer) {
        if (role.toUpperCase() != 'CUSTOMER') {
          await AuthApi().logout();
          throw ApiException('This account is not a CUSTOMER account. Please use the Partner tab.');
        }
      } else {
        final partnerRole = PartnerRoleX.fromJwt(role);
        if (partnerRole == null) {
          await AuthApi().logout();
          throw ApiException('This account is not a partner account. Please use the Customer tab.');
        }
        if (partnerRole != _selectedPartnerRole) {
          await AuthApi().logout();
          throw ApiException(
            'This account is ${partnerRole.jwtValue}, not ${_selectedPartnerRole.jwtValue}. Please select the right role or use the right credentials.',
          );
        }
        if (!mounted) return;
        if (kDebugMode) {
          // ignore: avoid_print
          print('LOGIN SUCCESS');
          // ignore: avoid_print
          print('Login UI: Navigator.pushReplacement -> PartnerWatchesPage(${_selectedPartnerRole.jwtValue})');
        }
        await Navigator.of(context).pushReplacement(
          MaterialPageRoute<void>(
            builder: (_) => PartnerWatchesPage(role: _selectedPartnerRole),
          ),
        );
        return;
      }
      if (!mounted) return;
      if (kDebugMode) {
        // ignore: avoid_print
        print('LOGIN SUCCESS');
        // ignore: avoid_print
        print('Login UI: Navigator.pushReplacement -> CustomerHomePage');
      }
      await Navigator.of(context).pushReplacement(
        MaterialPageRoute<void>(
          builder: (_) => const CustomerHomePage(),
        ),
      );
    } on ApiException catch (e) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('EXCEPTION: $e');
        if (e.statusCode != null) {
          // ignore: avoid_print
          print('STATUS CODE: ${e.statusCode}');
        }
        if (e.body != null && e.body!.isNotEmpty) {
          // ignore: avoid_print
          print('ERROR RESPONSE length: ${e.body!.length}');
        }
      }
      if (!mounted) return;
      final lower = e.message.toLowerCase();
      final msg = lower.contains('timed out') || lower.contains('unable to connect')
          ? '${e.message}. Target was ${AppApiConfig.origin}. '
              'Set Backend URL to http://<laptop Wi‑Fi IPv4>:8080 (ipconfig). '
              'If still failing, run scripts/allow-watchauth-firewall.ps1 as Administrator.'
          : e.message;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
    } catch (e, st) {
      if (kDebugMode) {
        // ignore: avoid_print
        print('EXCEPTION: $e');
        // ignore: avoid_print
        print('STACK: $st');
      }
      if (!mounted) return;
      final lower = e.toString().toLowerCase();
      final msg = (lower.contains('socketexception') ||
              lower.contains('connection') ||
              lower.contains('timed out') ||
              lower.contains('timeoutexception') ||
              lower.contains('failed host lookup') ||
              lower.contains('network is unreachable'))
          ? 'Unable to connect. Use the laptop Wi‑Fi IPv4 from ipconfig (e.g. http://172.20.10.2:8080). '
              'On Windows, if the phone still times out, run scripts/allow-watchauth-firewall.ps1 as Administrator.'
          : 'Unexpected error: $e';
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(msg)),
      );
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final headline = Theme.of(context).textTheme.headlineMedium;
    return Scaffold(
      resizeToAvoidBottomInset: true,
      body: LuxuryBackground(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 22),
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const SizedBox(height: 10),
                Text('WatchAuth', style: headline),
                const SizedBox(height: 8),
                Text(
                  'Premium provenance for luxury timepieces.',
                  style: Theme.of(context).textTheme.bodyMedium
                      ?.copyWith(color: AppColors.textSecondary),
                ),
                const SizedBox(height: 14),
                TextFormField(
                  controller: _apiBaseCtrl,
                  enabled: !_loading,
                  keyboardType: TextInputType.url,
                  autocorrect: false,
                  decoration: InputDecoration(
                    labelText: 'Backend URL (laptop on same Wi‑Fi / hotspot)',
                    hintText: 'http://172.20.10.2:8080',
                    helperText:
                        'USB (recommended): run scripts/setup-usb-backend.ps1, then tap “USB localhost” below → http://127.0.0.1:8080. '
                        'Wi‑Fi/hotspot: ipconfig → Wi‑Fi IPv4 (e.g. 172.20.10.2). iPhone hotspot often blocks phone↔laptop; use laptop or Android hotspot instead.',
                    prefixIcon: const Icon(Icons.lan_outlined),
                    isDense: true,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  'Will connect to: ${AppApiConfig.previewOriginForField(_apiBaseCtrl.text)}',
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: AppColors.textSecondary,
                        fontWeight: FontWeight.w600,
                      ),
                ),
                Wrap(
                  spacing: 4,
                  children: [
                    TextButton(
                      onPressed: _loading ? null : _useUsbBackendUrl,
                      child: const Text('USB localhost (adb reverse)'),
                    ),
                    TextButton(
                      onPressed: _loading ? null : _clearApiOverride,
                      child: const Text('Clear saved URL'),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                RoleToggleSwitch(
                  labels: const ['Customer', 'Admin'],
                  selectedIndex: _modeIndex,
                  onChanged: _loading
                      ? (_) {}
                      : (i) {
                          setState(() => _modeIndex = i);
                        },
                ),
                const SizedBox(height: 16),
                AnimatedSwitcher(
                  duration: const Duration(milliseconds: 220),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: _modeIndex == 0 ? _buildCustomerTab() : _buildPartnerTab(),
                ),
                const SizedBox(height: 10),
                Text(
                  'Authenticity. Transparency. Trust.',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildCustomerTab() {
    return GlassCard(
      key: const ValueKey('customer'),
      child: Form(
        key: _customerFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Customer login',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(letterSpacing: 0.2),
            ),
            const SizedBox(height: 14),
            TextFormField(
              controller: _userCtrl,
              decoration: const InputDecoration(
                labelText: 'Customer ID',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your customer ID' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _passCtrl,
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _showPassword = !_showPassword),
                  icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
                  tooltip: _showPassword ? 'Hide password' : 'Show password',
                ),
              ),
              obscureText: !_showPassword,
              validator: (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Sign in',
              icon: Icons.arrow_forward_rounded,
              loading: _loading,
              onPressed: _loading ? null : () => _submit(isCustomer: true),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPartnerTab() {
    // Keep existing backend mapping (username/password + role claim validation).
    return GlassCard(
      key: const ValueKey('partner'),
      child: Form(
        key: _partnerFormKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              'Admin login',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(letterSpacing: 0.2),
            ),
            const SizedBox(height: 14),
            // Premium role selector (keeps PartnerRole logic intact)
            Container(
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: AppColors.borderLight),
                color: AppColors.surfaceMuted,
              ),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                physics: const ClampingScrollPhysics(),
                child: Row(
                  children: PartnerRole.values.map((r) {
                    final selected = r == _selectedPartnerRole;
                    return SizedBox(
                      width: 120,
                      child: InkWell(
                        borderRadius: BorderRadius.circular(999),
                        onTap: _loading ? null : () => setState(() => _selectedPartnerRole = r),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOut,
                          padding: const EdgeInsets.symmetric(vertical: 10),
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(999),
                            color: selected ? AppColors.gold : Colors.transparent,
                          ),
                          child: Center(
                            child: Text(
                              r.label.toUpperCase(),
                              style: Theme.of(context).textTheme.labelLarge?.copyWith(
                                    color: selected ? Colors.white : AppColors.textSecondary,
                                    fontWeight: FontWeight.w600,
                                    letterSpacing: 0.2,
                                  ),
                            ),
                          ),
                        ),
                      ),
                    );
                  }).toList(),
                ),
              ),
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _adminNameCtrl,
              decoration: const InputDecoration(
                labelText: 'Admin name (optional)',
                prefixIcon: Icon(Icons.badge_outlined),
              ),
              textInputAction: TextInputAction.next,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _userCtrl,
              decoration: const InputDecoration(
                labelText: 'Admin ID',
                prefixIcon: Icon(Icons.person_outline),
              ),
              validator: (v) => (v == null || v.trim().isEmpty) ? 'Enter your admin ID' : null,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _passCtrl,
              decoration: InputDecoration(
                labelText: 'Password',
                prefixIcon: const Icon(Icons.lock_outline),
                suffixIcon: IconButton(
                  onPressed: () => setState(() => _showPassword = !_showPassword),
                  icon: Icon(_showPassword ? Icons.visibility_off : Icons.visibility),
                  tooltip: _showPassword ? 'Hide password' : 'Show password',
                ),
              ),
              obscureText: !_showPassword,
              validator: (v) => (v == null || v.isEmpty) ? 'Enter your password' : null,
            ),
            const SizedBox(height: 16),
            PrimaryButton(
              label: 'Authenticate',
              icon: Icons.verified_user_outlined,
              loading: _loading,
              onPressed: _loading ? null : () => _submit(isCustomer: false),
            ),
          ],
        ),
      ),
    );
  }
}

