
#include <WiFi.h>
#include <Wire.h>
#include <Adafruit_PWMServoDriver.h>
#include <WebSocketsServer.h>
#include <ArduinoJson.h>

// -------- WIFI CONFIG --------

const char* WIFI_SSID = "ROBOT_ARM";
const char* WIFI_PASSWORD = "robot1234";

// -------- HARDWARE CONFIG --------

#define SDA_PIN 21
#define SCL_PIN 22

#define SERVO_FREQ 50

Adafruit_PWMServoDriver pwm(0x40);

WebSocketsServer webSocket(8080);

// -------- SERVO CONFIG --------

#define SERVO_COUNT 4

struct ServoConfig {
  uint8_t channel;
  int minAngle;
  int maxAngle;
  int minPulse;
  int maxPulse;
  int currentAngle;
};

// CH0, CH1 = MG90S
// CH2, CH3 = SG90

ServoConfig servos[SERVO_COUNT] = {
  {0, 0, 180, 600, 2300, 90},
  {1, 0, 180, 600, 2300, 90},
  {2, 0, 180, 600, 2300, 90},
  {3, 0, 180, 600, 2300, 90}
};

const int HOME_POSITION[SERVO_COUNT] = {
  90, 90, 90, 90
};

bool motionLocked = false;

// -------- SERVO CONTROL --------

void moveServo(int jointId, int angle) {

  if (jointId < 1 || jointId > SERVO_COUNT) {
    return;
  }

  ServoConfig &servo = servos[jointId - 1];

  angle = constrain(
    angle,
    servo.minAngle,
    servo.maxAngle
  );

  int pulse = map(
    angle,
    0,
    180,
    servo.minPulse,
    servo.maxPulse
  );

  int pwmValue = (int)(
    pulse * SERVO_FREQ * 4096.0 / 1000000.0
  );

  pwm.setPWM(servo.channel, 0, pwmValue);

  servo.currentAngle = angle;

  Serial.printf(
    "Joint %d -> %d degrees\n",
    jointId,
    angle
  );
}

// -------- MOVE ALL JOINTS --------

void moveAllServos(JsonArray angles) {

  if (angles.size() != SERVO_COUNT) {
    return;
  }

  int requested[SERVO_COUNT];

  // Validate all angles before moving

  for (int i = 0; i < SERVO_COUNT; i++) {

    if (angles[i].isNull()) {
      return;
    }

    int angle = angles[i].as<int>();

    if (angle < servos[i].minAngle ||
        angle > servos[i].maxAngle) {
      Serial.println("Invalid angle");
      return;
    }

    requested[i] = angle;
  }

  for (int i = 0; i < SERVO_COUNT; i++) {
    moveServo(i + 1, requested[i]);
  }
}

// -------- HOME POSITION --------

void moveHome() {

  for (int i = 0; i < SERVO_COUNT; i++) {

    moveServo(i + 1, HOME_POSITION[i]);

    delay(100);
  }
}

// -------- SEND STATUS --------

void sendStatus(uint8_t clientNum) {

  JsonDocument doc;

  doc["type"] = "robot_status";
  doc["connected"] = true;
  doc["locked"] = motionLocked;

  JsonArray angles = doc["angles"].to<JsonArray>();

  for (int i = 0; i < SERVO_COUNT; i++) {
    angles.add(servos[i].currentAngle);
  }

  String output;

  serializeJson(doc, output);

  webSocket.sendTXT(clientNum, output);
}

// -------- WEBSOCKET EVENT --------

void webSocketEvent(
  uint8_t clientNum,
  WStype_t type,
  uint8_t *payload,
  size_t length
) {

  if (type == WStype_CONNECTED) {

    Serial.println("Flutter connected");

    sendStatus(clientNum);

    return;
  }

  if (type == WStype_DISCONNECTED) {

    Serial.println("Flutter disconnected");

    return;
  }

  if (type != WStype_TEXT) {
    return;
  }

  JsonDocument doc;

  DeserializationError error =
    deserializeJson(doc, payload, length);

  if (error) {

    webSocket.sendTXT(
      clientNum,
      "{\"type\":\"error\",\"message\":\"Invalid JSON\"}"
    );

    return;
  }

  const char* command = doc["type"] | "";

  // -------- GET STATUS --------

  if (strcmp(command, "get_status") == 0) {
    sendStatus(clientNum);
    return;
  }

  // -------- LOCK MOTION --------

  if (strcmp(command, "stop") == 0) {

    motionLocked = true;

    sendStatus(clientNum);

    return;
  }

  // -------- UNLOCK MOTION --------

  if (strcmp(command, "resume") == 0) {

    motionLocked = false;

    sendStatus(clientNum);

    return;
  }

  if (motionLocked) {
    return;
  }

  // -------- SINGLE MOTOR --------

  if (strcmp(command, "move_joint") == 0) {

    if (!doc["joint_id"].is<int>() ||
        !doc["angle"].is<int>()) {
      return;
    }

    int jointId = doc["joint_id"].as<int>();
    int angle = doc["angle"].as<int>();

    if (jointId < 1 || jointId > SERVO_COUNT ||
        angle < 0 || angle > 180) {
      return;
    }

    moveServo(jointId, angle);

    sendStatus(clientNum);

    return;
  }

  // -------- ALL MOTORS --------

  if (strcmp(command, "move_all") == 0) {

    if (!doc["angles"].is<JsonArray>()) {
      return;
    }

    moveAllServos(doc["angles"].as<JsonArray>());

    sendStatus(clientNum);

    return;
  }

  // -------- HOME --------

  if (strcmp(command, "home") == 0) {

    moveHome();

    sendStatus(clientNum);

    return;
  }

  webSocket.sendTXT(
    clientNum,
    "{\"type\":\"error\",\"message\":\"Unknown command\"}"
  );
}

// -------- SETUP --------

void setup() {

  Serial.begin(115200);

  Serial.println("Starting 4 DOF Robot Arm...");

  // Initialize I2C
  Wire.begin(SDA_PIN, SCL_PIN);

  // Initialize PCA9685
  pwm.begin();

  pwm.setOscillatorFrequency(27000000);

  pwm.setPWMFreq(SERVO_FREQ);

  delay(500);

  // Initialize servo positions
  moveHome();

  // Start WiFi Access Point
  WiFi.mode(WIFI_AP);

  WiFi.softAP(WIFI_SSID, WIFI_PASSWORD);

  Serial.print("ESP32 IP: ");

  Serial.println(WiFi.softAPIP());

  // Start WebSocket
  webSocket.begin();

  webSocket.onEvent(webSocketEvent);

  Serial.println("WebSocket started on port 8080");

  Serial.println("Robot Ready!");
}

// -------- LOOP --------

void loop() {

  webSocket.loop();

}
