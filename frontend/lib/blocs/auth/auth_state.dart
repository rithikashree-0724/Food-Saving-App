import 'package:equatable/equatable.dart';

abstract class AuthState extends Equatable {
  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class Authenticated extends AuthState {
  final String token;
  final String role;
  final Map<String, dynamic> user;

  Authenticated({required this.token, required this.role, required this.user});

  @override
  List<Object?> get props => [token, role, user];
}

class Unauthenticated extends AuthState {}

class AuthError extends AuthState {
  final String message;

  AuthError(this.message);

  @override
  List<Object?> get props => [message];
}

class OtpRequired extends AuthState {
  final String phone;
  final String testingOtp;

  OtpRequired({required this.phone, required this.testingOtp});

  @override
  List<Object?> get props => [phone, testingOtp];
}
