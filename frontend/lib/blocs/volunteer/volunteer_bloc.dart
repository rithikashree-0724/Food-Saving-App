import 'package:flutter_bloc/flutter_bloc.dart';
import '../../repositories/volunteer_repository.dart';
import 'volunteer_event.dart';
import 'volunteer_state.dart';

class VolunteerBloc extends Bloc<VolunteerEvent, VolunteerState> {
  final VolunteerRepository volunteerRepository;

  VolunteerBloc({required this.volunteerRepository}) : super(VolunteerInitial()) {
    on<LoadTasks>(_onLoadTasks);
    on<AcceptTask>(_onAcceptTask);
    on<RejectTask>(_onRejectTask);
    on<UpdateStatus>(_onUpdateStatus);
  }

  Future<void> _onLoadTasks(LoadTasks event, Emitter<VolunteerState> emit) async {
    emit(VolunteerLoading());
    try {
      final tasks = await volunteerRepository.getAvailableTasks();
      emit(TasksLoaded(tasks));
    } catch (e) {
      emit(VolunteerError(e.toString()));
    }
  }

  Future<void> _onAcceptTask(AcceptTask event, Emitter<VolunteerState> emit) async {
    emit(VolunteerLoading());
    try {
      final response = await volunteerRepository.acceptTask(event.taskId);
      emit(TaskAccepted(response['taskLogId']));
    } catch (e) {
      emit(VolunteerError(e.toString()));
    }
  }

  Future<void> _onUpdateStatus(UpdateStatus event, Emitter<VolunteerState> emit) async {
    try {
      await volunteerRepository.updateTaskStatus(
        event.taskId,
        event.status,
        latitude: event.latitude,
        longitude: event.longitude,
        eta: event.eta,
      );
      // Local state might not need update, or we could add a success state
    } catch (e) {
      emit(VolunteerError(e.toString()));
    }
  }

  Future<void> _onRejectTask(RejectTask event, Emitter<VolunteerState> emit) async {
    try {
      await volunteerRepository.rejectTask(event.taskId);
      emit(TaskRejected(event.taskId));
    } catch (e) {
      emit(VolunteerError(e.toString()));
    }
  }
}
