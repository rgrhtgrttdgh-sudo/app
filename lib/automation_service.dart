
import 'dart:async';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'sensor_rule.dart';
import 'dart:developer' as developer;

class AutomationService {
  final SupabaseClient _supabase;
  List<SensorRule> _rules = [];
  RealtimeChannel? _dht11Channel;
  RealtimeChannel? _rulesChannel;

  // To prevent rapid-firing actions for the same condition
  final Map<int, DateTime> _lastActionTimestamps = {};
  final Duration _actionCooldown = const Duration(seconds: 10);

  AutomationService(this._supabase);

  void initialize() {
    developer.log('Initializing AutomationService...', name: 'AutomationService');
    _listenToRulesChanges();
    _listenToSensorReadings();
  }

  void dispose() {
    developer.log('Disposing AutomationService.', name: 'AutomationService');
    _dht11Channel?.unsubscribe();
    _rulesChannel?.unsubscribe();
  }

  void _listenToRulesChanges() {
    _rulesChannel = _supabase
        .channel('public:sensor_rules')
        .onPostgresChanges(
            event: PostgresChangeEvent.all,
            schema: 'public',
            table: 'sensor_rules',
            callback: (payload) {
              developer.log('Sensor rules have changed. Refetching...', name: 'AutomationService');
              _fetchRules();
            })
        .subscribe((status, [_]) async {
          if (status == RealtimeSubscribeStatus.subscribed) {
             developer.log('Successfully subscribed to sensor_rules changes. Fetching initial rules...', name: 'AutomationService');
            _fetchRules();
          }
        });
  }

  Future<void> _fetchRules() async {
    try {
      final response = await _supabase.from('sensor_rules').select();
      _rules = (response as List).map((e) => SensorRule.fromMap(e)).toList();
      developer.log('Fetched ${_rules.length} sensor rules.', name: 'AutomationService');
    } catch (e) {
      developer.log('Error fetching sensor rules: $e', name: 'AutomationService', error: e);
    }
  }

  void _listenToSensorReadings() {
    _dht11Channel = _supabase
        .channel('public:dht11_readings')
        .onPostgresChanges(
      schema: 'public',
      table: 'dht11_readings',
      event: PostgresChangeEvent.insert,
      callback: (payload) {
        final newReading = payload.newRecord;
        developer.log('New sensor reading received: $newReading', name: 'AutomationService');
        _evaluateRules(newReading);
      },
    ).subscribe();
  }

  void _evaluateRules(Map<String, dynamic> reading) {
    final double? temp = (reading['temperature'] as num?)?.toDouble();
    final double? hum = (reading['humidity'] as num?)?.toDouble();

    if (temp == null && hum == null) return;

    for (final rule in _rules) {
       final double? sensorValue = rule.sensor == SensorType.temperature ? temp : hum;
       if(sensorValue == null) continue; // Skip if the reading doesn't have the sensor value for this rule

      bool conditionMet = false;
      if (rule.operator == Operator.greaterThan) {
        if (sensorValue > rule.threshold) {
          conditionMet = true;
        }
      } else if (rule.operator == Operator.lessThan) {
        if (sensorValue < rule.threshold) {
          conditionMet = true;
        }
      }

      if (conditionMet) {
        developer.log('Rule met: ${rule.id}. Sensor: ${rule.sensor}, Value: $sensorValue, Threshold: ${rule.threshold}', name: 'AutomationService');
        _executeAction(rule);
      }
    }
  }

  Future<void> _executeAction(SensorRule rule) async {
    // Cooldown check to avoid spamming actions
    final now = DateTime.now();
    if (_lastActionTimestamps.containsKey(rule.id)) {
      final timeSinceLastAction = now.difference(_lastActionTimestamps[rule.id]!);
      if (timeSinceLastAction < _actionCooldown) {
        developer.log('Cooldown active for rule ${rule.id}. Skipping action.', name: 'AutomationService');
        return;
      }
    }

    final String channelColumn = 'channel_${rule.relayChannel}';
    final bool actionValue = rule.action == SensorRuleAction.turnOn;

    try {
      developer.log('Executing action for rule ${rule.id}: Setting $channelColumn to $actionValue', name: 'AutomationService');
      await _supabase.from('relay_control').update({channelColumn: actionValue}).eq('id', 1); // Assuming relay control ID is 1
      _lastActionTimestamps[rule.id!] = now;
    } catch (e) {
      developer.log('Error executing action for rule ${rule.id}: $e', name: 'AutomationService', error: e);
    }
  }
}
