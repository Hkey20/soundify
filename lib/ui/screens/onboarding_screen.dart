import 'package:flutter/material.dart';
import '../../core/storage/app_prefs.dart';
import '../theme/app_theme.dart';
import 'auth/login_screen.dart';

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  final PageController _controller = PageController();
  int _page = 0;

  final List<({IconData icon, String title, String desc})> _slides = const [
    (
      icon: Icons.headphones_rounded,
      title: 'استریم آنلاین موسیقی',
      desc: 'به هزاران قطعه موسیقی با کیفیت بالا و بدون قطعی گوش دهید.',
    ),
    (
      icon: Icons.queue_music_rounded,
      title: 'پلی‌لیست و علاقه‌مندی‌های شخصی',
      desc: 'آهنگ‌های محبوب خود را ذخیره کنید و پلی‌لیست اختصاصی بسازید.',
    ),
    (
      icon: Icons.fingerprint_rounded,
      title: 'امنیت و پخش در پس‌زمینه',
      desc: 'ورود امن با اثر انگشت و کنترل کامل موسیقی از صفحه قفل گوشی.',
    ),
  ];

  Future<void> _finish() async {
    await AppPrefs.instance.setOnboardingSeen(true);
    if (!mounted) return;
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
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton(
                  onPressed: _finish,
                  child: const Text('رد کردن'),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (_, i) {
                    final slide = _slides[i];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        CircleAvatar(
                          radius: 64,
                          backgroundColor: AppTheme.surfaceLight,
                          child: Icon(slide.icon, size: 64, color: AppTheme.primary),
                        ),
                        const SizedBox(height: 32),
                        Text(
                          slide.title,
                          style: const TextStyle(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          slide.desc,
                          style: const TextStyle(
                            color: AppTheme.textSecondary,
                            fontSize: 15,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  _slides.length,
                  (i) => AnimatedContainer(
                    duration: const Duration(milliseconds: 250),
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    width: _page == i ? 24 : 8,
                    height: 8,
                    decoration: BoxDecoration(
                      color: _page == i ? AppTheme.primary : AppTheme.surfaceLight,
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () {
                  if (_page < _slides.length - 1) {
                    _controller.nextPage(
                      duration: const Duration(milliseconds: 300),
                      curve: Curves.easeOut,
                    );
                  } else {
                    _finish();
                  }
                },
                child: Text(_page == _slides.length - 1 ? 'شروع کنید' : 'بعدی'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
