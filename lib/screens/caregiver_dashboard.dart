import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/app_state.dart';
import 'caregiver_home.dart';
import 'caregiver_alerts.dart';
import 'caregiver_settings.dart';

class CaregiverDashboard extends StatefulWidget {
  const CaregiverDashboard({super.key});

  @override
  State<CaregiverDashboard> createState() => _CaregiverDashboardState();
}

class _CaregiverDashboardState extends State<CaregiverDashboard> {

  int _selectedIndex = 0;

  final List<Widget> _pages = [
    const CaregiverHome(),
    const CaregiverAlerts(),
    const CaregiverSettings(),
  ];

  void _onTapped(int index) {
    setState(() => _selectedIndex = index);
  }

  @override
  Widget build(BuildContext context) {
    final appState = Provider.of<AppState>(context);
    final alertCount = appState.missedDelayedAlerts.length +
        appState.refillAlerts.length +
        appState.pendingRequests.length;

    return Scaffold(
      body: _pages[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _selectedIndex,
        onTap: _onTapped,
        items: [
          const BottomNavigationBarItem(
              icon: Icon(Icons.people),
              label: "Patients"),
          BottomNavigationBarItem(
              icon: alertCount > 0
                  ? Badge(
                      label: Text('$alertCount',
                          style: const TextStyle(fontSize: 10)),
                      child: const Icon(Icons.notifications),
                    )
                  : const Icon(Icons.notifications),
              label: "Alerts"),
          const BottomNavigationBarItem(
              icon: Icon(Icons.settings),
              label: "Settings"),
        ],
      ),
    );
  }
}