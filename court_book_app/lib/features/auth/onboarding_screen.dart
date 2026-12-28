import 'package:flutter/material.dart';
import '../../core/constants/app_colors.dart';
import 'login_screen.dart';

/// Screen 02: Onboarding Carousel (3 slides + Radar Visual — Blueprint v2.0 Page 13)
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final _controller = PageController();
  int _page = 0;

  static const _slides = [
    (
      icon: Icons.radar_rounded,
      color: AppColors.primary,
      badge: '2–3 km • Not Far',
      title: 'Nearby Courts in Seconds',
      body: 'No more driving from indoor to indoor. Instantly see cricket nets, badminton & basketball courts within 2–3 km.',
    ),
    (
      icon: Icons.flash_on_rounded,
      color: AppColors.amber,
      badge: 'Live Free Slots',
      title: 'Chat, Call & Pay Fee',
      body: 'Check real-time empty slots, chat directly with owners, grab their number, and pay fees to verified accounts.',
    ),
    (
      icon: Icons.gavel_rounded,
      color: AppColors.lime,
      badge: 'Works Offline',
      title: 'Official Sports Laws',
      body: 'Settle match disputes on the court with Indoor Cricket, Badminton & Basketball rules in English & Roman Urdu.',
    ),
  ];

  void _goLogin() {
    Navigator.of(context).pushReplacement(
      MaterialPageRoute(builder: (_) => const LoginScreen()),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    'CourtBook',
                    style: TextStyle(color: AppColors.lime, fontWeight: FontWeight.w800, fontSize: 16),
                  ),
                  TextButton(
                    onPressed: _goLogin,
                    child: const Text('Skip', style: TextStyle(color: AppColors.textMuted)),
                  ),
                ],
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemCount: _slides.length,
                  itemBuilder: (_, i) {
                    final s = _slides[i];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Stack(
                          alignment: Alignment.center,
                          children: [
                            Container(
                              width: 196,
                              height: 196,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: s.color.withValues(alpha: 0.18), width: 1.5),
                              ),
                            ),
                            Container(
                              width: 148,
                              height: 148,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: AppColors.surface,
                                border: Border.all(color: s.color.withValues(alpha: 0.55), width: 2.5),
                              ),
                            ),
                            Container(
                              width: 96,
                              height: 96,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: s.color.withValues(alpha: 0.16),
                              ),
                              child: Icon(s.icon, size: 52, color: s.color),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                          decoration: BoxDecoration(
                            color: s.color.withValues(alpha: 0.16),
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Text(
                            s.badge,
                            style: TextStyle(color: s.color, fontWeight: FontWeight.w800, fontSize: 12),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          s.title,
                          textAlign: TextAlign.center,
                          style: const TextStyle(fontSize: 24, fontWeight: FontWeight.w800),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          s.body,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: AppColors.textMuted, fontSize: 14.5, height: 1.5),
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(_slides.length, (i) {
                  final active = i == _page;
                  return AnimatedContainer(
                    duration: const Duration(milliseconds: 200),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: active ? 26 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: active ? AppColors.primary : AppColors.surface2,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  if (_page < _slides.length - 1) {
                    _controller.nextPage(
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeOut,
                    );
                  } else {
                    _goLogin();
                  }
                },
                child: Text(_page == _slides.length - 1 ? 'Get Started' : 'Next'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
