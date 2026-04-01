import 'package:equatable/equatable.dart';

abstract class VolunteerEvent extends Equatable {
  @override
  List<Object?> get props => [];
}

class LoadTasks extends VolunteerEvent {}

class AcceptTask extends VolunteerEvent {
  final int taskId;
  AcceptTask(this.taskId);

  @override
  List<Object?> get props => [taskId];
}

class RejectTask extends VolunteerEvent {
  final int taskId;
  RejectTask(this.taskId);

  @override
  List<Object?> get props => [taskId];
}

class UpdateStatus extends VolunteerEvent {
  final int taskId;
  final String status;
  final double? latitude;
  final double? longitude;
  final String? eta;

  UpdateStatus(this.taskId, this.status, {this.latitude, this.longitude, this.eta});

  @override
  List<Object?> get props => [taskId, status, latitude, longitude, eta];
}
