import 'package:equatable/equatable.dart';

abstract class NgoEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadNgoDashboard extends NgoEvent {}

class RequestFoodDonation extends NgoEvent {
  final int foodId;
  RequestFoodDonation(this.foodId);

  @override
  List<Object?> get props => [foodId];
}

class ConfirmDelivery extends NgoEvent {
  final int taskId;
  ConfirmDelivery(this.taskId);

  @override
  List<Object?> get props => [taskId];
}
