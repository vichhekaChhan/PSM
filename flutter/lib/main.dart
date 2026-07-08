import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'utils/app_theme.dart';
import 'screens/main_shell.dart';
import 'screens/login_screen.dart';
import 'services/auth_provider.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setSystemUIOverlayStyle(const SystemUiOverlayStyle(
    statusBarColor: Colors.transparent,
    statusBarIconBrightness: Brightness.light,
  ));

  // Load auth state from storage
  final authProvider = AuthProvider();
  await authProvider.loadFromStorage();

  runApp(ParkingApp(authProvider: authProvider));
}

class ParkingApp extends StatelessWidget {
  final AuthProvider authProvider;
  const ParkingApp({super.key, required this.authProvider});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider<AuthProvider>.value(
      value: authProvider,
      child: MaterialApp(
        title: AppConstants.appName,
        debugShowCheckedModeBanner: false,
        theme: AppTheme.darkTheme,
        home: Consumer<AuthProvider>(
          builder: (_, auth, __) {
            return auth.isLoggedIn ? const MainShell() : const LoginScreen();
          },
        ),
      ),
    );
  }
}
