import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:google_fonts/google_fonts.dart';

import 'blocs/auth/auth_bloc.dart';
import 'blocs/auth/auth_event.dart';
import 'blocs/food/food_bloc.dart';
import 'blocs/ngo/ngo_bloc.dart';
import 'blocs/ngo/ngo_event.dart';
import 'blocs/volunteer/volunteer_bloc.dart';
import 'repositories/auth_repository.dart';
import 'repositories/food_repository.dart';
import 'repositories/ngo_repository.dart';
import 'repositories/volunteer_repository.dart';
import 'screens/add_food_screen.dart';
import 'screens/admin_dashboard_screen.dart';
import 'screens/auth_recovery_screens.dart';
import 'screens/donor_dashboard.dart';
import 'screens/freshness_timer_screen.dart';
import 'screens/impact_dashboard_screen.dart';
import 'screens/live_tracking_screen.dart';
import 'screens/login_screen.dart';
import 'screens/main_navigation_screen.dart';
import 'screens/ngo_dashboard.dart';
import 'screens/ngo_discovery_screen.dart';
import 'screens/ngo_map_screen.dart';
import 'screens/ngo_profile_screen.dart';
import 'screens/notifications_screen.dart';
import 'screens/qr_verification_screens.dart';
import 'screens/register_screen.dart';
import 'screens/role_selection_screen.dart';
import 'screens/splash_screen.dart';
import 'screens/volunteer_tasks_screen.dart';
import 'screens/volunteer_profile_screen.dart';
import 'services/app_settings_controller.dart';
import 'services/app_settings_scope.dart';
import 'services/push_notification_service.dart';
import 'theme/app_theme.dart';
import 'utils/app_copy.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  GoogleFonts.config.allowRuntimeFetching = false;

  final authRepository = AuthRepository();
  final foodRepository = FoodRepository();
  final volunteerRepository = VolunteerRepository();
  final appSettingsController = AppSettingsController();

  runApp(
    MultiRepositoryProvider(
      providers: [
        RepositoryProvider.value(value: authRepository),
        RepositoryProvider.value(value: foodRepository),
        RepositoryProvider.value(value: volunteerRepository),
        RepositoryProvider(create: (context) => NgoRepository()),
      ],
      child: MultiBlocProvider(
        providers: [
          BlocProvider(create: (context) => AuthBloc(authRepository: authRepository)..add(AppStarted())),
          BlocProvider(create: (context) => FoodBloc(foodRepository: foodRepository)),
          BlocProvider(create: (context) => VolunteerBloc(volunteerRepository: volunteerRepository)),
          BlocProvider(create: (context) => NgoBloc(ngoRepository: context.read<NgoRepository>())..add(LoadNgoDashboard())),
        ],
        child: SmartFoodSaverApp(
          settingsController: appSettingsController,
          foodRepository: foodRepository,
        ),
      ),
    ),
  );
}

class SmartFoodSaverApp extends StatefulWidget {
  final AppSettingsController settingsController;
  final FoodRepository foodRepository;

  const SmartFoodSaverApp({
    super.key,
    required this.settingsController,
    required this.foodRepository,
  });

  @override
  State<SmartFoodSaverApp> createState() => _SmartFoodSaverAppState();
}

