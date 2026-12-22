import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:material_ui/material_ui.dart';

enum PaymentTone { blue, green, yellow, indigo, orange, teal }

class PaymentCard extends StatelessWidget {
  const PaymentCard({super.key, required this.child, this.padded = true});

  final Widget child;
  final bool padded;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padded ? const EdgeInsets.all(CascaSpacing.space4) : null,
      decoration: BoxDecoration(
        borderRadius: CascaRadius.md,
        border: Border.all(color: context.casca.border),
      ),
      child: child,
    );
  }
}

class PaymentMethodIcon extends StatelessWidget {
  const PaymentMethodIcon(this.icon, this.tone, {super.key});

  final String icon;
  final PaymentTone tone;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final (background, foreground) = switch (tone) {
      PaymentTone.blue => (colors.primarySoft, colors.primary),
      PaymentTone.green => (colors.successSoft, colors.success),
      PaymentTone.yellow => (colors.warningSoft, colors.warning),
      PaymentTone.indigo => (colors.infoSoft, colors.info),
      PaymentTone.orange => (colors.dangerSoft, colors.danger),
      PaymentTone.teal => (colors.backgroundHover, colors.text),
    };

    return Container(
      width: CascaSpacing.space8,
      height: CascaSpacing.space8,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: background,
        borderRadius: CascaRadius.sm,
      ),
      child: CascaIcon(icon, size: CascaSpacing.space5, color: foreground),
    );
  }
}

class PaymentMethodRow extends StatelessWidget {
  const PaymentMethodRow({
    super.key,
    required this.icon,
    required this.tone,
    required this.label,
    this.subtitle,
    this.trailing,
    this.chevron = false,
    this.onTap,
  });

  final String icon;
  final PaymentTone tone;
  final String label;
  final String? subtitle;
  final Widget? trailing;
  final bool chevron;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final trailing = this.trailing;
    final subtitle = this.subtitle;
    final textTheme = Theme.of(context).textTheme;

    return InkWell(
      onTap: onTap,
      borderRadius: CascaRadius.md,
      child: Padding(
        padding: const EdgeInsets.all(CascaSpacing.space3),
        child: Row(
          spacing: CascaSpacing.space3,
          children: [
            PaymentMethodIcon(icon, tone),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: textTheme.bodyMedium),
                  if (subtitle != null)
                    Text(
                      subtitle,
                      style: textTheme.bodySmall?.copyWith(
                        color: context.casca.textSecondary,
                      ),
                    ),
                ],
              ),
            ),
            ?trailing,
            if (chevron)
              CascaIcon(
                CascaIcons.chevronRight,
                size: CascaSpacing.space4,
                color: context.casca.textMuted,
              ),
          ],
        ),
      ),
    );
  }
}

class PaymentHeaderAmount extends StatelessWidget {
  const PaymentHeaderAmount({
    super.key,
    required this.label,
    required this.amount,
    this.color,
  });

  final String label;
  final String amount;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Text(
          label,
          style: textTheme.bodyMedium?.copyWith(
            color: context.casca.textSecondary,
          ),
        ),
        Text(
          amount,
          style: textTheme.headlineMedium?.copyWith(
            fontSize: CascaFontSize.xxl,
            fontWeight: CascaFontWeight.semibold,
            color: color,
          ),
        ),
      ],
    );
  }
}
