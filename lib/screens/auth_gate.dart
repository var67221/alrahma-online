import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../constants/constants.dart';
import 'login_screen.dart';
import 'main_navigation.dart';

class AuthGate extends StatelessWidget {
  const AuthGate({super.key});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<AuthState>(
      stream: Supabase.instance.client.auth.onAuthStateChange,
      builder: (context, snapshot) {
        final session = Supabase.instance.client.auth.currentSession;
        final user = Supabase.instance.client.auth.currentUser;

        if (session != null && user != null) {
          // التحقق من المستخدمين المميزين (المبرمج أو الأدمن)
          final isPrivileged = privilegedEmails.contains(user.email);
          return MainNavigation(isAdmin: isPrivileged);
        }

        return const LoginScreen();
      },
    );
  }
}
