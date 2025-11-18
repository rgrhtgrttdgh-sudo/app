
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:easy_localization/easy_localization.dart';
import 'relay_name_provider.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _formKey = GlobalKey<FormState>();
  late List<TextEditingController> _controllers;
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    // Initialize controllers with current names from the provider
    final nameProvider = Provider.of<RelayNameProvider>(context, listen: false);
    _controllers = List.generate(
      4,
      (index) => TextEditingController(text: nameProvider.getRelayName(index + 1)),
    );
  }

  @override
  void dispose() {
    // Dispose controllers to free up resources
    for (var controller in _controllers) {
      controller.dispose();
    }
    super.dispose();
  }

  Future<void> _saveRelayNames() async {
    if (_formKey.currentState!.validate()) {
      setState(() { _isSaving = true; });

      // Collect the new names from the text controllers
      final newNames = _controllers.map((controller) => controller.text.trim()).toList();

      try {
        // Get the provider and call the save method
        final nameProvider = Provider.of<RelayNameProvider>(context, listen: false);
        await nameProvider.saveNames(newNames);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(
              content: Text('names_saved_successfully'.tr()),
              backgroundColor: Colors.green,
            ),
          );
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
             SnackBar(
              content: Text('error_saving_names'.tr(args: [e.toString()])),
              backgroundColor: Colors.red,
            ),
          );
        }
      } finally {
         if (mounted) {
          setState(() { _isSaving = false; });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('settings'.tr()),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24.0),
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // --- Language Settings ---
              Text(
                'language'.tr(),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 10),
              _buildLanguageSelector(),
              
              const SizedBox(height: 24),
              const Divider(),
              const SizedBox(height: 24),

              // --- Relay Naming Section ---
              Text(
                'relay_names'.tr(),
                style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ..._buildRelayNameFields(),
              const SizedBox(height: 24),
              if (_isSaving)
                const Center(child: CircularProgressIndicator())
              else
                SizedBox(
                  width: double.infinity,
                  child: ElevatedButton.icon(
                    icon: const Icon(Icons.save),
                    label: Text('save'.tr()),
                    onPressed: _saveRelayNames,
                    style: ElevatedButton.styleFrom(
                       padding: const EdgeInsets.symmetric(vertical: 16)
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
  
  Widget _buildLanguageSelector() {
    return Card(
      clipBehavior: Clip.antiAlias,
      margin: EdgeInsets.zero,
      child: Column(
        children: [
          ListTile(
            title: Text('english'.tr()),
            trailing: context.locale == const Locale('en') ? const Icon(Icons.check, color: Colors.green) : null,
            onTap: () => context.setLocale(const Locale('en')),
          ),
          ListTile(
            title: Text('arabic'.tr()),
            trailing: context.locale == const Locale('ar') ? const Icon(Icons.check, color: Colors.green) : null,
            onTap: () => context.setLocale(const Locale('ar')),
          ),
        ],
      ),
    );
  }

  List<Widget> _buildRelayNameFields() {
    return List.generate(4, (index) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 16.0),
        child: TextFormField(
          controller: _controllers[index],
          decoration: InputDecoration(
            labelText: 'relay_channel_name'.tr(args: [(index + 1).toString()]),
            border: const OutlineInputBorder(),
            filled: true,
          ),
          validator: (value) {
            if (value == null || value.trim().isEmpty) {
              return 'field_cannot_be_empty'.tr();
            }
            return null;
          },
        ),
      );
    });
  }
}
