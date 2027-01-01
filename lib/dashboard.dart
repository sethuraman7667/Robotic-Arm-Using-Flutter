
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import './robotBloc/robot_bloc.dart';
import './robotBloc/robot_event_bloc.dart';
import './robotBloc/robot_state_bloc.dart';

class RobotControlPage extends StatelessWidget {
  const RobotControlPage({super.key});

  static const jointNames = [
    'Base',
    'Shoulder',
    'Elbow',
    'Wrist',
    'Gripper',
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Robot Arm Controller'),
      ),
      body: BlocBuilder<RobotBloc, RobotState>(
        builder: (context, state) {
          final bloc = context.read<RobotBloc>();

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Card(
                child: ListTile(
                  leading: Icon(
                    Icons.circle,
                    color: state.connected
                        ? Colors.green
                        : Colors.red,
                  ),
                  title: Text(
                    state.connected
                        ? 'Robot Connected'
                        : 'Robot Disconnected',
                  ),
                  subtitle: Text(
                    state.locked ? 'Motion Locked' : 'Ready',
                  ),
                  trailing: state.loading
                      ? const CircularProgressIndicator()
                      : FilledButton(
                    onPressed: () {
                      if (state.connected) {
                        bloc.add(DisconnectRobot());
                      } else {
                        bloc.add(ConnectRobot());
                      }
                    },
                    child: Text(
                      state.connected ? 'Disconnect' : 'Connect',
                    ),
                  ),
                ),
              ),

              if (state.error != null)
                Text(
                  state.error!,
                  style: const TextStyle(color: Colors.red),
                ),

              const SizedBox(height: 20),

              ...List.generate(5, (index) {
                final angle = state.angles[index];

                return Card(
                  child: Padding(
                    padding: const EdgeInsets.all(12),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment:
                          MainAxisAlignment.spaceBetween,
                          children: [
                            Text(
                              jointNames[index],
                              style: const TextStyle(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            Text('$angle°'),
                          ],
                        ),

                        Slider(
                          value: angle.toDouble(),
                          min: 0,
                          max: 180,
                          divisions: 180,
                          onChanged: state.connected && !state.locked
                              ? (value) {
                            bloc.add(
                              MoveJoint(index + 1, value.round()),
                            );
                          }
                              : null,
                        ),
                      ],
                    ),
                  ),
                );
              }),

              const SizedBox(height: 16),

              FilledButton.icon(
                onPressed: state.connected && !state.locked
                    ? () => bloc.add(HomeRobot())
                    : null,
                icon: const Icon(Icons.home),
                label: const Text('Home Position'),
              ),

              const SizedBox(height: 10),

              Row(
                children: [
                  Expanded(
                    child: OutlinedButton(
                      onPressed: state.connected && !state.locked
                          ? () => bloc.add(StopRobot())
                          : null,
                      child: const Text('Lock Motion'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: state.connected && state.locked
                          ? () => bloc.add(ResumeRobot())
                          : null,
                      child: const Text('Resume'),
                    ),
                  ),
                ],
              ),
            ],
          );
        },
      ),
    );
  }
}
