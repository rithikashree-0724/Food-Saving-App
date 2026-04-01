import 'package:equatable/equatable.dart';

abstract class FoodEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadDonorStats extends FoodEvent {}

class LoadAvailableFood extends FoodEvent {}

class AddFoodDonation extends FoodEvent {
  final Map<String, dynamic> foodData;
  AddFoodDonation(this.foodData);

  @override
  List<Object?> get props => [foodData];
}

class UpdateFoodStatus extends FoodEvent {
  final int donationId;
  final String status;
  UpdateFoodStatus(this.donationId, this.status);

  @override
  List<Object?> get props => [donationId, status];
}
