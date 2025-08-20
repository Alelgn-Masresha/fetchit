import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'core/config/supabase_config.dart';
import 'core/theme/app_theme.dart';
import 'core/services/auth_service.dart';
import 'constants.dart';
import 'screens/auth/login_screen.dart';
import 'screens/auth/role_switch_screen.dart';
import 'screens/buyer/buyer_home_screen.dart';
import 'screens/seller/seller_dashboard_screen.dart';
import 'screens/driver/driver_home_screen.dart';
import 'routes.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // Initialize Supabase
  await Supabase.initialize(
    url: SupabaseConfig.supabaseUrl,
    anonKey: SupabaseConfig.supabaseAnonKey,
  );
  
  runApp(const FetchItApp());
}

class FetchItApp extends StatelessWidget {
  const FetchItApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: AppConstants.appName,
      theme: AppTheme.lightTheme,
      home: const LoginScreen(),
      routes: AppRoutes.getRoutes(),
    );
  }
}
