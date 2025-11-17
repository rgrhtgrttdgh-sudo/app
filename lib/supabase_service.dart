import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:developer' as developer;

class SupabaseService {
  final SupabaseClient client = Supabase.instance.client;
  RealtimeChannel? _sensorChannel;

  /// Initialize real-time subscription for sensor_data
  void subscribeToSensorData({
    required Function(Map<String, dynamic>) onData,
    required Function(String) onError,
  }) {
    _sensorChannel = client.channel('public:sensor_data').onPostgresChanges(
      event: PostgresChangeEvent.all,
      schema: 'public',
      table: 'sensor_data',
      callback: (payload) {
        if (payload.eventType == PostgresChangeEvent.insert ||
            payload.eventType == PostgresChangeEvent.update) {
          onData(payload.newRecord);
        }
      },
    ).subscribe((status, [error]) {
      if (status != RealtimeSubscribeStatus.subscribed) {
        onError(error?.toString() ?? 'Unknown subscription error');
      } else {
        developer.log('Subscribed to sensor_data realtime channel');
      }
    });
  }

  /// Unsubscribe from channel
  void unsubscribe() {
    _sensorChannel?.unsubscribe();
  }

  /// Fetch latest sensor record
  Future<Map<String, dynamic>?> fetchLatestSensorData() async {
    try {
      final record = await client
          .from('sensor_data')
          .select()
          .order('created_at', ascending: false)
          .limit(1)
          .maybeSingle();
      return record;
    } catch (e) {
      developer.log('Error fetching latest sensor data: $e');
      return null;
    }
  }
}
