import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:google_fonts/google_fonts.dart';
import 'edit_rule_screen.dart';

class AutomationRule {
  final int id;
  final int channelNumber;
  final bool action;
  final TimeOfDay time;
  final List<String> days;

  AutomationRule({
    required this.id,
    required this.channelNumber,
    required this.action,
    required this.time,
    required this.days,
  });

  factory AutomationRule.fromMap(Map<String, dynamic> map) {
    final timeParts = (map['time'] as String).split(':');
    return AutomationRule(
      id: map['id'] as int,
      channelNumber: map['channel_number'] as int,
      action: map['action'] as bool,
      time: TimeOfDay(hour: int.parse(timeParts[0]), minute: int.parse(timeParts[1])),
      days: List<String>.from(map['days'] as List),
    );
  }
}

class AutomationScreen extends StatefulWidget {
  const AutomationScreen({super.key});

  @override
  State<AutomationScreen> createState() => _AutomationScreenState();
}

class _AutomationScreenState extends State<AutomationScreen> {
  final SupabaseClient _supabase = Supabase.instance.client;
  List<AutomationRule> _rules = [];
  bool _isLoading = true;
  String? _errorMessage;

  @override
  void initState() {
    super.initState();
    _fetchRules();
  }

  Future<void> _fetchRules() async {
    setState(() => _isLoading = true);

    try {
      final response = await _supabase
          .from('automation_rules')
          .select()
          .order('time', ascending: true);

      if (mounted) {
        final rules = (response as List)
            .map((data) => AutomationRule.fromMap(data))
            .toList();
        setState(() {
          _rules = rules;
          _isLoading = false;
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Failed to load rules: $e';
          _isLoading = false;
        });
      }
    }
  }

  void _navigateAndRefresh() async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => const EditRuleScreen()),
    );
    _fetchRules();
  }

  void _navigateToEdit(AutomationRule rule) async {
    await Navigator.push(
      context,
      MaterialPageRoute(builder: (context) => EditRuleScreen(rule: rule)),
    );
    _fetchRules();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('automation_rules'.tr()),
        elevation: 1,
      ),
      body: _buildBody(),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _navigateAndRefresh,
        icon: const Icon(Icons.add),
        label: Text('add_rule'.tr()),
        backgroundColor: Theme.of(context).colorScheme.primary,
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) return const Center(child: CircularProgressIndicator());
    if (_errorMessage != null) return Center(child: Text(_errorMessage!));
    if (_rules.isEmpty) return _buildEmptyState();

    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
      itemCount: _rules.length,
      itemBuilder: (context, index) {
        final rule = _rules[index];
        return _buildRuleCard(rule);
      },
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.timer_off_outlined, size: 80, color: Colors.grey.shade400),
          const SizedBox(height: 16),
          Text(
            'no_rules'.tr(),
            textAlign: TextAlign.center,
            style: GoogleFonts.roboto(fontSize: 18, color: Colors.grey.shade600),
          ),
        ],
      ),
    );
  }

  Widget _buildRuleCard(AutomationRule rule) {
    final theme = Theme.of(context);
    final isDarkMode = theme.brightness == Brightness.dark;
    final gradient = rule.action
        ? LinearGradient(colors: [Colors.green.shade300, Colors.green.shade600])
        : LinearGradient(colors: [Colors.red.shade300, Colors.red.shade600]);

    return GestureDetector(
      onTap: () => _navigateToEdit(rule),
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 6),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: gradient,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            CircleAvatar(
              radius: 28,
              backgroundColor: Colors.white.withOpacity(0.3),
              child: Icon(
                rule.action ? Icons.power_settings_new : Icons.power_off,
                color: Colors.white,
                size: 32,
              ),
            ),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    '${'relay'.tr(args: [rule.channelNumber.toString()])}: ${rule.action ? 'turn_on'.tr() : 'turn_off'.tr()}',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    rule.time.format(context),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                  Text(
                    rule.days.map((d) => d.substring(0, 3)).join(', '),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: Colors.white70,
                    ),
                  ),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios, color: Colors.white70, size: 18),
          ],
        ),
      ),
    );
  }
}
