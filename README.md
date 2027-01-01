# Robotic Arm Using Flutter

A Flutter controller for a Wi-Fi-enabled robotic arm powered by an ESP32. The ESP32 creates a wireless access point and exposes a WebSocket server, while the Flutter application sends joint and motion commands and displays connection, lock, and angle status.

## Features

- Connects to and disconnects from the robot
- Controls individual joints with `0-180` degree sliders
- Moves the arm to a home position
- Locks and resumes motion
- Displays connection and motion status
- Uses JSON commands over WebSockets
- Controls four servos through a PCA9685 PWM driver

## Hardware

- ESP32
- Adafruit PCA9685 16-channel PWM servo driver
- Four servo motors
- External servo power supply
- Common ground between the ESP32 and servo power supply

The firmware uses these PCA9685 channels:

| Joint | Channel | Initial angle |
| --- | --- | --- |
| Base | 0 | 90 degrees |
| Shoulder | 1 | 90 degrees |
| Elbow | 2 | 90 degrees |
| Wrist | 3 | 90 degrees |

The default hardware configuration is:

- PCA9685 I2C address: `0x40`
- ESP32 SDA pin: `21`
- ESP32 SCL pin: `22`
- Servo frequency: `50 Hz`
- Servo pulse range: `600-2300 us`

## Wi-Fi and WebSocket

The ESP32 runs as a Wi-Fi access point:

| Setting | Value |
| --- | --- |
| SSID | `ROBOT_ARM` |
| Password | `robot1234` |
| WebSocket address | `ws://192.168.4.1:8080` |

Connect the device running the Flutter application to the `ROBOT_ARM` network before pressing **Connect**.

## Flutter Setup

### Requirements

- Flutter SDK
- Dart SDK
- A device or emulator with network access

This project uses:

- `flutter_bloc`
- `equatable`
- `web_socket_channel`
- `cupertino_icons`
- `flutter_lints`

### Run

```bash
flutter pub get
flutter run
```

The app connects to `192.168.4.1:8080` by default. To use a different ESP32 address or network configuration, update the URI in:

```text
lib/core/network/robot_websocket_client.dart
```

## ESP32 Firmware Setup

Install the following Arduino libraries:

- `Adafruit PWM Servo Driver Library`
- `WebSockets` by Markus Sattler
- `ArduinoJson`

For ESP32 support, select an ESP32 board in the Arduino IDE, open `flutter_robotic_arm.ino`, and upload it to the ESP32.

Open the serial monitor at `115200` baud to view connection and servo status messages.

## WebSocket Protocol

The Flutter client sends JSON commands to the ESP32.

### Move one joint

```json
{
  "type": "move_joint",
  "joint_id": 1,
  "angle": 90
}
```

### Move the arm home

```json
{
  "type": "home"
}
```

### Lock motion

```json
{
  "type": "stop"
}
```

### Resume motion

```json
{
  "type": "resume"
}
```

### Request status

```json
{
  "type": "get_status"
}
```

The ESP32 sends status messages in this format:

```json
{
  "type": "robot_status",
  "connected": true,
  "locked": false,
  "angles": [90, 90, 90, 90]
}
```

## Project Structure

```text
lib/
  main.dart                         # App entry point and Bloc provider
  dashboard.dart                    # Robot control interface
  core/network/
    robot_websocket_client.dart     # WebSocket connection and commands
  robotBloc/
    robot_bloc.dart                 # Application state and event handling
    robot_event_bloc.dart           # Robot events
    robot_state_bloc.dart           # Robot state
flutter_robotic_arm.ino             # ESP32 and PCA9685 firmware
pubspec.yaml                        # Flutter dependencies
```

## Current Limitation

The ESP32 firmware defines four servos, while the Flutter dashboard currently presents five joint controls, including a Gripper control. The firmware does not currently implement a fifth servo or return a fifth angle in status messages. Joint control beyond the first four channels should be enabled in both the firmware and Flutter application before use.

## License

This project is licensed under the MIT License. See [LICENSE](LICENSE).
