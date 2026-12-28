import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import '../../core/constants/app_colors.dart';
import '../../core/services/api_client.dart';
import 'onboarding_screen.dart';

/// Screen 01: Splash & Real Mandatory Mobile GPS Gate (Blueprint v2.0 Page 13)
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  bool _checking = false;
  String? _statusMsg;
  bool _gpsOff = false;

  Future<void> _requestRealGps() async {
    setState(() {
      _checking = true;
      _statusMsg = null;
      _gpsOff = false;
    });

    try {
      // 1. Check if mobile Location / GPS switch is turned ON
      final serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        if (!mounted) return;
        setState(() {
          _checking = false;
          _gpsOff = true;
          _statusMsg = 'Your phone Location (GPS) is OFF. Please turn it ON to find nearby courts.';
        });
        await Geolocator.openLocationSettings();
        return;
      }

      // 2. Request Android/iOS Location Permission
      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        if (!mounted) return;
        setState(() {
          _checking = false;
          _statusMsg = 'Location permission denied. Tap "Allow GPS Access" and allow while using app.';
        });
        return;
      }
      if (permission == LocationPermission.deniedForever) {
        if (!mounted) return;
        setState(() {
          _checking = false;
          _statusMsg = 'Location permission permanently denied. Tap "Open App Settings" to enable it.';
        });
        return;
      }

      // 3. Fetch real device GPS coordinates
      final pos = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 10),
        ),
      );
      CourtBookApi.instance.userLat = pos.latitude;
      CourtBookApi.instance.userLng = pos.longitude;
      CourtBookApi.instance.hasRealGps = true;

      if (!mounted) return;
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const OnboardingScreen()),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _checking = false;
        _statusMsg = 'Could not lock GPS yet. Make sure Location is ON and try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
          child: Column(
            children: [
              const Spacer(),
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.primary, width: 4),
                  color: AppColors.surface,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withValues(alpha: 0.25),
                      blurRadius: 24,
                      spreadRadius: 2,
                    ),
                  ],
                ),
                alignment: Alignment.center,
                child: const Text(
                  'CB',
                  style: TextStyle(
                    fontSize: 34,
                    fontWeight: FontWeight.w900,
                    color: AppColors.lime,
                    letterSpacing: 1,
                  ),
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'CourtBook',
                style: TextStyle(fontSize: 32, fontWeight: FontWeight.w800),
              ),
              const SizedBox(height: 6),
              const Text(
                'Find your court, Book your game',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: AppColors.lime,
                ),
              ),
              const Spacer(),
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: AppColors.surface,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: _gpsOff ? AppColors.amber : AppColors.surface2),
                ),
                child: Column(
                  children: [
                    Container(
                      width: 52,
                      height: 52,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppColors.amber.withValues(alpha: 0.14),
                      ),
                      child: const Icon(Icons.location_on_rounded, color: AppColors.amber, size: 30),
                    ),
                    const SizedBox(height: 12),
                    Text(
                      _gpsOff ? 'Turn On Mobile Location' : 'Location Required',
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w800),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      _statusMsg ??
                          'CourtBook accesses your live mobile GPS to find indoor cricket nets, badminton & basketball courts within 2–3 km ("Not Far").',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: _statusMsg != null ? AppColors.amber : AppColors.textMuted,
                        fontSize: 13.5,
                        height: 1.45,
                      ),
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton.icon(
                      onPressed: _checking ? null : _requestRealGps,
                      icon: _checking
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(strokeWidth: 2, color: AppColors.background),
                            )
                          : const Icon(Icons.my_location_rounded),
                      label: Text(
                        _checking
                            ? 'Accessing Mobile GPS...'
                            : (_gpsOff ? 'Turn On Location & Retry' : 'Allow GPS Access'),
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextButton(
                      onPressed: () async {
                        await Geolocator.openAppSettings();
                      },
                      child: const Text(
                        'Open App Settings',
                        style: TextStyle(color: AppColors.textMuted, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '100% Free Forever for Players & Court Owners',
                style: TextStyle(color: AppColors.textMuted, fontSize: 12),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
