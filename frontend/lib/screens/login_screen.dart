import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_event.dart';
import '../blocs/auth/auth_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_copy.dart';
import '../utils/toast.dart';

class LoginScreen extends StatefulWidget {
  final String? selectedRole;
  const LoginScreen({super.key, this.selectedRole});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final TextEditingController _emailController = TextEditingController();
  final TextEditingController _passwordController = TextEditingController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: BlocConsumer<AuthBloc, AuthState>(
        listener: (context, state) {
          if (state is Authenticated) {
            final expectedRole = widget.selectedRole?.toLowerCase().trim();
            final actualRole = state.role.toLowerCase().trim();
            if (expectedRole != null && expectedRole.isNotEmpty && expectedRole != actualRole) {
              context.read<AuthBloc>().add(LogoutRequested());
              showToast(
                context,
                'Role mismatch: this account is ${state.role}. Please login through ${state.role} role.',
                isError: true,
              );
              return;
            }
            Navigator.pushReplacementNamed(context, _routeForRole(state.role));
          } else if (state is AuthError) {
            showToast(context, state.message, isError: true);
          }
        },
        builder: (context, state) {
          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  const SizedBox(height: 20),
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppTheme.primaryColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: const Icon(Icons.eco, color: Colors.white, size: 32),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    AppCopy.text('app_name'),
                    style: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 20),
                  ),
                  const SizedBox(height: 40),
                  Text(
                    AppCopy.text('login_title'),
                    style: Theme.of(context).textTheme.displayMedium,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    AppCopy.text('login_subtitle'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 32),
                  _buildTextField(
                    label: AppCopy.text('phone_or_email'),
                    hint: AppCopy.textOr('you@example.com or 9876543210', 'phone_or_email'),
                    icon: Icons.email_outlined,
                    controller: _emailController,
                  ),
                  const SizedBox(height: 20),
                  _buildTextField(
                    label: AppCopy.text('password'),
                    hint: AppCopy.textOr('********', 'password'),
                    icon: Icons.lock_outline,
                    isPassword: true,
                    controller: _passwordController,
                  ),
                  const SizedBox(height: 24),
                  if (state is AuthLoading)
                    const Center(child: CircularProgressIndicator())
                  else
                    ElevatedButton(
                      onPressed: () {
                        context.read<AuthBloc>().add(
                          LoginRequested(_emailController.text, _passwordController.text),
                        );
                      },
                      child: Text(AppCopy.text('sign_in')),
                    ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, '/forgot-password'),
                    child: Text(AppCopy.text('forgot_password'), style: const TextStyle(color: AppTheme.primaryColor)),
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                    onPressed: () => Navigator.pushNamed(context, '/register', arguments: widget.selectedRole),
                    child: Text(AppCopy.text('dont_have_account'), style: const TextStyle(color: AppTheme.textSecondary)),
                  ),
                  const SizedBox(height: 40),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildTextField({
    required String label,
    required String hint,
    required IconData icon,
    required TextEditingController controller,
    bool isPassword = false,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: const TextStyle(fontWeight: FontWeight.w600)),
        const SizedBox(height: 8),
        TextField(
          controller: controller,
          obscureText: isPassword,
          decoration: InputDecoration(
            hintText: hint,
            prefixIcon: Icon(icon, color: AppTheme.textSecondary),
            suffixIcon: isPassword ? const Icon(Icons.visibility_off_outlined) : null,
          ),
        ),
      ],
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
