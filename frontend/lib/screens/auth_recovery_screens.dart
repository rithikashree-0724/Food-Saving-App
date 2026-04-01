import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../repositories/auth_repository.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/auth/auth_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_copy.dart';
import '../utils/toast.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key});

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final TextEditingController _emailController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    final email = _emailController.text.trim();
    if (email.isEmpty) {
      showToast(context, AppCopy.textOr('Enter your registered email.', 'email'), isError: true);
      return;
    }

    setState(() => _submitting = true);
    try {
      final response = await context.read<AuthRepository>().forgotPassword(email);
      if (!mounted) return;
      Navigator.pushReplacementNamed(
        context,
        '/reset-password',
        arguments: {
          'email': email,
          'resetToken': response['resetToken'] ?? '',
          'otp': response['otp'] ?? '',
        },
      );
    } catch (error) {
      if (!mounted) return;
      showToast(context, error, isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(leading: const BackButton()),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppCopy.text('auth_forgot_title'), style: Theme.of(context).textTheme.displayMedium),
            const SizedBox(height: 8),
            Text(AppCopy.text('auth_forgot_subtitle'), style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 32),
            TextField(
              controller: _emailController,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(
                labelText: AppCopy.text('email'),
                hintText: AppCopy.textOr('you@example.com', 'email'),
                prefixIcon: const Icon(Icons.email_outlined),
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(AppCopy.text('auth_send_reset')),
            ),
          ],
        ),
      ),
    );
  }
}

class ResetPasswordScreen extends StatefulWidget {
  final String email;
  final String resetToken;
  final String testingOtp;

  const ResetPasswordScreen({
    super.key,
    required this.email,
    required this.resetToken,
    required this.testingOtp,
  });

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final TextEditingController _otpController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();
  final TextEditingController _confirmController = TextEditingController();
  bool _submitting = false;

  @override
  void dispose() {
    _otpController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_passwordController.text != _confirmController.text) {
      showToast(context, AppCopy.textOr('Passwords do not match.', 'confirm_password'), isError: true);
      return;
    }
    setState(() => _submitting = true);
    try {
      final response = await context.read<AuthRepository>().resetPassword(
            email: widget.email,
            resetToken: widget.resetToken,
            otp: _otpController.text.trim(),
            newPassword: _passwordController.text,
          );
      if (!mounted) return;
      showToast(context, response['message'] ?? AppCopy.textOr('Password updated successfully.', 'update'));
      Navigator.pushNamedAndRemoveUntil(context, '/login', (_) => false);
    } catch (error) {
      if (!mounted) return;
      showToast(context, error, isError: true);
    } finally {
      if (mounted) setState(() => _submitting = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(leading: const BackButton()),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(AppCopy.text('auth_reset_title'), style: Theme.of(context).textTheme.displayMedium),
            const SizedBox(height: 8),
            Text('${AppCopy.textOr('Reset token', 'reset_password')}: ${widget.resetToken}', style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 8),
            if (widget.testingOtp.isNotEmpty)
              Text('${AppCopy.textOr('Generated OTP', 'otp')}: ${widget.testingOtp}', style: const TextStyle(fontWeight: FontWeight.bold)),
            const SizedBox(height: 24),
            TextField(
              controller: _otpController,
              decoration: InputDecoration(labelText: AppCopy.text('otp'), prefixIcon: const Icon(Icons.password_outlined)),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _passwordController,
              obscureText: true,
              decoration: InputDecoration(labelText: AppCopy.text('password'), prefixIcon: const Icon(Icons.lock_outline)),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _confirmController,
              obscureText: true,
              decoration: InputDecoration(labelText: AppCopy.text('confirm_password'), prefixIcon: const Icon(Icons.lock_outline)),
            ),
            const SizedBox(height: 24),
            ElevatedButton(
              onPressed: _submitting ? null : _submit,
              child: _submitting
                  ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                  : Text(AppCopy.text('auth_update_password')),
            ),
          ],
        ),
      ),
    );
  }
}

class OtpVerificationScreen extends StatefulWidget {
  final String phone;
  final String testingOtp;
  const OtpVerificationScreen({super.key, required this.phone, required this.testingOtp});

  @override
  State<OtpVerificationScreen> createState() => _OtpVerificationScreenState();
}

class _OtpVerificationScreenState extends State<OtpVerificationScreen> {
  final _otpCtrl = TextEditingController();
  bool _resending = false;

  @override
  void dispose() {
    _otpCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(leading: const BackButton()),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          children: [
            Text(AppCopy.text('auth_verify_otp'), style: Theme.of(context).textTheme.displayMedium),
            const SizedBox(height: 8),
            Text('${AppCopy.text('auth_otp_sent')} ${widget.phone}.', style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 12),
            if (widget.testingOtp.isNotEmpty)
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: const Color(0xFFE2E8F0)),
                ),
                child: Text(
                  '${AppCopy.textOr('Generated OTP', 'otp')}: ${widget.testingOtp}',
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
              ),
            const SizedBox(height: 40),
            TextField(
              controller: _otpCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: AppCopy.text('enter_otp'),
                prefixIcon: const Icon(Icons.lock_outline),
              ),
            ),
            const SizedBox(height: 48),
            BlocConsumer<AuthBloc, AuthState>(
              listener: (context, state) {
                if (state is Authenticated) {
                  Navigator.pushNamedAndRemoveUntil(context, _routeForRole(state.role), (_) => false);
                } else if (state is AuthError) {
                  showToast(context, state.message, isError: true);
                }
              },
              builder: (context, state) {
                final loading = state is AuthLoading;
                return ElevatedButton(
                  onPressed: loading
                      ? null
                      : () => context.read<AuthBloc>().add(
                            VerifyOtpRequested(widget.phone, _otpCtrl.text.trim()),
                          ),
                  child: loading
                      ? const SizedBox(height: 18, width: 18, child: CircularProgressIndicator(strokeWidth: 2))
                      : Text(AppCopy.text('auth_verify_continue')),
                );
              },
            ),
            TextButton(
              onPressed: _resending
                  ? null
                  : () async {
                      setState(() => _resending = true);
                      try {
                        final response = await context.read<AuthRepository>().resendOtp(widget.phone);
                        if (!mounted) return;
                        final otp = (response['otp'] ?? '').toString();
                        showToast(
                          context,
                          otp.isNotEmpty
                              ? '${AppCopy.text('auth_otp_sent')} ${widget.phone}. OTP: $otp'
                              : (response['message'] ?? AppCopy.text('auth_otp_sent')),
                        );
                      } catch (error) {
                        if (!mounted) return;
                        showToast(context, error, isError: true);
                      } finally {
                        if (mounted) setState(() => _resending = false);
                      }
                    },
              child: Text(AppCopy.text('auth_resend_code')),
            ),
          ],
        ),
      ),
    );
  }
}

String _routeForRole(String role) {
  switch (role.toLowerCase()) {
    case 'volunteer':
      return '/volunteer-tasks';
    case 'ngo':
      return '/ngo-dashboard';
    case 'donor':
    default:
      return '/main';
  }
}
