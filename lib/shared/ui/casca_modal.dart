import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/core/layout/sidebar_controller.dart';
import 'package:casca_app/shared/ui/casca_button.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:material_ui/material_ui.dart';

enum CascaModalSize {
  sm(400),
  md(520),
  lg(720);

  const CascaModalSize(this.maxWidth);

  final double maxWidth;
}

enum CascaModalPosition { center, side }

const Duration _sideDuration = Duration(milliseconds: 220);
const Color _barrierColor = Color(0x520F172A);
const double _closeSize = 44;
const double _sheetMaxHeightFactor = 0.92;

Future<T?> showCascaModal<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  CascaModalSize size = CascaModalSize.md,
  CascaModalPosition position = CascaModalPosition.center,
  bool dismissible = true,
}) {
  final isMobile = MediaQuery.sizeOf(context).width <= mobileBreakpoint;
  final animation = MediaQuery.disableAnimationsOf(context)
      ? AnimationStyle.noAnimation
      : null;

  if (isMobile) {
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      useRootNavigator: true,
      isDismissible: dismissible,
      enableDrag: dismissible,
      backgroundColor: context.casca.surface,
      barrierColor: _barrierColor,
      sheetAnimationStyle: animation,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(CascaRadius.xlValue),
        ),
      ),
      clipBehavior: Clip.antiAlias,
      builder: (sheetContext) => PopScope(
        canPop: dismissible,
        child: Padding(
          padding: EdgeInsets.only(
            bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
          ),
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight:
                  MediaQuery.sizeOf(sheetContext).height *
                  _sheetMaxHeightFactor,
            ),
            child: SafeArea(top: false, child: builder(sheetContext)),
          ),
        ),
      ),
    );
  }

  if (position == CascaModalPosition.side) {
    return showGeneralDialog<T>(
      context: context,
      barrierDismissible: dismissible,
      barrierLabel: 'Cerrar',
      barrierColor: _barrierColor,
      transitionDuration: animation == null ? _sideDuration : Duration.zero,
      transitionBuilder: (_, animation, _, child) => SlideTransition(
        position: Tween(
          begin: const Offset(1, 0),
          end: Offset.zero,
        ).animate(CurvedAnimation(parent: animation, curve: Curves.easeOut)),
        child: child,
      ),
      pageBuilder: (dialogContext, _, _) => PopScope(
        canPop: dismissible,
        child: Align(
          alignment: Alignment.centerRight,
          child: Material(
            color: dialogContext.casca.surface,
            child: SizedBox(
              width: size.maxWidth,
              height: double.infinity,
              child: Padding(
                padding: EdgeInsets.only(
                  bottom: MediaQuery.viewInsetsOf(dialogContext).bottom,
                ),
                child: SafeArea(
                  left: false,
                  child: _FullHeight(child: builder(dialogContext)),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  return showDialog<T>(
    context: context,
    barrierDismissible: dismissible,
    barrierColor: _barrierColor,
    animationStyle: animation,
    builder: (dialogContext) => PopScope(
      canPop: dismissible,
      child: Dialog(
        backgroundColor: dialogContext.casca.surface,
        insetPadding: const EdgeInsets.all(CascaSpacing.space6),
        shape: const RoundedRectangleBorder(borderRadius: CascaRadius.lg),
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxWidth: size.maxWidth),
          child: builder(dialogContext),
        ),
      ),
    ),
  );
}

class _FullHeight extends InheritedWidget {
  const _FullHeight({required super.child});

  static bool of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<_FullHeight>() != null;

  @override
  bool updateShouldNotify(_FullHeight oldWidget) => false;
}

class CascaModal extends StatelessWidget {
  const CascaModal({
    super.key,
    required this.title,
    required this.child,
    this.actions = const [],
    this.pinned,
    this.summary,
    this.showCloseButton = true,
  });

  final String title;
  final Widget child;
  final List<Widget> actions;
  final Widget? pinned;
  final Widget? summary;
  final bool showCloseButton;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;

    return Semantics(
      scopesRoute: true,
      namesRoute: true,
      explicitChildNodes: true,
      label: title,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Container(
            padding: const EdgeInsets.only(
              left: CascaSpacing.space5,
              right: CascaSpacing.space2,
              top: CascaSpacing.space2,
              bottom: CascaSpacing.space2,
            ),
            decoration: BoxDecoration(
              border: Border(bottom: BorderSide(color: colors.border)),
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: _closeSize),
              child: Row(
                children: [
                  Expanded(child: Text(title, style: textTheme.titleMedium)),
                  if (showCloseButton) const _CloseButton(),
                ],
              ),
            ),
          ),
          if (pinned case final pinned?)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                CascaSpacing.space5,
                CascaSpacing.space4,
                CascaSpacing.space5,
                0,
              ),
              child: pinned,
            ),
          Flexible(
            fit: _FullHeight.of(context) ? FlexFit.tight : FlexFit.loose,
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(CascaSpacing.space5),
              child: child,
            ),
          ),
          if (actions.isNotEmpty)
            Container(
              padding: const EdgeInsets.all(CascaSpacing.space4),
              decoration: BoxDecoration(
                border: Border(top: BorderSide(color: colors.border)),
              ),
              child: Wrap(
                alignment: summary == null
                    ? WrapAlignment.end
                    : WrapAlignment.spaceBetween,
                crossAxisAlignment: WrapCrossAlignment.center,
                spacing: CascaSpacing.space3,
                runSpacing: CascaSpacing.space2,
                children: summary == null
                    ? actions
                    : [
                        summary!,
                        Wrap(
                          spacing: CascaSpacing.space3,
                          runSpacing: CascaSpacing.space2,
                          children: actions,
                        ),
                      ],
              ),
            ),
        ],
      ),
    );
  }
}

class _CloseButton extends StatelessWidget {
  const _CloseButton();

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: 'Cerrar',
      excludeSemantics: true,
      child: InkResponse(
        onTap: () => Navigator.of(context).pop(),
        radius: _closeSize / 2,
        child: SizedBox(
          width: _closeSize,
          height: _closeSize,
          child: Center(
            child: CascaIcon(
              CascaIcons.xmark,
              size: CascaSpacing.space4,
              color: context.casca.textSecondary,
            ),
          ),
        ),
      ),
    );
  }
}

Future<bool> showCascaConfirm({
  required BuildContext context,
  required String title,
  required String message,
  required String confirmLabel,
  String cancelLabel = 'Cancelar',
  bool danger = false,
}) async {
  final confirmed = await showCascaModal<bool>(
    context: context,
    size: CascaModalSize.sm,
    builder: (modalContext) => CascaModal(
      title: title,
      actions: [
        CascaButton(
          label: cancelLabel,
          variant: CascaButtonVariant.secondary,
          onPressed: () => Navigator.of(modalContext).pop(false),
        ),
        CascaButton(
          label: confirmLabel,
          variant: danger
              ? CascaButtonVariant.danger
              : CascaButtonVariant.primary,
          onPressed: () => Navigator.of(modalContext).pop(true),
        ),
      ],
      child: Text(message, style: Theme.of(modalContext).textTheme.bodyMedium),
    ),
  );
  return confirmed ?? false;
}
