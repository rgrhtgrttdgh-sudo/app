import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'automation_screen.dart'; 

class EditRuleScreen extends StatefulWidget {
  final AutomationRule? rule;

  const EditRuleScreen({super.key, this.rule});

  @override
  State<EditRuleScreen> createState() => _EditRuleScreenState();
}

class _EditRuleScreenState extends State<EditRuleScreen> {
  final _formKey = GlobalKey<FormState>();
  final SupabaseClient _supabase = Supabase.instance.client;

  late int _channelNumber;
  late bool _action;
  late TimeOfDay _time;
  late List<String> _days;

  final List<String> _dayOptions = [
    'Sunday', 'Monday', 'Tuesday', 'Wednesday', 'Thursday', 'Friday', 'Saturday'
  ];

  @override
  void initState() {
    super.initState();
    if (widget.rule != null) {
      // Editing existing rule
      _channelNumber = widget.rule!.channelNumber;
      _action = widget.rule!.action;
      _time = widget.rule!.time;
      _days = List.from(widget.rule!.days);
    } else {
      // Creating new rule
      _channelNumber = 1;
      _action = true; // Default to ON
      _time = TimeOfDay.now();
      _days = [];
    }
  }

  Future<void> _selectTime(BuildContext context) async {
    final TimeOfDay? picked = await showTimePicker(
      context: context,
      initialTime: _time,
    );
    if (picked != null && picked != _time) {
      setState(() {
        _time = picked;
      });
    }
  }

  void _onDaySelected(String day) {
    setState(() {
      if (_days.contains(day)) {
        _days.remove(day);
      } else {
        _days.add(day);
      }
    });
  }

  void _saveRule() {
    // First, validate the form
    if (!_formKey.currentState!.validate()) return;

    // Then, check for day selection
    if (_days.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select at least one day.')),
      );
      return;
    }

    // Securely get the current user
    final currentUser = _supabase.auth.currentUser;
    if (currentUser == null) {
      debugPrint("Cannot save rule: User is not signed in.");
      // Optionally, show a message to the user
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Authentication error. Please sign in again.')),
      );
      return;
    }

    // Prepare the data with the guaranteed user ID
    final data = {
      'user_id': currentUser.id,
      'channel_number': _channelNumber,
      'action': _action,
      'time': '${_time.hour.toString().padLeft(2, '0')}:${_time.minute.toString().padLeft(2, '0')}:00',
      'days': _days,
    };

    // Optimistic UI: Pop the screen immediately
    Navigator.pop(context);

    // Perform the database operation in the background
    _performSave(data);
  }


  Future<void> _performSave(Map<String, dynamic> data) async {
    try {
      if (widget.rule != null) {
        // Update existing rule
        await _supabase.from('automation_rules').update(data).eq('id', widget.rule!.id);
      } else {
        // Insert new rule
        await _supabase.from('automation_rules').insert(data);
      }
    } catch (e) {
      // If the save fails, we can log it or handle it silently
      // The main screen will automatically correct itself on the next refresh
      debugPrint("Failed to save rule in the background: $e");
    }
  }

  Future<void> _deleteRule() async {
    if (widget.rule != null) {
      try {
        await _supabase.from('automation_rules').delete().eq('id', widget.rule!.id);
        if (mounted) Navigator.pop(context);
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Failed to delete rule: $e')),
          );
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.rule == null ? 'add_rule'.tr() : 'edit_rule'.tr()),
        actions: [
          if (widget.rule != null)
            IconButton(
              icon: const Icon(Icons.delete_outline, color: Colors.red),
              onPressed: _deleteRule,
              tooltip: 'delete'.tr(),
            )
        ],
      ),
      body: SingleChildScrollView(
              padding: const EdgeInsets.all(24.0),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    _buildSectionTitle('channel'.tr()),
                    _buildChannelSelector(),
                    const SizedBox(height: 24),
                    _buildSectionTitle('action'.tr()),
                    _buildActionSelector(),
                    const SizedBox(height: 24),
                    _buildSectionTitle('time'.tr()),
                    _buildTimePicker(context),
                    const SizedBox(height: 24),
                    _buildSectionTitle('days'.tr()),
                    _buildDaySelector(),
                    const SizedBox(height: 40),
                    ElevatedButton(
                      onPressed: _saveRule,
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text('save'.tr(), style: const TextStyle(fontSize: 18)),
                    ),
                  ],
                ),
              ),
            ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Text(
      title,
      style: GoogleFonts.roboto(fontSize: 18, fontWeight: FontWeight.bold, color: Theme.of(context).colorScheme.primary),
    );
  }

  Widget _buildChannelSelector() {
    return DropdownButtonFormField<int>(
      initialValue: _channelNumber,
      decoration: const InputDecoration(
        border: OutlineInputBorder(),
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      ),
      items: [1, 2, 3, 4].map((int value) {
        return DropdownMenuItem<int>(
          value: value,
          child: Text('Relay $value'),
        );
      }).toList(),
      onChanged: (int? newValue) {
        setState(() {
          _channelNumber = newValue!;
        });
      },
    );
  }

  Widget _buildActionSelector() {
    return SegmentedButton<bool>(
      segments: <ButtonSegment<bool>>[
        ButtonSegment<bool>(
            value: true,
            label: Text('turn_on'.tr(), style: const TextStyle(fontSize: 16)),
            icon: const Icon(Icons.power_settings_new, color: Colors.green)),
        ButtonSegment<bool>(
            value: false,
            label: Text('turn_off'.tr(), style: const TextStyle(fontSize: 16)),
            icon: const Icon(Icons.power_off, color: Colors.red)),
      ],
      selected: {_action},
      onSelectionChanged: (Set<bool> newSelection) {
        setState(() {
          _action = newSelection.first;
        });
      },
      style: SegmentedButton.styleFrom(
        padding: const EdgeInsets.symmetric(vertical: 12),
      ),
    );
  }

  Widget _buildTimePicker(BuildContext context) {
    return InkWell(
      onTap: () => _selectTime(context),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 20),
        decoration: BoxDecoration(
          border: Border.all(color: Colors.grey.shade400),
          borderRadius: BorderRadius.circular(4),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: <Widget>[
            Text(
              _time.format(context),
              style: const TextStyle(fontSize: 20),
            ),
            const Icon(Icons.edit_calendar_outlined),
          ],
        ),
      ),
    );
  }

  Widget _buildDaySelector() {
    return Wrap(
      spacing: 8.0,
      runSpacing: 4.0,
      children: _dayOptions.map((day) {
        final isSelected = _days.contains(day);
        return ChoiceChip(
          label: Text(day.substring(0, 3)),
          selected: isSelected,
          onSelected: (bool selected) {
            _onDaySelected(day);
          },
          selectedColor: Theme.of(context).colorScheme.primary,
          labelStyle: TextStyle(
            color: isSelected ? Colors.white : Colors.black,
          ),
        );
      }).toList(),
    );
  }
}
