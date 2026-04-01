import 'package:equatable/equatable.dart';

abstract class VolunteerState extends Equatable {
  @override
  List<Object?> get props => [];
}

class VolunteerInitial extends VolunteerState {}

class VolunteerLoading extends VolunteerState {}

class TasksLoaded extends VolunteerState {
  final List<dynamic> tasks;
  TasksLoaded(this.tasks);

  @override
  List<Object?> get props => [tasks];
}

class TaskAccepted extends VolunteerState {
  final int taskLogId;
  TaskAccepted(this.taskLogId);

  @override
  List<Object?> get props => [taskLogId];
}

class TaskRejected extends VolunteerState {
  final int taskId;
  TaskRejected(this.taskId);

  @override
  List<Object?> get props => [taskId];
}

class VolunteerError extends VolunteerState {
  final String message;
  VolunteerError(this.message);

  @override
  List<Object?> get props => [message];
}
