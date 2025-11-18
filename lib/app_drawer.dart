
import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'settings_screen.dart';
import 'charts_screen.dart';
import 'automation_screen.dart';
import 'relay_control_screen.dart';

class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(
              color: Colors.deepPurple,
            ),
            child: Text(
              'Smart Home Control',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
              ),
            ),
          ),
          _buildMenuItem(
            icon: Icons.home,
            title: 'real_time_sensor'.tr(), // Main dashboard
            context: context,
            onTap: () {
               // Simply pop the drawer if we are already on the home screen
               // This assumes SensorScreen is the main/home screen
                Navigator.pop(context); 
            },
          ),
          _buildMenuItem(
            icon: Icons.toggle_on,
            title: 'relay_control'.tr(),
            context: context,
            onTap: () {
              Navigator.pop(context); // Close the drawer first
              Navigator.push(context, MaterialPageRoute(builder: (_) => const RelayControlScreen()));
            },
          ),
          _buildMenuItem(
            icon: Icons.rule, // Changed icon for automation
            title: 'automation_rules'.tr(), // Using the correct key
            context: context,
            onTap: () {
              Navigator.pop(context); // Close the drawer first
              Navigator.push(context, MaterialPageRoute(builder: (_) => const AutomationScreen()));
            },
          ),
           _buildMenuItem(
            icon: Icons.bar_chart, // Changed icon for charts
            title: 'charts'.tr(),
            context: context,
            onTap: () {
              Navigator.pop(context); // Close the drawer first
              Navigator.push(context, MaterialPageRoute(builder: (_) => const ChartsScreen()));
            },
          ),
          const Divider(),
          _buildMenuItem(
            icon: Icons.settings,
            title: 'settings'.tr(),
            context: context,
            onTap: () {
              Navigator.pop(context); // Close the drawer first
              Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen()));
            },
          ),
        ],
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required BuildContext context,
    required VoidCallback onTap,
  }) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      onTap: onTap,
    );
  }
}
