import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dio/dio.dart';
import '../../providers/providers.dart';
import '../../theme/colors.dart';
import '../../theme/spacing.dart';
import '../../theme/typography.dart';
import '../../widgets/buttons.dart';
import '../../widgets/runway_grid.dart';

class LoginScreen extends ConsumerStatefulWidget {
  const LoginScreen({super.key});

  @override
  ConsumerState<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends ConsumerState<LoginScreen> {
  final _emailController = TextEditingController();
  final _codeController = TextEditingController();
  bool _codeSent = false;
  bool _loading = false;
  String? _error;

  @override
  void dispose() {
    _emailController.dispose();
    _codeController.dispose();
    super.dispose();
  }

  Future<void> _sendCode() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) return;
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(authServiceProvider).requestOtp(email);
      setState(() { _codeSent = true; });
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      setState(() {
        _error = status == 429
            ? 'Too many attempts. Please wait 10 minutes.'
            : e.response?.data?['error'] ?? 'Failed to send code. Try again.';
      });
    } catch (_) {
      setState(() => _error = 'Failed to send code. Try again.');
    } finally {
      setState(() => _loading = false);
    }
  }

  Future<void> _verify() async {
    final email = _emailController.text.trim();
    final code = _codeController.text.trim();
    if (email.isEmpty || code.isEmpty) return;
    setState(() { _loading = true; _error = null; });
    try {
      await ref.read(authServiceProvider).verifyOtp(email, code);
      // Init API client with saved base URL
      await ref.read(apiClientProvider).init();
      ref.read(authStateProvider.notifier).setLoggedIn();
      if (mounted) context.go('/dashboard');
    } on DioException catch (e) {
      setState(() {
        _error = e.response?.data?['error'] ?? 'Incorrect or expired code.';
      });
    } catch (_) {
      setState(() => _error = 'Verification failed. Try again.');
    } finally {
      setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: RunwayGrid(
        child: SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(Spacing.xl),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: Spacing.xxl),
                // RWY monogram / icon
                Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: RunwayColors.brand.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: RunwayColors.brand.withValues(alpha: 0.4)),
                  ),
                  child: Center(
                    child: Text(
                      'RWY',
                      style: TextStyle(
                        fontFamily: RunwayTypography.fontFamily,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                        letterSpacing: 1.5,
                        color: RunwayColors.brand,
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: Spacing.lg),
                // Large headline
                Text(
                  _codeSent ? 'Enter your\naccess code.' : 'Clear for\ntakeoff.',
                  style: TextStyle(
                    fontFamily: RunwayTypography.fontFamily,
                    fontSize: 36,
                    fontWeight: FontWeight.w700,
                    height: 1.15,
                    color: Colors.white,
                  ),
                ),
                const SizedBox(height: Spacing.sm),
                // Subtext
                Text(
                  _codeSent
                      ? 'Enter the 6-digit code sent to your email.'
                      : 'Sign in to your account to access your tracks.',
                  style: TextStyle(
                    fontFamily: RunwayTypography.fontFamily,
                    fontSize: 14,
                    fontWeight: FontWeight.w400,
                    color: Colors.white.withValues(alpha: 0.45),
                  ),
                ),
                const SizedBox(height: Spacing.xl),
                // Email field
                TextFormField(
                  controller: _emailController,
                  enabled: !_codeSent,
                  keyboardType: TextInputType.emailAddress,
                  autocorrect: false,
                  style: TextStyle(
                    fontFamily: RunwayTypography.fontFamily,
                    color: Colors.white,
                  ),
                  decoration: const InputDecoration(labelText: 'Email address'),
                ),
                if (_codeSent) ...[
                  const SizedBox(height: Spacing.base),
                  // Large centered code input
                  TextFormField(
                    controller: _codeController,
                    keyboardType: TextInputType.number,
                    maxLength: 6,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: RunwayTypography.fontFamily,
                      fontSize: 24,
                      fontWeight: FontWeight.w600,
                      letterSpacing: 8,
                      color: Colors.white,
                    ),
                    decoration: const InputDecoration(
                      labelText: '6-digit code',
                      counterText: '',
                    ),
                  ),
                ],
                if (_error != null) ...[
                  const SizedBox(height: Spacing.md),
                  Container(
                    padding: const EdgeInsets.all(Spacing.md),
                    decoration: BoxDecoration(
                      color: RunwayColors.accentPink.withValues(alpha: 0.08),
                      borderRadius: BorderRadius.circular(Spacing.radiusSm),
                      border: Border.all(color: RunwayColors.accentPink.withValues(alpha: 0.3)),
                    ),
                    child: Text(
                      _error!,
                      style: TextStyle(
                        fontFamily: RunwayTypography.fontFamily,
                        fontSize: 13,
                        color: RunwayColors.accentPink,
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: Spacing.lg),
                PrimaryButton(
                  label: _codeSent ? 'Verify' : 'Send code',
                  loading: _loading,
                  onPressed: _codeSent ? _verify : _sendCode,
                ),
                if (_codeSent) ...[
                  const SizedBox(height: Spacing.sm),
                  Center(
                    child: TextButton(
                      onPressed: () => setState(() {
                        _codeSent = false;
                        _error = null;
                        _codeController.clear();
                      }),
                      child: Text(
                        'Use a different email',
                        style: TextStyle(
                          fontFamily: RunwayTypography.fontFamily,
                          color: Colors.white.withValues(alpha: 0.45),
                          fontSize: 13,
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
