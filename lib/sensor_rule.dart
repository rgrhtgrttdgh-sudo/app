
import 'package:flutter/material.dart';

// Enum for the sensor type
enum SensorType { temperature, humidity }

// Enum for the comparison operator
enum Operator { greaterThan, lessThan }

// Enum for the action to be performed
enum SensorRuleAction { turnOn, turnOff }

class SensorRule {
  final int? id;
  final SensorType sensor;
  final Operator operator;
  final double threshold;
  final int relayChannel;
  final SensorRuleAction action;

  const SensorRule({
    this.id,
    required this.sensor,
    required this.operator,
    required this.threshold,
    required this.relayChannel,
    required this.action,
  });

  // Factory to create a rule from a map from the database
  factory SensorRule.fromMap(Map<String, dynamic> map) {
    return SensorRule(
      id: map['id'] as int?,
      sensor: (map['sensor'] as String) == 'temperature'
          ? SensorType.temperature
          : SensorType.humidity,
      operator: (map['operator'] as String) == '>'
          ? Operator.greaterThan
          : Operator.lessThan,
      threshold: (map['threshold'] as num).toDouble(),
      relayChannel: map['channel_number'] as int,
      action: (map['action'] as bool)
          ? SensorRuleAction.turnOn
          : SensorRuleAction.turnOff,
    );
  }

  // Method to convert a rule to a map for the database
  Map<String, dynamic> toMap() {
    return {
      'sensor': sensor == SensorType.temperature ? 'temperature' : 'humidity',
      'operator': operator == Operator.greaterThan ? '>' : '<',
      'threshold': threshold,
      'channel_number': relayChannel,
      'action': action == SensorRuleAction.turnOn,
    };
  }
}
