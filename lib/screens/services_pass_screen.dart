import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../core/theme/app_theme.dart';
import '../models/passenger_models.dart';
import '../state/passenger_controller.dart';

/// Rapido-style All Services & Power Pass screen.
class ServicesPassScreen extends StatelessWidget {
  final VoidCallback onGoToRide;

  const ServicesPassScreen({super.key, required this.onGoToRide});

  @override
  Widget build(BuildContext context) {
    final ctrl = context.watch<PassengerController>();
    final coins = ctrl.profile?.coins ?? 0;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        const Text(
          'All Services',
          style: TextStyle(fontSize: 20, fontWeight: FontWeight.w900),
        ),
        const SizedBox(height: 12),
        GridView.count(
          crossAxisCount: 2,
          shrinkWrap: true,
          physics: const NeverScrollableScrollPhysics(),
          mainAxisSpacing: 12,
          crossAxisSpacing: 12,
          childAspectRatio: 1.35,
          children: [
            _ServiceTile(
              title: 'Shared E-Rickshaw',
              subtitle: 'Save 35% daily',
              icon: Icons.electric_rickshaw,
              color: AppTheme.ecoGreen,
              onTap: () {
                ctrl.selectCategory(VehicleCategory.eRickshaw);
                ctrl.setSharedERickshaw(true);
                onGoToRide();
              },
            ),
            _ServiceTile(
              title: 'Private E-Rickshaw',
              subtitle: 'Full seat comfort',
              icon: Icons.electric_rickshaw,
              color: AppTheme.primaryYellowDark,
              onTap: () {
                ctrl.selectCategory(VehicleCategory.eRickshaw);
                ctrl.setSharedERickshaw(false);
                onGoToRide();
              },
            ),
            _ServiceTile(
              title: 'Auto Rickshaw',
              subtitle: 'Fast doorstep pickup',
              icon: Icons.local_taxi,
              color: AppTheme.primaryYellowDark,
              onTap: () {
                ctrl.selectCategory(VehicleCategory.auto);
                onGoToRide();
              },
            ),
            _ServiceTile(
              title: 'Bike Taxi',
              subtitle: 'Beat city traffic',
              icon: Icons.two_wheeler,
              color: AppTheme.accentBlue,
              onTap: () {
                ctrl.selectCategory(VehicleCategory.bike);
                onGoToRide();
              },
            ),
            _ServiceTile(
              title: 'Mini Cab',
              subtitle: 'AC family ride',
              icon: Icons.directions_car,
              color: AppTheme.charcoal,
              onTap: () {
                ctrl.selectCategory(VehicleCategory.cab);
                onGoToRide();
              },
            ),
          ],
        ),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: AppTheme.charcoal,
            borderRadius: BorderRadius.circular(18),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Row(
                children: [
                  Icon(Icons.confirmation_number, color: AppTheme.primaryYellow),
                  SizedBox(width: 8),
                  Text(
                    'GoTurant Power Pass',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              const Text(
                'Flat 20% OFF on daily E-Rickshaw & Auto commutes for 30 days at just ₹99.',
                style: TextStyle(color: Colors.white70, fontSize: 13),
              ),
              const SizedBox(height: 12),
              ElevatedButton(
                onPressed: () async {
                  final err = await ctrl.payViaUpiApp(
                    amount: 99,
                    note: 'GoTurant Monthly Power Pass',
                  );
                  if (err != null && context.mounted) {
                    ScaffoldMessenger.of(context)
                        .showSnackBar(SnackBar(content: Text(err)));
                  }
                },
                child: const Text('Buy Power Pass • ₹99'),
              ),
            ],
          ),
        ),
        const SizedBox(height: 14),
        Card(
          child: ListTile(
            leading: const CircleAvatar(
              backgroundColor: AppTheme.primaryYellow,
              child: Icon(Icons.monetization_on, color: AppTheme.charcoal),
            ),
            title: const Text('GoTurant Loyalty Coins',
                style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text('Earn coins on every completed ride'),
            trailing: Text(
              '$coins Coins',
              style: const TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: 16,
                  color: AppTheme.ecoGreen),
            ),
          ),
        ),
      ],
    );
  }
}

class _ServiceTile extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _ServiceTile({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: isDark ? AppTheme.darkCard : Colors.white,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: isDark
                ? AppTheme.primaryYellow.withAlpha(75)
                : const Color(0xFFE5E7EB),
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, color: color, size: 32),
            const SizedBox(height: 8),
            Text(title,
                style:
                    const TextStyle(fontWeight: FontWeight.w800, fontSize: 14)),
            Text(subtitle,
                style:
                    const TextStyle(fontSize: 11, color: AppTheme.mutedText)),
          ],
        ),
      ),
    );
  }
}
