
import 'dart:async';
import 'dart:convert';

import 'package:web_socket_channel/web_socket_channel.dart';

class RobotWebSocketClient {
  WebSocketChannel? _channel;
  StreamSubscription? _subscription;

  final _messageController =
  StreamController<Map<String, dynamic>>.broadcast();

  final _connectionController =
  StreamController<bool>.broadcast();

  bool _isConnected = false;

  bool get isConnected => _isConnected;

  Stream<Map<String, dynamic>> get messages =>
      _messageController.stream;

  Stream<bool> get connectionStatus =>
      _connectionController.stream;

  Future<void> connect() async {
    if (_isConnected) return;

    try {
      final uri = Uri.parse('ws://192.168.4.1:8080');

      _channel = WebSocketChannel.connect(uri);

      await _channel!.ready;

      _isConnected = true;
      _connectionController.add(true);

      _subscription = _channel!.stream.listen(
            (event) {
          try {
            final data = jsonDecode(event);

            if (data is Map<String, dynamic>) {
              _messageController.add(data);
            }
          } catch (e) {
            print('Invalid WebSocket message: $e');
          }
        },
        onError: (error) {
          _handleDisconnect();
        },
        onDone: () {
          _handleDisconnect();
        },
        cancelOnError: true,
      );

      print('Robot connected successfully');

      getStatus();

    } catch (e) {
      print('Connection failed: $e');
      _handleDisconnect();
      rethrow;
    }
  }

  void sendCommand(Map<String, dynamic> command) {
    if (!_isConnected || _channel == null) {
      print('Robot is not connected');
      return;
    }

    _channel!.sink.add(jsonEncode(command));
  }

  void moveJoint(int jointId, int angle) {
    sendCommand({
      'type': 'move_joint',
      'joint_id': jointId,
      'angle': angle,
    });
  }

  void moveAll(List<int> angles) {
    if (angles.length != 5) return;

    sendCommand({
      'type': 'move_all',
      'angles': angles,
    });
  }

  void moveHome() {
    sendCommand({
      'type': 'home',
    });
  }

  void stop() {
    sendCommand({
      'type': 'stop',
    });
  }

  void resume() {
    sendCommand({
      'type': 'resume',
    });
  }

  void getStatus() {
    sendCommand({
      'type': 'get_status',
    });
  }

  void _handleDisconnect() {
    if (!_isConnected) return;

    _isConnected = false;
    _connectionController.add(false);

    print('Robot disconnected');
  }

  Future<void> disconnect() async {
    await _subscription?.cancel();

    await _channel?.sink.close();

    _channel = null;

    if (_isConnected) {
      _isConnected = false;
      _connectionController.add(false);
    }
  }

  Future<void> dispose() async {
    await disconnect();
    await _messageController.close();
    await _connectionController.close();
  }
}
