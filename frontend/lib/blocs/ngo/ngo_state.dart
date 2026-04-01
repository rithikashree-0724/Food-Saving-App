import 'package:equatable/equatable.dart';

abstract class NgoState extends Equatable {
  @override
  List<Object?> get props => [];
}

class NgoInitial extends NgoState {}

class NgoLoading extends NgoState {}

class NgoDashboardLoaded extends NgoState {
  final Map<String, dynamic> data;
  NgoDashboardLoaded(this.data);

  @override
  List<Object?> get props => [data];
}

class NgoActionSuccess extends NgoState {
  final String message;
  NgoActionSuccess(this.message);

  @override
  List<Object?> get props => [message];
}

class NgoError extends NgoState {
  final String message;
  NgoError(this.message);

  @override
  List<Object?> get props => [message];
}
