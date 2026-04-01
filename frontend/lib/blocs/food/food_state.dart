import 'package:equatable/equatable.dart';

abstract class FoodState extends Equatable {
  @override
  List<Object?> get props => [];
}

class FoodInitial extends FoodState {}

class FoodLoading extends FoodState {}

class FoodStatsLoaded extends FoodState {
  final Map<String, dynamic> stats;
  FoodStatsLoaded(this.stats);

  @override
  List<Object?> get props => [stats];
}

class AvailableFoodLoaded extends FoodState {
  final List<dynamic> foods;
  AvailableFoodLoaded(this.foods);

  @override
  List<Object?> get props => [foods];
}

class FoodActionSuccess extends FoodState {
  final String message;
  FoodActionSuccess(this.message);

  @override
  List<Object?> get props => [message];
}

class FoodError extends FoodState {
  final String message;
  FoodError(this.message);

  @override
  List<Object?> get props => [message];
}
