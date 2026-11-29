import 'package:material_ui/material_ui.dart';

import '../../authentication/screens/auth_services/auth_service.dart';

class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    _restoreSession();
  }

  Future<void> _restoreSession() async {
    Map<String, dynamic>? restoredUser;
    try {
      final result = await Future.wait<Object?>([
        AuthService().restoreSession(),
        Future<void>.delayed(const Duration(milliseconds: 900)),
      ]);
      restoredUser = result.first is Map<String, dynamic>
          ? result.first as Map<String, dynamic>
          : null;
    } catch (_) {
      restoredUser = null;
    }
    if (!mounted) return;

    Navigator.pushReplacementNamed(
      context,
      restoredUser != null ? '/home' : '/login',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF344B3B),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset(
                'assets/images/loggg.jpg',
                width: 180,
                height: 180,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) =>
                    const Icon(Icons.security, size: 180, color: Colors.white),
              ),
              const SizedBox(height: 36),
              const Text(
                'Prison Management\nSystem',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.bold,
                  letterSpacing: 0.5,
                  height: 1.2,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Operations . Administration . Oversight',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white70,
                  fontSize: 13,
                  fontStyle: FontStyle.italic,
                  letterSpacing: 1,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
