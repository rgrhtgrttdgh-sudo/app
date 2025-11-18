
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:provider/provider.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'sensor_rule.dart';
import 'relay_name_provider.dart';

class EditSensorRuleScreen extends StatefulWidget {
  final SensorRule? rule;

  const EditSensorRuleScreen({super.key, this.rule});

  @override
  State<EditSensorRuleScreen> createState() => _EditSensorRuleScreenState();
}

class _EditSensorRuleScreenState extends State<EditSensorRuleScreen> {
  final _formKey = GlobalKey<FormState>();
  final SupabaseClient _supabase = Supabase.instance.client;

  // Form state variables
  late SensorType _selectedSensor;
  late Operator _selectedOperator;
  late int _selectedChannel;
  late SensorRuleAction _selectedAction;
  final TextEditingController _thresholdController = TextEditingController();

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();
    if (widget.rule != null) {
      // Editing existing rule
      _selectedSensor = widget.rule!.sensor;
      _selectedOperator = widget.rule!.operator;
      _selectedChannel = widget.rule!.relayChannel;
      _selectedAction = widget.rule!.action;
      _thresholdController.text = widget.rule!.threshold.toString();
    } else {
      // Adding new rule - set defaults
      _selectedSensor = SensorType.temperature;
      _selectedOperator = Operator.greaterThan;
      _selectedChannel = 1;
      _selectedAction = SensorRuleAction.turnOn;
    }
  }

  @override
  void dispose() {
    _thresholdController.dispose();
    super.dispose();
  }

  Future<void> _saveRule() async {
    if (!_formKey.currentState!.validate()) {
      return; // If form is not valid, do nothing
    }

    setState(() => _isLoading = true);

    final newRule = {
      'sensor': _selectedSensor == SensorType.temperature ? 'temperature' : 'humidity',
      'operator': _selectedOperator == Operator.greaterThan ? '>' : '<',
      'threshold': double.parse(_thresholdController.text),
      'channel_number': _selectedChannel,
      'action': _selectedAction == SensorRuleAction.turnOn,
    };

    try {
      if (widget.rule?.id != null) {
        final ruleId = widget.rule!.id!;
        await _supabase.from('sensor_rules').update(newRule).eq('id', ruleId);
      } else {
        await _supabase.from('sensor_rules').insert(newRule);
      }

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Rule saved successfully'.tr()), backgroundColor: Colors.green),
        );
        Navigator.of(context).pop(true); // Return true to signal a refresh
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error saving rule: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  Future<void> _deleteRule() async {
    if (widget.rule?.id == null) return;

    final confirm = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: Text('Delete Rule'.tr()),
            content: Text('Are you sure you want to delete this rule?'.tr()),
            actions: [
              TextButton(onPressed: () => Navigator.of(context).pop(false), child: Text('Cancel'.tr())),
              TextButton(
                onPressed: () => Navigator.of(context).pop(true),
                child: Text('Delete'.tr(), style: TextStyle(color: Theme.of(context).colorScheme.error)),
              ),
            ],
          ),
        ) ??
        false;

    if (!confirm) return;

    setState(() => _isLoading = true);

    try {
      final ruleId = widget.rule!.id!;
      await _supabase.from('sensor_rules').delete().eq('id', ruleId);
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Rule deleted successfully'.tr()), backgroundColor: Colors.green),
        );
        Navigator.of(context).pop(true); // Refresh list
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error deleting rule: $e'), backgroundColor: Colors.red),
        );
      }
    } finally {
      if (mounted) {
        setState(() => _isLoading = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final nameProvider = Provider.of<RelayNameProvider>(context, listen: false);
    final String title = (widget.rule == null ? 'Add Rule' : 'Edit Rule').tr();

    return Scaffold(
      appBar: AppBar(
        title: Text(title),
        actions: [
          if (widget.rule != null)
            IconButton(
              tooltip: 'Delete Rule'.tr(),
              icon: const Icon(Icons.delete),
              onPressed: _isLoading ? null : _deleteRule,
            ),
          IconButton(
            tooltip: 'Save'.tr(),
            icon: _isLoading ? const CircularProgressIndicator(color: Colors.white) : const Icon(Icons.save),
            onPressed: _isLoading ? null : _saveRule,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Form(
                key: _formKey,
                child: ListView(
                  children: [
                    const Text('IF', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    // Sensor Type Dropdown
                    DropdownButtonFormField<SensorType>(
                      initialValue: _selectedSensor,
                      decoration: InputDecoration(labelText: 'Sensor'.tr(), border: const OutlineInputBorder()),
                      items: [
                        DropdownMenuItem(value: SensorType.temperature, child: Text('Temperature'.tr())),
                        DropdownMenuItem(value: SensorType.humidity, child: Text('Humidity'.tr())),
                      ],
                      onChanged: (value) => setState(() => _selectedSensor = value!),
                    ),
                    const SizedBox(height: 16),
                    // Operator and Threshold Row
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          flex: 2,
                          child: DropdownButtonFormField<Operator>(
                            initialValue: _selectedOperator,
                            decoration: InputDecoration(labelText: 'Condition'.tr(), border: const OutlineInputBorder()),
                            items: const [
                              DropdownMenuItem(value: Operator.greaterThan, child: Text('>')), // is greater than
                              DropdownMenuItem(value: Operator.lessThan, child: Text('<')), // is less than
                            ],
                            onChanged: (value) => setState(() => _selectedOperator = value!),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          flex: 3,
                          child: TextFormField(
                            controller: _thresholdController,
                            decoration: InputDecoration(
                              labelText: 'Threshold Value'.tr(),
                              border: const OutlineInputBorder(),
                              suffixText: _selectedSensor == SensorType.temperature ? '°C' : '%',
                            ),
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            validator: (value) {
                              if (value == null || value.isEmpty) return 'Please enter a value'.tr();
                              if (double.tryParse(value) == null) return 'Please enter a valid number'.tr();
                              return null;
                            },
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 24),
                    const Text('THEN', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 16),
                    // Relay Channel Dropdown
                    DropdownButtonFormField<int>(
                      initialValue: _selectedChannel,
                      decoration: InputDecoration(labelText: 'Relay Channel'.tr(), border: const OutlineInputBorder()),
                      items: [1, 2, 3, 4].map((channel) {
                        return DropdownMenuItem(
                          value: channel,
                          child: Text(nameProvider.getRelayName(channel)),
                        );
                      }).toList(),
                      onChanged: (value) => setState(() => _selectedChannel = value!),
                    ),
                    const SizedBox(height: 16),
                    // Action Dropdown
                    DropdownButtonFormField<SensorRuleAction>(
                      initialValue: _selectedAction,
                      decoration: InputDecoration(labelText: 'Action'.tr(), border: const OutlineInputBorder()),
                      items: [
                        DropdownMenuItem(value: SensorRuleAction.turnOn, child: Text('Turn ON'.tr())),
                        DropdownMenuItem(value: SensorRuleAction.turnOff, child: Text('Turn OFF'.tr())),
                      ],
                      onChanged: (value) => setState(() => _selectedAction = value!),
                    ),
                  ],
                ),
              ),
            ),
    );
  }
}
