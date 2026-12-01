import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:casca_app/app/theme/casca_typography.dart';
import 'package:casca_app/core/routing/app_routes.dart';
import 'package:casca_app/shared/ui/casca_icon.dart';
import 'package:casca_app/shared/ui/casca_link.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class AuthCardLayout extends StatelessWidget {
  const AuthCardLayout({
    super.key,
    required this.child,
    this.showBackLink = false,
    this.overlay,
    this.onBack,
  });

  static const double _formWidth = 400;

  final Widget child;
  final bool showBackLink;
  final Widget? overlay;
  final VoidCallback? onBack;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: onBack == null,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) onBack?.call();
      },
      child: _scaffold(context),
    );
  }

  Widget _scaffold(BuildContext context) {
    final colors = context.casca;
    final overlay = this.overlay;

    return Scaffold(
      backgroundColor: colors.surface,
      body: Stack(
        children: [
          SafeArea(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(
                  horizontal: CascaSpacing.space4,
                  vertical: CascaSpacing.space6,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const _Brand(),
                    const SizedBox(height: CascaSpacing.space6),
                    SizedBox(
                      width: _formWidth,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          child,
                          if (showBackLink) ...[
                            const SizedBox(height: CascaSpacing.space5),
                            const _BackToLogin(),
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          ?overlay,
        ],
      ),
    );
  }
}

class AuthStatusBadge extends StatelessWidget {
  const AuthStatusBadge({super.key, required this.icon});

  static const double _size = 56;

  final String icon;

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;

    return Container(
      width: _size,
      height: _size,
      alignment: Alignment.center,
      decoration: BoxDecoration(shape: BoxShape.circle, color: colors.infoSoft),
      child: CascaIcon(icon, size: CascaFontSize.xl, color: colors.info),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand();

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;
    final textTheme = Theme.of(context).textTheme;

    return Column(
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: colors.info,
                borderRadius: BorderRadius.circular(16),
              ),
              alignment: Alignment.center,
              child: CascaIcon(
                CascaIcons.brandBag,
                size: 22,
                color: colors.onPrimary,
              ),
            ),
            const SizedBox(width: CascaSpacing.space3),
            Flexible(
              child: Text(
                'Casca tiendas',
                style: textTheme.displaySmall?.copyWith(letterSpacing: -0.64),
              ),
            ),
          ],
        ),
        const SizedBox(height: CascaSpacing.space3),
        Text(
          'Punto de venta y gestión de tiendas',
          style: textTheme.bodySmall?.copyWith(letterSpacing: 0.24),
        ),
      ],
    );
  }
}

class _BackToLogin extends StatelessWidget {
  const _BackToLogin();

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;

    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        CascaIcon(
          CascaIcons.arrowLeft,
          size: CascaFontSize.sm,
          color: colors.info,
        ),
        const SizedBox(width: CascaSpacing.space2),
        CascaLink(
          label: 'Volver a iniciar sesión',
          onTap: () => context.go(AppRoutes.login),
        ),
      ],
    );
  }
}
