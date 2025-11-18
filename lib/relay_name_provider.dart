
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class RelayNameProvider with ChangeNotifier {
  // Default names
  List<String> _relayNames = [
    'Relay 1', 
    'Relay 2', 
    'Relay 3', 
    'Relay 4'
  ];

  // Public getter to access the names
  List<String> get relayNames => _relayNames;

  // Method to load names from device storage
  Future<void> loadNames() async {
    final prefs = await SharedPreferences.getInstance();
    // Load each name, falling back to the default if not found
    _relayNames = [
      prefs.getString('relay_name_1') ?? 'Relay 1',
      prefs.getString('relay_name_2') ?? 'Relay 2',
      prefs.getString('relay_name_3') ?? 'Relay 3',
      prefs.getString('relay_name_4') ?? 'Relay 4',
    ];
    // Notify all listeners that the names have been updated
    notifyListeners();
  }

  // Method to save a new list of names
  Future<void> saveNames(List<String> newNames) async {
    if (newNames.length != 4) return; // Basic validation

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('relay_name_1', newNames[0]);
    await prefs.setString('relay_name_2', newNames[1]);
    await prefs.setString('relay_name_3', newNames[2]);
    await prefs.setString('relay_name_4', newNames[3]);

    // Update the internal list
    _relayNames = newNames;

    // Notify all listeners of the change
    notifyListeners();
  }
  
  // Get a specific relay name by its channel number (1-4)
  String getRelayName(int channel) {
      if (channel >= 1 && channel <= _relayNames.length) {
          return _relayNames[channel-1];
      }
      return 'Relay $channel'; // Fallback
  }
}
