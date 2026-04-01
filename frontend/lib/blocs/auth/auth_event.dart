import 'package:equatable/equatable.dart';

abstract class AuthEvent extends Equatable {
  @override
  List<Object> get props => [];
}

class LoginRequested extends AuthEvent {
  final String email;
  final String password;

  LoginRequested(this.email, this.password);

  @override
  List<Object> get props => [email, password];
}

class LogoutRequested extends AuthEvent {}

class AppStarted extends AuthEvent {}

class RegisterRequested extends AuthEvent {
  final Map<String, dynamic> userData;
  RegisterRequested(this.userData);

  @override
  List<Object> get props => [userData];
}

class VerifyOtpRequested extends AuthEvent {
  final String phone;
  final String otp;
  VerifyOtpRequested(this.phone, this.otp);

  @override
  List<Object> get props => [phone, otp];
}
