import 'package:flutter_bloc/flutter_bloc.dart';
import '../../repositories/ngo_repository.dart';
import 'ngo_event.dart';
import 'ngo_state.dart';

class NgoBloc extends Bloc<NgoEvent, NgoState> {
  final NgoRepository ngoRepository;

  NgoBloc({required this.ngoRepository}) : super(NgoInitial()) {
    on<LoadNgoDashboard>(_onLoadDashboard);
    on<RequestFoodDonation>(_onRequestFood);
    on<ConfirmDelivery>(_onConfirmDelivery);
  }

  Future<void> _onLoadDashboard(LoadNgoDashboard event, Emitter<NgoState> emit) async {
    emit(NgoLoading());
    try {
      final data = await ngoRepository.getNgoDashboard();
      emit(NgoDashboardLoaded(data));
    } catch (e) {
      emit(NgoError(e.toString()));
    }
  }

  Future<void> _onRequestFood(RequestFoodDonation event, Emitter<NgoState> emit) async {
    emit(NgoLoading());
    try {
      final response = await ngoRepository.requestFood(event.foodId);
      emit(NgoActionSuccess(response['message']));
      add(LoadNgoDashboard()); // Refresh dashboard after request
    } catch (e) {
      emit(NgoError(e.toString()));
    }
  }

  Future<void> _onConfirmDelivery(ConfirmDelivery event, Emitter<NgoState> emit) async {
    emit(NgoLoading());
    try {
      final response = await ngoRepository.confirmDelivery(event.taskId);
      emit(NgoActionSuccess(response['message']));
      add(LoadNgoDashboard()); 
    } catch (e) {
      emit(NgoError(e.toString()));
    }
  }
}
