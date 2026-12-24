import 'package:casca_app/app/router/app_router.dart';
import 'package:casca_app/core/appearance/theme_mode_controller.dart';
import 'package:casca_app/core/sync/sales_sync_controller.dart';
import 'package:casca_app/features/pos/presentation/providers/saved_catalog_provider.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'theme/casca_theme.dart';

const Locale appLocale = Locale('es', 'MX');

class CascaApp extends ConsumerWidget {
  const CascaApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.listen(salesSyncProvider, (_, _) {});
    ref.listen(savedCatalogProvider, (_, _) {});

    return MaterialApp.router(
      title: 'Casca',
      locale: appLocale,
      supportedLocales: const [appLocale],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      debugShowCheckedModeBanner: false,
      theme: CascaTheme.light,
      darkTheme: CascaTheme.dark,
      themeMode: ref.watch(themeModeProvider),
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) {
        final dark = Theme.of(context).brightness == Brightness.dark;
        final base = dark
            ? SystemUiOverlayStyle.light
            : SystemUiOverlayStyle.dark;

        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: base.copyWith(
            statusBarColor: Colors.transparent,
            systemNavigationBarColor: Colors.transparent,
            systemNavigationBarContrastEnforced: false,
          ),
          child: child!,
        );
      },
    );
  }
}
