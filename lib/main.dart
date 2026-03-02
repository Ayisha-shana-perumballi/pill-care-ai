import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'screens/login_screen.dart';
import 'screens/dashboard_screen.dart';
import 'screens/caregiver_dashboard.dart';
import 'services/app_state.dart';
import 'models/user_model.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  final prefs = await SharedPreferences.getInstance();
  final remembered = prefs.getBool('remember_me') ?? false;
  final savedEmail = prefs.getString('remember_email');
  final savedRole = prefs.getString('remember_role');

  UserModel? autoLoginUser;
  if (remembered && savedEmail != null) {
    autoLoginUser = UserModel(
      name: savedEmail.split("@")[0],
      email: savedEmail,
      role: savedRole ?? 'patient',
    );
  }

  final appState = AppState();
  await appState.loadRegistry(); // Load user registry for linking
  await appState.loadMedications(); // Load persisted medications
  await appState.loadAlerts(); // Load persisted alerts
  await appState.loadHistory(); // Load medication history
  await appState.loadChangeRequests(); // Load change requests

  if (autoLoginUser != null) {
    // Use registry version if available — preserves linking data across sessions
    final registryUser = appState.findUserByEmail(autoLoginUser.email);
    if (registryUser != null) {
      autoLoginUser = registryUser;
    }
    appState.login(autoLoginUser);
    appState.checkAndGenerateAlerts(); // Auto-scan for missed/delayed/low stock
  }

  runApp(
    ChangeNotifierProvider(
      create: (_) => appState,
      child: PillCareApp(autoLoginUser: autoLoginUser),
    ),
  );
}

class PillCareApp extends StatelessWidget {
  final UserModel? autoLoginUser;
  const PillCareApp({super.key, this.autoLoginUser});

  @override
  Widget build(BuildContext context) {
    Widget homeScreen;
    if (autoLoginUser != null) {
      homeScreen = autoLoginUser!.role == 'patient'
          ? const DashboardScreen()
          : const CaregiverDashboard();
    } else {
      homeScreen = const LoginScreen();
    }

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'PillCare',
      theme: ThemeData(
        primarySwatch: Colors.blue,
        scaffoldBackgroundColor: const Color(0xFFF4F6FA),
        fontFamily: 'Roboto',
      ),
      home: homeScreen,
    );
  }
}