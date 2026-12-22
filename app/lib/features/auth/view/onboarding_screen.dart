import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../l10n/loc.dart';
import '../../../ui/widgets.dart';

/// S1a: three short intro slides, shown before sign-in.
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _Slide {
  const _Slide(this.icon, this.title, this.body);
  final IconData icon;
  final String title;
  final String body;
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _slides = [
    _Slide(
      Icons.account_balance_wallet,
      'Split expenses, not friendships',
      'Track shared costs with your flatmates and see exactly who owes whom.',
    ),
    _Slide(
      Icons.groups,
      'Everyone sees the same numbers',
      'Add an expense in a few seconds. Balances update for the whole group.',
    ),
    _Slide(
      Icons.task_alt,
      'Settle up with fewer payments',
      'We work out the smallest set of payments that clears every debt.',
    ),
  ];

  final _controller = PageController();
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _slides.length - 1) {
      context.go('/signin');
    } else {
      _controller.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    final last = _page == _slides.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            children: [
              Align(
                alignment: Alignment.centerRight,
                child: TextButton(
                  onPressed: () => context.go('/signin'),
                  child: Text(context.tr('Skip')),
                ),
              ),
              Expanded(
                child: PageView.builder(
                  controller: _controller,
                  itemCount: _slides.length,
                  onPageChanged: (i) => setState(() => _page = i),
                  itemBuilder: (context, i) {
                    final slide = _slides[i];
                    return Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Container(
                          width: 200,
                          height: 200,
                          decoration: BoxDecoration(
                            color: s.primaryContainer,
                            shape: BoxShape.circle,
                          ),
                          child: Icon(slide.icon, size: 96, color: s.primary),
                        ),
                        const SizedBox(height: 28),
                        const Wrap(
                          spacing: -10,
                          children: [
                            Avatar('Ayşe Kaya', size: 44, filled: true),
                            Avatar('Mert Demir', size: 44),
                            Avatar('Deniz Yılmaz', size: 44),
                          ],
                        ),
                        const SizedBox(height: 28),
                        Text(
                          context.tr(slide.title),
                          style: t.headlineMedium,
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 12),
                        Text(
                          context.tr(slide.body),
                          style: t.bodyLarge?.copyWith(color: s.onSurfaceVariant),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    );
                  },
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (var i = 0; i < _slides.length; i++)
                    AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      width: i == _page ? 24 : 8,
                      height: 8,
                      decoration: BoxDecoration(
                        color: i == _page ? s.primary : s.outlineVariant,
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: FilledButton(
                  onPressed: _next,
                  child: Text(last ? context.tr('Get started') : context.tr('Next')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
