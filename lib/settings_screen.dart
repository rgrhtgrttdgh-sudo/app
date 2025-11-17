import 'package:flutter/material.dart';
import 'package:easy_localization/easy_localization.dart';
import 'charts_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('settings'.tr()),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'language'.tr(),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 10),
            ListTile(
              title: Text('english'.tr()),
              onTap: () {
                context.setLocale(const Locale('en'));
              },
            ),
            ListTile(
              title: Text('arabic'.tr()),
              onTap: () {
                context.setLocale(const Locale('ar'));
              },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.show_chart),
              title: Text('charts'.tr()),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => const ChartsScreen()),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
