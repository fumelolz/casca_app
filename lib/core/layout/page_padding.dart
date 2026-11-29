import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/core/layout/sidebar_controller.dart';
import 'package:material_ui/material_ui.dart';

EdgeInsets pagePadding(BuildContext context) {
  final isMobile = MediaQuery.sizeOf(context).width <= mobileBreakpoint;
  return isMobile
      ? const EdgeInsets.all(CascaSpacing.space5)
            .copyWith(top: CascaSpacing.space2)
      : const EdgeInsets.all(CascaSpacing.space7)
            .copyWith(top: CascaSpacing.space4);
}
