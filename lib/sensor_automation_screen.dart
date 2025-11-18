
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'sensor_rule.dart';
import 'relay_name_provider.dart';
import 'package:provider/provider.dart';
import 'edit_sensor_rule_screen.dart'; // Import the new screen

class SensorAutomationScreen extends StatefulWidget {
  const SensorAutomationScreen({super.key});

  @override
  State<SensorAutomationScreen> createState() => _SensorAutomationScreenState();
}

class _SensorAutomationScreenState extends State<SensorAutomationScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  late Future<List<SensorRule>> _rulesFuture;

  @override
  void initState() {
    super.initState();
    _rulesFuture = _fetchRules();
  }

  Future<List<SensorRule>> _fetchRules() async {
    try {
      final response = await _supabase.from('sensor_rules').select().order('id', ascending: true);
      final rules = (response as List).map((e) => SensorRule.fromMap(e)).toList();
      return rules;
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error fetching rules: $e'), backgroundColor: Colors.red),
        );
      }
      return [];
    }
  }

  Future<void> _navigateAndRefresh() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const EditSensorRuleScreen()),
    );

    if (result == true && mounted) {
      setState(() {
        _rulesFuture = _fetchRules();
      });
    }
  }
  
  Future<void> _navigateToEdit(SensorRule rule) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => EditSensorRuleScreen(rule: rule)),
    );

    if (result == true && mounted) {
       setState(() {
        _rulesFuture = _fetchRules();
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Sensor Based Automation'.tr()),
      ),
      body: FutureBuilder<List<SensorRule>>(
        future: _rulesFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError) {
            return Center(child: Text('Error: ${snapshot.error}'));
          }

          final rules = snapshot.data ?? [];

          if (rules.isEmpty) {
            return Center(
              child: Text(
                'No sensor rules yet.'.tr(),
                style: Theme.of(context).textTheme.headlineSmall,
              ),
            );
          }

          return ListView.builder(
            itemCount: rules.length,
            padding: const EdgeInsets.all(8.0),
            itemBuilder: (context, index) {
              final rule = rules[index];
              return _buildRuleCard(rule);
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _navigateAndRefresh,
        tooltip: 'Add New Rule'.tr(),
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildRuleCard(SensorRule rule) {
    final nameProvider = Provider.of<RelayNameProvider>(context, listen: false);
    final relayName = nameProvider.getRelayName(rule.relayChannel);
    final sensorName = rule.sensor == SensorType.temperature ? 'Temperature'.tr() : 'Humidity'.tr();
    final operatorSymbol = rule.operator == Operator.greaterThan ? '>' : '<';
    final actionText = rule.action == SensorRuleAction.turnOn ? 'Turn ON'.tr() : 'Turn OFF'.tr();

    return Card(
      margin: const EdgeInsets.symmetric(vertical: 8.0),
      child: ListTile(
        title: Text(
          'If $sensorName $operatorSymbol ${rule.threshold}${rule.sensor == SensorType.temperature ? '°C' : '%'}',
          style: Theme.of(context).textTheme.titleLarge,
        ),
        subtitle: Text(
          'Then $actionText $relayName',
          style: Theme.of(context).textTheme.titleMedium,
        ),
        trailing: const Icon(Icons.edit),
        onTap: () => _navigateToEdit(rule),
      ),
    );
  }
}
