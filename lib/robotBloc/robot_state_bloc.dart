
import 'package:equatable/equatable.dart';

class RobotState extends Equatable {
  final bool connected;
  final bool locked;
  final bool loading;
  final List<int> angles;
  final String? error;

  const RobotState({
    this.connected = false,
    this.locked = false,
    this.loading = false,
    this.angles = const [90, 90, 90, 90, 45],
    this.error,
  });

  RobotState copyWith({
    bool? connected,
    bool? locked,
    bool? loading,
    List<int>? angles,
    String? error,
  }) {
    return RobotState(
      connected: connected ?? this.connected,
      locked: locked ?? this.locked,
      loading: loading ?? this.loading,
      angles: angles ?? this.angles,
      error: error,
    );
  }

  @override
  List<Object?> get props =>
      [connected, locked, loading, angles, error];
}
