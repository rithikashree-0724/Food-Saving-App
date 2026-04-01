import 'package:flutter_bloc/flutter_bloc.dart';
import '../../repositories/food_repository.dart';
import 'food_event.dart';
import 'food_state.dart';

class FoodBloc extends Bloc<FoodEvent, FoodState> {
  final FoodRepository foodRepository;

  FoodBloc({required this.foodRepository}) : super(FoodInitial()) {
    on<LoadDonorStats>(_onLoadDonorStats);
    on<LoadAvailableFood>(_onLoadAvailableFood);
    on<AddFoodDonation>(_onAddFoodDonation);
    on<UpdateFoodStatus>(_onUpdateFoodStatus);
  }

  String _message(Object error) => error.toString().replaceFirst('Exception: ', '');

  Future<void> _onLoadDonorStats(LoadDonorStats event, Emitter<FoodState> emit) async {
    emit(FoodLoading());
    try {
      final stats = await foodRepository.getDonorStats();
      emit(FoodStatsLoaded(stats));
    } catch (e) {
      emit(FoodError(_message(e)));
    }
  }

  Future<void> _onLoadAvailableFood(LoadAvailableFood event, Emitter<FoodState> emit) async {
    emit(FoodLoading());
    try {
      final foods = await foodRepository.getAvailableFood();
      emit(AvailableFoodLoaded(foods));
    } catch (e) {
      emit(FoodError(_message(e)));
    }
  }

  Future<void> _onAddFoodDonation(AddFoodDonation event, Emitter<FoodState> emit) async {
    emit(FoodLoading());
    try {
      final response = await foodRepository.addFood(event.foodData);
      emit(FoodActionSuccess((response['message'] ?? 'Donation added successfully!').toString()));
      add(LoadDonorStats()); // Refresh stats
    } catch (e) {
      emit(FoodError(_message(e)));
    }
  }

  void _onUpdateFoodStatus(UpdateFoodStatus event, Emitter<FoodState> emit) {
    // This will be used by Socket.io to trigger local state updates if needed
    // For now it can just trigger a refresh
    add(LoadDonorStats());
  }
}
