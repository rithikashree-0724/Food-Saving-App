import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import '../blocs/auth/auth_bloc.dart';
import '../blocs/auth/auth_state.dart';
import '../theme/app_theme.dart';
import '../utils/app_copy.dart';

class RoleSelectionScreen extends StatelessWidget {
  const RoleSelectionScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        leading: const BackButton(),
        title: Text(AppCopy.text('join_title')),
        centerTitle: true,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: BlocListener<AuthBloc, AuthState>(
          listener: (context, state) {
            if (state is Authenticated) {
              Navigator.pushNamedAndRemoveUntil(context, _routeForRole(state.role), (_) => false);
            }
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                AppCopy.text('select_role'),
                style: Theme.of(context).textTheme.displayMedium,
              ),
              const SizedBox(height: 8),
              Text(
                AppCopy.text('role_prompt'),
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 32),
              _RoleCard(
                title: AppCopy.text('donor_title'),
                subtitle: AppCopy.textOr('I WANT TO SHARE SURPLUS FOOD', 'donor_subtitle'),
                description: AppCopy.textOr('List extra food from your home, restaurant, or store to help those in need.', 'donor_description'),
                icon: Icons.volunteer_activism,
                fallbackAsset: 'assets/images/role_donor.svg',
                imageUrl: 'https://images.unsplash.com/photo-1488521787991-ed7bbaae773c?auto=format&fit=crop&q=80&w=1200',
                onTap: () => _navigateToLogin(context, 'Donor'),
              ),
              const SizedBox(height: 16),
              _RoleCard(
                title: AppCopy.text('volunteer_title'),
                subtitle: AppCopy.textOr('I WANT TO HELP TRANSPORT FOOD', 'volunteer_subtitle'),
                description: AppCopy.textOr('Help us bridge the gap by picking up and delivering food to local shelters.', 'volunteer_description'),
                icon: Icons.local_shipping,
                fallbackAsset: 'assets/images/role_volunteer.svg',
                imageUrl: 'https://images.unsplash.com/photo-1529156069898-49953e39b3ac?auto=format&fit=crop&q=80&w=1200',
                onTap: () => _navigateToLogin(context, 'Volunteer'),
              ),
              const SizedBox(height: 16),
              _RoleCard(
                title: AppCopy.text('ngo_title'),
                subtitle: AppCopy.textOr('I WANT TO RECEIVE FOOD FOR DISTRIBUTION', 'ngo_subtitle'),
                description: AppCopy.textOr('Register your organization to receive regular food donations from our network.', 'ngo_description'),
                icon: Icons.business,
                fallbackAsset: 'assets/images/role_ngo.svg',
                imageUrl: 'https://images.unsplash.com/photo-1532629345422-7515f3d16bb6?auto=format&fit=crop&q=80&w=1200',
                onTap: () => _navigateToLogin(context, 'NGO'),
              ),
              const SizedBox(height: 32),
              Center(
                child: TextButton(
                  onPressed: () => Navigator.pushNamed(context, '/login'),
                  child: Text.rich(
                    TextSpan(
                      text: '${AppCopy.textOr('Already have an account?', 'already_have_account').replaceAll(' Login', '')} ',
                      style: const TextStyle(color: AppTheme.textSecondary),
                      children: [
                        TextSpan(
                          text: AppCopy.textOr('Log in here', 'login'),
                          style: const TextStyle(color: AppTheme.primaryColor, fontWeight: FontWeight.bold),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _navigateToLogin(BuildContext context, String role) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (ctx) => Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('${role} ${AppCopy.text('role_account')}', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text(AppCopy.text('choose_action'), style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushNamed(context, '/login', arguments: role);
              },
              child: Text(AppCopy.text('login')),
            ),
            const SizedBox(height: 10),
            OutlinedButton(
              onPressed: () {
                Navigator.pop(ctx);
                Navigator.pushNamed(context, '/register', arguments: role);
              },
              child: Text(AppCopy.text('new_registration')),
            ),
            const SizedBox(height: 8),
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

class _RoleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String description;
  final IconData icon;
  final String imageUrl;
  final String fallbackAsset;
  final VoidCallback onTap;

  const _RoleCard({
    required this.title,
    required this.subtitle,
    required this.description,
    required this.icon,
    required this.imageUrl,
    required this.fallbackAsset,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 120,
              width: double.infinity,
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(0),
              ),
              child: Image.network(
                imageUrl,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => SvgPicture.asset(
                  fallbackAsset,
                  fit: BoxFit.cover,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(icon, color: AppTheme.primaryColor),
                      const SizedBox(width: 8),
                      Text(
                        title,
                        style: Theme.of(context).textTheme.labelLarge?.copyWith(fontSize: 18),
                      ),
                    ],
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    style: TextStyle(
                      color: AppTheme.primaryColor,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    description,
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 16),
                  ElevatedButton(
                    onPressed: onTap,
                    style: ElevatedButton.styleFrom(
                      minimumSize: const Size(double.infinity, 44),
                    ),
                    child: Text('${AppCopy.text('select')} $title'),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