class _SmartFoodSaverAppState extends State<SmartFoodSaverApp> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(widget.settingsController.load());
      unawaited(_syncPendingDonations(widget.foodRepository));
      unawaited(PushNotificationService.instance.initialize());
    });
  }

  Future<void> _syncPendingDonations(FoodRepository foodRepository) async {
    try {
      await foodRepository.syncPendingDonations();
    } catch (_) {
      // Startup sync is best-effort and should never block app launch.
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppSettingsScope(
      controller: widget.settingsController,
      child: ValueListenableBuilder<Locale?>(
        valueListenable: widget.settingsController,
        builder: (context, locale, _) {
          return MaterialApp(
            title: AppCopy.text('app_name'),
            debugShowCheckedModeBanner: false,
            theme: AppTheme.lightTheme,
            locale: locale,
            home: const SplashScreen(),
            onGenerateRoute: (settings) {
              switch (settings.name) {
                case '/join':
                  return MaterialPageRoute(builder: (_) => const RoleSelectionScreen());
                case '/login':
                  final role = settings.arguments as String?;
                  return MaterialPageRoute(builder: (_) => LoginScreen(selectedRole: role));
                case '/register':
                  final role = settings.arguments as String?;
                  return MaterialPageRoute(builder: (_) => RegisterScreen(initialRole: role));
                case '/main':
                  return MaterialPageRoute(builder: (_) => const MainNavigationScreen());
                case '/donor-dashboard':
                  return MaterialPageRoute(builder: (_) => const DonorDashboard());
                case '/admin-dashboard':
                  return MaterialPageRoute(builder: (_) => const AdminDashboardScreen());
                case '/add-food':
                  return MaterialPageRoute(builder: (_) => const AddFoodScreen());
                case '/volunteer-tasks':
                  return MaterialPageRoute(builder: (_) => const VolunteerTasksScreen());
                case '/ngo-discovery':
                  return MaterialPageRoute(builder: (_) => const NGODiscoveryScreen());
                case '/freshness-timer':
                  final id = settings.arguments as int;
                  return MaterialPageRoute(builder: (_) => FreshnessTimerScreen(donationId: id));
                case '/impact-dashboard':
                  return MaterialPageRoute(builder: (_) => const ImpactDashboardScreen());
                case '/live-tracking':
                  final dynamic arg = settings.arguments;
                  final int? id = arg is int ? arg : null;
                  return MaterialPageRoute(builder: (_) => LiveTrackingScreen(donationId: id));
                case '/volunteer-profile':
                  return MaterialPageRoute(builder: (_) => const VolunteerProfileScreen());
                case '/notifications':
                  return MaterialPageRoute(builder: (_) => const NotificationsScreen());
                case '/ngo-dashboard':
                  return MaterialPageRoute(builder: (_) => const NgoDashboard());
                case '/ngo-profile':
                  return MaterialPageRoute(builder: (_) => const NgoProfileScreen());
                case '/ngo-map':
                  final args = (settings.arguments as Map?) ?? {};
                  return MaterialPageRoute(
                    builder: (_) => NgoMapScreen(
                      ngoName: (args['name'] ?? 'NGO').toString(),
                      address: (args['address'] ?? '').toString(),
                      latitude: ((args['latitude'] ?? 13.0827) as num).toDouble(),
                      longitude: ((args['longitude'] ?? 80.2707) as num).toDouble(),
                    ),
                  );
                case '/forgot-password':
                  return MaterialPageRoute(builder: (_) => const ForgotPasswordScreen());
                case '/reset-password':
                  final args = (settings.arguments as Map?) ?? {};
                  return MaterialPageRoute(
                    builder: (_) => ResetPasswordScreen(
                      email: (args['email'] ?? '').toString(),
                      resetToken: (args['resetToken'] ?? '').toString(),
                      testingOtp: (args['otp'] ?? '').toString(),
                    ),
                  );
                case '/verify-otp':
                  final args = (settings.arguments as Map?) ?? {};
                  final phone = (args['phone'] ?? '').toString();
                  final testingOtp = (args['testingOtp'] ?? '').toString();
                  return MaterialPageRoute(builder: (_) => OtpVerificationScreen(phone: phone, testingOtp: testingOtp));
                case '/donation-qr':
                  final id = settings.arguments as int;
                  return MaterialPageRoute(builder: (_) => DonationQrScreen(donationId: id));
                case '/scan-qr':
                  return MaterialPageRoute(builder: (_) => const QrScannerScreen());
                default:
                  return MaterialPageRoute(builder: (_) => const RoleSelectionScreen());
              }
            },
          );
        },
      ),
    );
  }
}
