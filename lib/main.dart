import 'package:event_booking_koders/screens/login_screen.dart';
import 'package:event_booking_koders/screens/my_booking_screen.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'core/api_client.dart';
import 'core/auth_storage.dart';
import 'screens/home_screen.dart';
import 'screens/admin_login_screen.dart';
import 'screens/register_screen.dart';

String GLOBAl_TOKEN = "";

void main() {
  runApp(const EventEaseApp());
}

class EventEaseApp extends StatefulWidget {
  const EventEaseApp({super.key});

  @override
  State<EventEaseApp> createState() => _EventEaseAppState();
}

class _EventEaseAppState extends State<EventEaseApp> {
  final api = ApiClient();
  final storage = AuthStorage();

  final GlobalKey<NavigatorState> navKey = GlobalKey<NavigatorState>(); // <-- Add this

  String? token;
  String? email;
  String? role; // "USER" or "ADMIN"
  String? name;
  String? phone;
  bool loading = true;

  @override
  void initState() {
    super.initState();
    _restoreAuth();
  }

  Future<void> _restoreAuth() async {
    try {
      final map = await storage.read();
      token = map['token'];
      email = map['email'];
      role = map['role'];
      name = map['name'];
      phone = map['phone'];
      api.setToken(token);
    } catch (_) {
      token = null;
      email = null;
      role = null;
      name = null;
      phone = null;
      api.setToken(null);
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  Future<void> onLoggedIn({
    required String t,
    required String e,
    required String r,
    String? n,
    String? p,
  }) async {
    await storage.save(token: t, email: e, role: r, name: n, phone: p);
    api.setToken(t);
    setState(() {
      token = t;
      email = e;
      role = r;
      name = n;
      phone = p;
    });
  }

  Future<void> onLogout() async {
    await storage.clear();
    api.setToken(null);
    setState(() {
      token = null;
      email = null;
      role = null;
      name = null;
      phone = null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = ThemeData(
      useMaterial3: true,
      colorSchemeSeed: Colors.deepPurple,
      textTheme: GoogleFonts.interTextTheme(),
    );

    if (loading) {
      return const MaterialApp(
        debugShowCheckedModeBanner: false,
        home: Scaffold(body: Center(child: CircularProgressIndicator())),
      );
    }

    // Reusable HomeScreen builder
    Widget homeScreenBuilder() => HomeScreen(
      api: api,
      isLoggedIn: token != null,
      role: role,
      onLogout: onLogout,
      goUserLogin: () => navKey.currentState?.pushNamed('/login-user'),
      goAdminLogin: () => navKey.currentState?.pushNamed('/login-admin'),
      goRegister: () => navKey.currentState?.pushNamed('/register'),
      goBookings: () => navKey.currentState?.pushNamed('/bookings'),
    );

    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'EventEase',
      theme: theme,
      navigatorKey: navKey, // <-- use the key here
      home: homeScreenBuilder(),
      routes: {
        '/login-user': (_) => UserLoginScreen(api: api, onLoggedIn: onLoggedIn),
        '/login-admin': (_) => AdminLoginScreen(api: api, onLoggedIn: onLoggedIn),
        '/register': (_) => RegisterScreen(api: api, onLoggedIn: onLoggedIn),
        '/bookings': (_) => MyBookingsScreen(
          api: api,
          isLoggedIn: token != null && role == 'USER',
          email: email,
          name: name,
          phone: phone,
        ),
      },
      onGenerateRoute: (settings) {
        switch (settings.name) {
          case '/login-user':
            return MaterialPageRoute(
                builder: (_) => UserLoginScreen(api: api, onLoggedIn: onLoggedIn));
          case '/login-admin':
            return MaterialPageRoute(
                builder: (_) => AdminLoginScreen(api: api, onLoggedIn: onLoggedIn));
          case '/register':
            return MaterialPageRoute(
                builder: (_) => RegisterScreen(api: api, onLoggedIn: onLoggedIn));
          case '/bookings':
            return MaterialPageRoute(
                builder: (_) => MyBookingsScreen(
                  api: api,
                  isLoggedIn: token != null && role == 'USER',
                  email: email,
                  name: name,
                  phone: phone,
                ));
          default:
            return MaterialPageRoute(builder: (_) => homeScreenBuilder());
        }
      },
    );
  }
}
