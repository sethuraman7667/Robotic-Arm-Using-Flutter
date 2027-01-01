
import 'package:equatable/equatable.dart';

abstract class RobotEvent extends Equatable {
  const RobotEvent();

  @override
  List<Object?> get props => [];
}

class ConnectRobot extends RobotEvent {}

class DisconnectRobot extends RobotEvent {}

class MoveJoint extends RobotEvent {
  final int jointId;
  final int angle;

  const MoveJoint(this.jointId, this.angle);

  @override
  List<Object?> get props => [jointId, angle];
}

class MoveAllJoints extends RobotEvent {
  final List<int> angles;

  const MoveAllJoints(this.angles);

  @override
  List<Object?> get props => [angles];
}

class HomeRobot extends RobotEvent {}

class StopRobot extends RobotEvent {}

class ResumeRobot extends RobotEvent {}

class RobotMessageReceived extends RobotEvent {
  final Map<String, dynamic> message;

  const RobotMessageReceived(this.message);

  @override
  List<Object?> get props => [message];
}

class RobotConnectionChanged extends RobotEvent {
  final bool connected;

  const RobotConnectionChanged(this.connected);

  @override
  List<Object?> get props => [connected];
}
