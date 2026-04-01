import 'package:flutter_bloc/flutter_bloc.dart';
import '../../repositories/auth_repository.dart';
import 'auth_event.dart';
import 'auth_state.dart';

class AuthBloc extends Bloc<AuthEvent, AuthState> {
  final AuthRepository authRepository;

  AuthBloc({required this.authRepository}) : super(AuthInitial()) {
    on<AppStarted>(_onAppStarted);
    on<LoginRequested>(_onLoginRequested);
    on<LogoutRequested>(_onLogoutRequested);
    on<RegisterRequested>(_onRegisterRequested);
    on<VerifyOtpRequested>(_onVerifyOtpRequested);
  }

  String _message(Object error) => error.toString().replaceFirst('Exception: ', '');

  Future<void> _onAppStarted(AppStarted event, Emitter<AuthState> emit) async {
    final session = await authRepository.loadSession();
    if (session != null) {
      emit(Authenticated(
        token: session['token'],
        role: session['role'],
        user: session['user'],
      ));
      return;
    }
    emit(Unauthenticated());
  }

  Future<void> _onLoginRequested(LoginRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final response = await authRepository.login(event.email, event.password);
      emit(Authenticated(
        token: response['token'],
        role: response['user']['role'],
        user: response['user'],
      ));
    } catch (e) {
      emit(AuthError(_message(e)));
    }
  }

  Future<void> _onLogoutRequested(LogoutRequested event, Emitter<AuthState> emit) async {
    await authRepository.logout();
    emit(Unauthenticated());
  }

  Future<void> _onRegisterRequested(RegisterRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final response = await authRepository.register(event.userData);
      emit(OtpRequired(
        phone: (response['phone'] ?? event.userData['phone'] ?? '').toString(),
        testingOtp: (response['otp'] ?? '').toString(),
      ));
    } catch (e) {
      emit(AuthError(_message(e)));
    }
  }

  Future<void> _onVerifyOtpRequested(VerifyOtpRequested event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    try {
      final response = await authRepository.verifyOtp(event.phone, event.otp);
      emit(Authenticated(
        token: response['token'],
        role: response['user']['role'],
        user: response['user'],
      ));
    } catch (e) {
      emit(AuthError(_message(e)));
    }
  }
}
