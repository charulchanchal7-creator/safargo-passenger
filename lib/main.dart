import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'core/localization/app_strings.dart';
import 'core/theme/app_theme.dart';
import 'screens/login_otp_screen.dart';
import 'screens/passenger_home_screen.dart';
import 'screens/profile_hub_screen.dart';
import 'screens/profile_setup_screen.dart';
import 'screens/services_pass_screen.dart';
import 'screens/wallet_screen.dart';
import 'state/passenger_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const GoTurantPassengerApp());
}

class GoTurantPassengerApp extends StatelessWidget {
  const GoTurantPassengerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => PassengerController(),
      child: Consumer<PassengerController>(
        builder: (_, ctrl, __) => MaterialApp(
          title: 'GoTurant',
          debugShowCheckedModeBanner: false,
          theme: AppTheme.lightTheme,
          darkTheme: AppTheme.darkTheme,
          themeMode: ctrl.isDark ? ThemeMode.dark : ThemeMode.light,
          home: const _PassengerGate(),
        ),
      ),
    );
  }
}

class _PassengerGate extends StatefulWidget {
  const _PassengerGate();

  @override
  State<_PassengerGate> createState() => _PassengerGateState();
}

class _PassengerGateState extends State<_PassengerGate> {
  int _tabIndex = 0;
  bool _splashDone = false;

  @override
  void initState() {
    super.initState();
    Timer(const Duration(milliseconds: 850), () {
      if (mounted) setState(() => _splashDone = true);
    });
  }

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PassengerController>();
    final lang = ctrl.language;

    if (!_splashDone || ctrl.initializing) {
      return const _BrandSplashScreen(
        title: 'GoTurant',
        subtitle: 'E-Rickshaw • Auto • Bike • Cab',
      );
    }

    if (!ctrl.isLoggedIn) {
      return const LoginOtpScreen();
    }

    if (ctrl.needsProfileSetup) {
      return const ProfileSetupScreen();
    }

    final pages = [
      const PassengerHomeScreen(),
      ServicesPassScreen(onGoToRide: () => setState(() => _tabIndex = 0)),
      const WalletScreen(),
      ProfileHubScreen(
        onOpenWallet: () => setState(() => _tabIndex = 2),
        onOpenServices: () => setState(() => _tabIndex = 1),
      ),
    ];

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(6),
              decoration: BoxDecoration(
                color: AppTheme.primaryYellow,
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Icon(Icons.electric_rickshaw,
                  color: AppTheme.charcoal, size: 18),
            ),
            const SizedBox(width: 8),
            Text(
              AppStrings.get(lang, 'appTitle'),
              style: const TextStyle(fontWeight: FontWeight.w900),
            ),
          ],
        ),
        actions: [
          IconButton(
            onPressed: ctrl.toggleTheme,
            tooltip: ctrl.isDark ? 'White Mode' : 'Black-Gold Mode',
            icon: Icon(
              ctrl.isDark ? Icons.wb_sunny_rounded : Icons.nightlight_round,
              color: AppTheme.primaryYellow,
            ),
          ),
          TextButton(
            onPressed: ctrl.toggleLanguage,
            child: Text(
              lang == AppLanguage.en ? 'EN | हिं' : 'हिं | EN',
              style: const TextStyle(
                color: AppTheme.primaryYellow,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
      body: Column(
        children: [
          if (ctrl.hasUpdateAvailable)
            MaterialBanner(
              backgroundColor: AppTheme.primaryYellow.withAlpha(45),
              leading:
                  const Icon(Icons.system_update, color: AppTheme.primaryYellowDark),
              content: Text(
                'GoTurant v${ctrl.latestVersion} is ready! Update now without losing data.',
                style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 12),
              ),
              actions: [
                ElevatedButton(
                  onPressed: () {
                    final u = Uri.tryParse(ctrl.updateDownloadUrl);
                    if (u != null) {
                      launchUrl(u, mode: LaunchMode.externalApplication);
                    }
                  },
                  child: const Text('Update Now'),
                ),
              ],
            ),
          Expanded(
            child: IndexedStack(
              index: _tabIndex,
              children: pages,
            ),
          ),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tabIndex,
        indicatorColor: AppTheme.primaryYellow.withAlpha(90),
        onDestinationSelected: (i) => setState(() => _tabIndex = i),
        destinations: const [
          NavigationDestination(
            icon: Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home),
            label: 'Ride',
          ),
          NavigationDestination(
            icon: Icon(Icons.grid_view_outlined),
            selectedIcon: Icon(Icons.grid_view),
            label: 'All Services',
          ),
          NavigationDestination(
            icon: Icon(Icons.account_balance_wallet_outlined),
            selectedIcon: Icon(Icons.account_balance_wallet),
            label: 'Wallet',
          ),
          NavigationDestination(
            icon: Icon(Icons.person_outline),
            selectedIcon: Icon(Icons.person),
            label: 'Profile',
          ),
        ],
      ),
    );
  }
}

class _BrandSplashScreen extends StatelessWidget {
  final String title;
  final String subtitle;

  const _BrandSplashScreen({required this.title, required this.subtitle});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SafeArea(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: 0.85, end: 1.0),
                  duration: const Duration(milliseconds: 550),
                  curve: Curves.easeOutBack,
                  builder: (_, scale, child) =>
                      Transform.scale(scale: scale, child: child),
                  child: Column(
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(28),
                        child: Image.asset(
                          'assets/images/app_icon.jpg',
                          width: 112,
                          height: 112,
                          fit: BoxFit.cover,
                        ),
                      ),
                      const SizedBox(height: 14),
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 42,
                          fontWeight: FontWeight.w900,
                          letterSpacing: -1.2,
                          color: Color(0xFF111111),
                        ),
                      ),
                      Text(
                        subtitle.toUpperCase(),
                        style: const TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 1.4,
                          color: Color(0xFF4B5563),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 26),
                const SizedBox(
                  width: 140,
                  child: LinearProgressIndicator(
                    color: Color(0xFFFFCA20),
                    backgroundColor: Color(0xFFE5E7EB),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
