import 'package:material_ui/material_ui.dart';

import '../data/models/models.dart';
import '../l10n/loc.dart';

/// Colour of a balance. The direction is also shown by an arrow icon, a sign
/// and a text label, never by colour alone (accessibility, design PDF).
Color balanceColor(ColorScheme s, int minor) => minor > 0
    ? s.primary
    : minor < 0
        ? s.tertiary
        : s.onSurfaceVariant;

IconData balanceIcon(int minor) => minor > 0
    ? Icons.north_east
    : minor < 0
        ? Icons.south_west
        : Icons.check;

IconData groupIcon(GroupType type) => switch (type) {
      GroupType.home => Icons.home,
      GroupType.trip => Icons.luggage,
      GroupType.other => Icons.group,
    };

/// Round avatar with initials.
class Avatar extends StatelessWidget {
  const Avatar(this.name, {super.key, this.size = 40, this.filled = false});

  final String name;
  final double size;

  /// Strong (primary) background instead of the soft container colour.
  final bool filled;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final initials = Member(id: '', name: name).initials;
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: filled ? s.primary : s.primaryContainer,
        ),
        child: Text(
          initials,
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
                fontSize: size * 0.38,
                color: filled ? s.onPrimary : s.onPrimaryContainer,
              ),
        ),
      ),
    );
  }
}

/// A money amount with an arrow icon, coloured by direction.
class BalanceText extends StatelessWidget {
  const BalanceText(
    this.minor, {
    super.key,
    this.style,
    this.signed = false,
    this.semanticLabel,
  });

  final int minor;
  final TextStyle? style;

  /// Show an explicit "+" / "−" sign in front of the amount.
  final bool signed;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final color = balanceColor(scheme, minor);
    final base = style ?? Theme.of(context).textTheme.titleMedium!;
    final loc = context.loc;
    final label = semanticLabel ??
        (minor > 0
            ? loc.t('Owed {amount}', {'amount': loc.money(minor)})
            : minor < 0
                ? loc.t('Owe {amount}', {'amount': loc.money(-minor)})
                : loc.t('Settled'));
    return Semantics(
      label: label,
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(balanceIcon(minor), size: (base.fontSize ?? 16), color: color),
          const SizedBox(width: 4),
          Text(
            signed ? loc.moneySigned(minor) : loc.money(minor.abs()),
            style: base.copyWith(color: color),
          ),
        ],
      ),
    );
  }
}

/// Section heading used on several screens.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) =>
      Text(text, style: Theme.of(context).textTheme.titleMedium);
}

/// A large rounded card in the primary container colour (balance summaries).
class SummaryCard extends StatelessWidget {
  const SummaryCard({super.key, required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: Theme.of(context).colorScheme.primaryContainer,
          borderRadius: BorderRadius.circular(28),
        ),
        child: child,
      );
}

/// Centered empty / success state with a big icon (S2b, S7c).
class StateView extends StatelessWidget {
  const StateView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.actions = const [],
  });

  final IconData icon;
  final String title;
  final String message;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final s = Theme.of(context).colorScheme;
    final t = Theme.of(context).textTheme;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 160,
              height: 160,
              decoration:
                  BoxDecoration(color: s.primaryContainer, shape: BoxShape.circle),
              child: Icon(icon, size: 72, color: s.primary),
            ),
            const SizedBox(height: 24),
            Text(title, style: t.headlineSmall, textAlign: TextAlign.center),
            const SizedBox(height: 8),
            Text(
              message,
              style: t.bodyLarge?.copyWith(color: s.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            for (final a in actions) ...[a, const SizedBox(height: 12)],
          ],
        ),
      ),
    );
  }
}
