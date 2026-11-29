import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/shared/ui/casca_breadcrumb.dart';
import 'package:material_ui/material_ui.dart';

class CascaPageHeader extends StatelessWidget {
  const CascaPageHeader({
    super.key,
    required this.title,
    required this.subtitle,
    this.action,
    this.parent,
  });

  final String title;
  final String subtitle;
  final Widget? action;
  final CascaCrumb? parent;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;
    final crumb = parent;

    return Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: CascaSpacing.space4,
      runSpacing: CascaSpacing.space3,
      children: [
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (crumb == null)
              Text(title, style: textTheme.headlineMedium)
            else
              CascaBreadcrumb(parent: crumb, title: title),
            const SizedBox(height: CascaSpacing.space1),
            Text(
              subtitle,
              style: textTheme.bodyMedium?.copyWith(color: colors.textMuted),
            ),
          ],
        ),
        ?action,
      ],
    );
  }
}
