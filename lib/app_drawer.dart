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
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(
          topRight: Radius.circular(30),
          bottomRight: Radius.circular(30),
        ),
      ),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Colors.deepPurple, Colors.deepPurpleAccent],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          children: [
            // HEADER
            const UserAccountsDrawerHeader(
              decoration: BoxDecoration(
                color: Colors.transparent,
              ),
              currentAccountPicture: CircleAvatar(
                radius: 40,
                backgroundColor: Colors.white,
                child: Icon(Icons.person, size: 45, color: Colors.deepPurple),
              ),
              accountName: Text(
                "Smart Home",
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
              ),
              accountEmail: Text("Powered by Elkhatib"),
            ),

            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.only(
                    topLeft: Radius.circular(30),
                  ),
                ),
                child: ListView(
                  children: [
                    _buildMenuItem(
                      icon: Icons.settings,
                      title: "settings".tr(),
                      context: context,
                      page: const SettingsScreen(),
                    ),
                    _buildDivider(),
                    _buildMenuItem(
                      icon: Icons.show_chart,
                      title: "charts".tr(),
                      context: context,
                      page: const ChartsScreen(),
                    ),
                    _buildDivider(),
                    _buildMenuItem(
                      icon: Icons.smart_toy_outlined,
                      title: "automation".tr(),
                      context: context,
                      page: const AutomationScreen(),
                    ),
                    _buildDivider(),
                     _buildMenuItem(
                      icon: Icons.toggle_on,
                      title: "relay_control".tr(),
                      context: context,
                      page: const RelayControlScreen(),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMenuItem({
    required IconData icon,
    required String title,
    required BuildContext context,
    required Widget page,
  }) {
    return ListTile(
      leading: Icon(icon, color: Colors.deepPurple),
      title: Text(
        title,
        style: const TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
        ),
      ),
      onTap: () {
        Navigator.pop(context);
        Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => page),
        );
      },
    );
  }

  Widget _buildDivider() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Divider(
        color: Colors.deepPurple.shade100,
        thickness: 1,
      ),
    );
  }
}
