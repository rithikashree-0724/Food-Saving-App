import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/auth/auth_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_copy.dart';
import '../utils/toast.dart';

class RegisterScreen extends StatefulWidget {
  final String? initialRole;
  const RegisterScreen({super.key, this.initialRole});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  final _confirmCtrl = TextEditingController();

  late String _role;

  @override
  void initState() {
    super.initState();
    _role = (widget.initialRole ?? 'Donor');
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _passwordCtrl.dispose();
    _confirmCtrl.dispose();
    super.dispose();
  }

  void _submit() {
    final name = _nameCtrl.text.trim();
    final email = _emailCtrl.text.trim();
    final phone = _phoneCtrl.text.trim();
    final password = _passwordCtrl.text;
    final confirm = _confirmCtrl.text;

    if (name.isEmpty || email.isEmpty || phone.isEmpty || password.isEmpty) {
      showToast(context, 'Please fill all required fields.', isError: true);
      return;
    }
    if (password != confirm) {
      showToast(context, AppCopy.textOr('Passwords do not match.', 'confirm_password'), isError: true);
      return;
    }

    context.read<AuthBloc>().add(RegisterRequested({
      'name': name,
      'email': email,
      'phone': phone,
      'password': password,
      'role': _role.toLowerCase(),
    }));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(leading: const BackButton(), title: Text(AppCopy.text('create_account'))),
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is OtpRequired) {
            Navigator.pushReplacementNamed(
              context,
              '/verify-otp',
              arguments: {'phone': state.phone, 'testingOtp': state.testingOtp},
            );
          } else if (state is AuthError) {
            showToast(context, state.message, isError: true);
          }
        },
        builder: (context, state) {
          final loading = state is AuthLoading;
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 12),
                  Text(AppCopy.text('register'), style: Theme.of(context).textTheme.displayMedium),
                  const SizedBox(height: 8),
                  Text(AppCopy.text('register_subtitle'), style: const TextStyle(color: Colors.grey)),
                  const SizedBox(height: 24),
                  DropdownButtonFormField<String>(
                    value: _role,
                    decoration: InputDecoration(
                      labelText: AppCopy.text('role'),
                      prefixIcon: const Icon(Icons.badge_outlined),
                    ),
                    items: const ['Donor', 'Volunteer', 'NGO']
                        .map((r) => DropdownMenuItem(value: r, child: Text(r)))
                        .toList(),
                    onChanged: loading ? null : (v) => setState(() => _role = v ?? 'Donor'),
                  ),
                  const SizedBox(height: 16),
                  _field(AppCopy.text('name'), AppCopy.textOr('Your name', 'name'), Icons.person_outline, _nameCtrl),
                  const SizedBox(height: 16),
                  _field(AppCopy.text('email'), AppCopy.textOr('you@example.com', 'email'), Icons.email_outlined, _emailCtrl, inputType: TextInputType.emailAddress),
                  const SizedBox(height: 16),
                  _field(AppCopy.text('phone'), AppCopy.textOr('9876543210', 'phone'), Icons.phone_outlined, _phoneCtrl, inputType: TextInputType.phone),
                  const SizedBox(height: 16),
                  _field(AppCopy.text('password'), AppCopy.textOr('********', 'password'), Icons.lock_outline, _passwordCtrl, isPassword: true),
                  const SizedBox(height: 16),
                  _field(AppCopy.text('confirm_password'), AppCopy.textOr('********', 'confirm_password'), Icons.lock_outline, _confirmCtrl, isPassword: true),
                  const SizedBox(height: 24),
                  if (loading)
                    const Center(child: CircularProgressIndicator())
                  else
                    ElevatedButton(
                      onPressed: _submit,
                      child: Text(AppCopy.text('register')),
                    ),
                  const SizedBox(height: 14),
                  TextButton(
                    onPressed: loading ? null : () => Navigator.pop(context),
                    child: Text(AppCopy.text('already_have_account'), style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold)),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _field(
    String label,
    String hint,
    IconData icon,
    TextEditingController controller, {
    bool isPassword = false,
    TextInputType? inputType,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: isPassword,
          keyboardType: inputType,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: AppTheme.textSecondary),
          ),
        ),
      ],
    );
  }
}
