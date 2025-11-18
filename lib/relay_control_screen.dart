
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:developer' as developer;
import 'package:easy_localization/easy_localization.dart';
import 'relay_name_provider.dart';
import 'sensor_automation_screen.dart'; // Import the new screen

class RelayControlScreen extends StatefulWidget {
  const RelayControlScreen({super.key});

  @override
  State<RelayControlScreen> createState() => _RelayControlScreenState();
}

class _RelayControlScreenState extends State<RelayControlScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  RealtimeChannel? _relayChannel;

  final int _relayStateId = 1;

  bool _channel1 = false;
  bool _channel2 = false;
  bool _channel3 = false;
  bool _channel4 = false;

  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _loadInitialRelayState();
    _subscribeToRelayChanges();
  }

  @override
  void dispose() {
    _relayChannel?.unsubscribe();
    super.dispose();
  }

  Future<void> _loadInitialRelayState() async {
    try {
      final record = await _supabase
          .from('relay_control')
          .select()
          .eq('id', _relayStateId)
          .maybeSingle();

      if (mounted) {
        if (record != null) {
          _updateLocalState(record);
        } else {
          setState(() => _isLoading = false);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load relay state: $e';
          _isLoading = false;
        });
      }
    }
  }

  void _subscribeToRelayChanges() {
    _relayChannel = _supabase
        .channel('public:relay_control:id=eq.$_relayStateId')
        .onPostgresChanges(
      schema: 'public',
      table: 'relay_control',
      event: PostgresChangeEvent.all,
      filter: PostgresChangeFilter(
        type: PostgresChangeFilterType.eq,
        column: 'id',
        value: _relayStateId,
      ),
      callback: (payload) {
        final newRecord = payload.newRecord;
        if (mounted && newRecord.isNotEmpty) {
          _updateLocalState(newRecord);
        }
      },
    ).subscribe();
  }

  void _updateLocalState(Map<String, dynamic> record) {
    setState(() {
      _channel1 = record['channel_1'] ?? false;
      _channel2 = record['channel_2'] ?? false;
      _channel3 = record['channel_3'] ?? false;
      _channel4 = record['channel_4'] ?? false;
      _isLoading = false;
      _errorMessage = null;
    });
  }

  void _handleRelayToggle(int channel, bool newValue) {
    setState(() {
      switch (channel) {
        case 1:
          _channel1 = newValue;
          break;
        case 2:
          _channel2 = newValue;
          break;
        case 3:
          _channel3 = newValue;
          break;
        case 4:
          _channel4 = newValue;
          break;
      }
    });
    _upsertRelayStateInSupabase();
  }

  Future<void> _upsertRelayStateInSupabase() async {
    final newState = {
      'id': _relayStateId,
      'updated_at': DateTime.now().toIso8601String(),
      'channel_1': _channel1,
      'channel_2': _channel2,
      'channel_3': _channel3,
      'channel_4': _channel4,
    };

    try {
      await _supabase.from('relay_control').upsert(newState);
    } catch (e) {
      developer.log('Failed to upsert relay state: $e', name: 'relay_control');
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving state: $e')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('relay_control'.tr(), style: GoogleFonts.oswald()),
        actions: [
          IconButton(
            icon: const Icon(Icons.auto_awesome),
            tooltip: 'Sensor Automation'.tr(),
            onPressed: () {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const SensorAutomationScreen()),
              );
            },
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : _errorMessage != null
              ? Center(child: Text(_errorMessage!))
              : Consumer<RelayNameProvider>(
                  // Consume the provider to get names
                  builder: (context, nameProvider, child) {
                    return GridView.count(
                      crossAxisCount: 2, // 2 columns
                      padding: const EdgeInsets.all(16),
                      mainAxisSpacing: 16,
                      crossAxisSpacing: 16,
                      children: [
                        _buildRelayCard(nameProvider.getRelayName(1), _channel1, 1, Icons.lightbulb_outline),
                        _buildRelayCard(nameProvider.getRelayName(2), _channel2, 2, Icons.lightbulb_outline),
                        _buildRelayCard(nameProvider.getRelayName(3), _channel3, 3, Icons.lightbulb_outline),
                        _buildRelayCard(nameProvider.getRelayName(4), _channel4, 4, Icons.lightbulb_outline),
                      ],
                    );
                  },
                ),
    );
  }

  Widget _buildRelayCard(String title, bool value, int channel, IconData icon) {
    final bool isActive = value;

    return GestureDetector(
      onTap: () => _handleRelayToggle(channel, !value),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: isActive
              ? const LinearGradient(
                  colors: [Colors.yellow, Colors.orange],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                )
              : const LinearGradient(
                  colors: [Colors.grey, Colors.black12],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
          boxShadow: [
            BoxShadow(
              color: isActive ? Colors.yellow.withAlpha((255 * 0.5).round()) : Colors.black26,
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              size: 60,
              color: isActive ? Colors.yellowAccent : Colors.grey.shade700,
            ),
            const SizedBox(height: 16),
            Text(
              title,
              style: GoogleFonts.roboto(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isActive ? Colors.white : Colors.grey.shade800,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
              decoration: BoxDecoration(
                color: isActive ? Colors.yellow.shade700 : Colors.grey.shade400,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                isActive ? 'on'.tr() : 'off'.tr(),
                style: GoogleFonts.roboto(
                  fontSize: 14,
                  fontWeight: FontWeight.bold,
                  color: isActive ? Colors.black : Colors.white,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
