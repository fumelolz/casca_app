import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/layout/page_padding.dart';
import 'package:casca_app/core/layout/sidebar_controller.dart';
import 'package:casca_app/shared/ui/casca_breadcrumb.dart';
import 'package:casca_app/shared/ui/casca_page_header.dart';
import 'package:casca_app/shared/ui/casca_refresh.dart';
import 'package:material_ui/material_ui.dart';

const double _defaultMaxWidth = 760;

class CascaSettingsPage extends StatelessWidget {
  const CascaSettingsPage({
    super.key,
    required this.title,
    this.subtitle = '',
    required this.children,
    this.tabs,
    this.action,
    this.onRefresh,
    this.parent,
    this.header,
    this.maxWidth = _defaultMaxWidth,
    this.inlineAction = false,
  });

  final String title;
  final String subtitle;
  final Widget? tabs;
  final Widget? action;
  final Future<void> Function()? onRefresh;
  final CascaCrumb? parent;
  final Widget? header;
  final double maxWidth;
  final bool inlineAction;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final mobile = MediaQuery.sizeOf(context).width <= mobileBreakpoint;
    final navigation = tabs;
    final crumb = parent;
    final hero = header;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (hero == null)
          CascaPageHeader(
            title: title,
            subtitle: subtitle,
            action: action,
            parent: crumb,
            inlineAction: inlineAction,
          )
        else ...[
          if (crumb != null) ...[
            CascaBreadcrumb(parent: crumb, title: title),
            const SizedBox(height: CascaSpacing.space5),
          ],
          hero,
          const SizedBox(height: CascaSpacing.space5),
          Divider(height: 1, thickness: 1, color: colors.border),
          const SizedBox(height: CascaSpacing.space1),
        ],
        const SizedBox(height: CascaSpacing.space4),
        if (navigation != null) ...[
          navigation,
          const SizedBox(height: CascaSpacing.space4),
        ],
        Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: CascaSpacing.space5,
          children: children,
        ),
      ],
    );

    final refresh = onRefresh;
    final page = SingleChildScrollView(
      physics: refresh == null ? null : const AlwaysScrollableScrollPhysics(),
      padding: pagePadding(context),
      child: Align(
        alignment: Alignment.topCenter,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: maxWidth),
          child: mobile
              ? content
              : Container(
                  padding: const EdgeInsets.all(CascaSpacing.space6),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    borderRadius: CascaRadius.lg,
                    border: Border.all(color: colors.border),
                  ),
                  child: content,
                ),
        ),
      ),
    );
    if (refresh == null) return page;

    return CascaRefresh(onRefresh: refresh, child: page);
  }
}
