
import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'robot_event_bloc.dart';
import 'robot_state_bloc.dart';
import '../../core/network/robot_websocket_client.dart';

class RobotBloc extends Bloc<RobotEvent, RobotState> {
  final RobotWebSocketClient client;

  StreamSubscription? _messageSubscription;
  StreamSubscription? _connectionSubscription;

  RobotBloc(this.client) : super(const RobotState()) {

    on<ConnectRobot>((event, emit) async {
      emit(state.copyWith(loading: true, error: null));

      try {
        await client.connect();
      } catch (e) {
        emit(state.copyWith(
          connected: false,
          loading: false,
          error: e.toString(),
        ));
        return;
      }

      emit(state.copyWith(
        connected: true,
        loading: false,
      ));
    });

    on<DisconnectRobot>((event, emit) async {
      await client.disconnect();
      emit(state.copyWith(connected: false));
    });

    on<MoveJoint>((event, emit) {
      if (!state.connected || state.locked) return;

      client.moveJoint(event.jointId, event.angle);

      final updatedAngles = List<int>.from(state.angles);
      updatedAngles[event.jointId - 1] = event.angle;

      emit(state.copyWith(angles: updatedAngles));
    });

    on<MoveAllJoints>((event, emit) {
      if (!state.connected || state.locked) return;
      if (event.angles.length != 5) return;

      client.moveAll(event.angles);

      emit(state.copyWith(angles: event.angles));
    });

    on<HomeRobot>((event, emit) {
      if (!state.connected || state.locked) return;

      client.moveHome();

      emit(state.copyWith(
        angles: [90, 90, 90, 90, 45],
      ));
    });

    on<StopRobot>((event, emit) {
      if (!state.connected) return;

      client.stop();
      emit(state.copyWith(locked: true));
    });

    on<ResumeRobot>((event, emit) {
      if (!state.connected) return;

      client.resume();
      emit(state.copyWith(locked: false));
    });

    on<RobotMessageReceived>((event, emit) {
      final message = event.message;

      if (message['type'] == 'robot_status') {
        final receivedAngles = message['angles'];

        emit(state.copyWith(
          connected: message['connected'] == true,
          locked: message['locked'] == true,
          angles: receivedAngles is List &&
              receivedAngles.length == 5
              ? receivedAngles.map((e) => (e as num).toInt()).toList()
              : state.angles,
        ));
      }

      if (message['type'] == 'error') {
        emit(state.copyWith(
          error: message['message']?.toString(),
        ));
      }
    });

    on<RobotConnectionChanged>((event, emit) {
      emit(state.copyWith(
        connected: event.connected,
        loading: false,
      ));
    });

    _messageSubscription = client.messages.listen((message) {
      add(RobotMessageReceived(message));
    });

    _connectionSubscription =
        client.connectionStatus.listen((connected) {
          add(RobotConnectionChanged(connected));
        });
  }

  @override
  Future<void> close() async {
    await _messageSubscription?.cancel();
    await _connectionSubscription?.cancel();
    await client.dispose();
    return super.close();
  }
}
