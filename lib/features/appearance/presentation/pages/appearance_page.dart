import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/core/appearance/pos_only_in_stock_controller.dart';
import 'package:casca_app/core/appearance/pos_show_images_controller.dart';
import 'package:casca_app/core/appearance/theme_mode_controller.dart';
import 'package:casca_app/core/layout/sidebar_controller.dart';
import 'package:casca_app/features/appearance/presentation/widgets/theme_option_card.dart';
import 'package:casca_app/shared/ui/casca_settings_group.dart';
import 'package:casca_app/shared/ui/casca_settings_page.dart';
import 'package:casca_app/shared/ui/casca_switch.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

const Map<ThemeMode, String> _themeLabels = {
  ThemeMode.light: 'Claro',
  ThemeMode.dark: 'Oscuro',
  ThemeMode.system: 'Sistema',
};

class AppearancePage extends ConsumerWidget {
  const AppearancePage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final themeMode = ref.watch(themeModeProvider);
    final collapsed = ref.watch(sidebarProvider.select((s) => s.collapsed));
    final isMobile = MediaQuery.sizeOf(context).width <= mobileBreakpoint;
    void setCollapsed(bool value) =>
        ref.read(sidebarProvider.notifier).setCollapsed(value);

    final onlyInStock = ref.watch(posOnlyInStockProvider);
    void setOnlyInStock(bool value) =>
        ref.read(posOnlyInStockProvider.notifier).select(value);

    final showImages = ref.watch(posShowImagesProvider);
    void setShowImages(bool value) =>
        ref.read(posShowImagesProvider.notifier).select(value);

    return CascaSettingsPage(
      title: 'Apariencia',
      subtitle: 'Elige cómo se ve Casca en este dispositivo.',
      children: [
        CascaSettingsGroup(
          label: 'Tema',
          rows: [
            Padding(
              padding: const EdgeInsets.all(CascaSpacing.space4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: CascaSpacing.space3,
                children: [
                  for (final entry in _themeLabels.entries)
                    Expanded(
                      child: ThemeOptionCard(
                        label: entry.value,
                        mode: entry.key,
                        selected: themeMode == entry.key,
                        onTap: () => ref
                            .read(themeModeProvider.notifier)
                            .select(entry.key),
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
        if (!isMobile)
          CascaSettingsGroup(
            label: 'Menú lateral',
            rows: [
              CascaSettingsRow(
                title: 'Menú contraído',
                onTap: () => setCollapsed(!collapsed),
                description: 'Mantener el menú lateral contraído.',
                trailing: CascaSwitch(
                  value: collapsed,
                  semanticLabel: 'Menú contraído',
                  onChanged: setCollapsed,
                ),
              ),
            ],
          ),
        CascaSettingsGroup(
          label: 'Punto de venta',
          rows: [
            CascaSettingsRow(
              title: 'Solo productos con existencias',
              onTap: () => setOnlyInStock(!onlyInStock),
              description: 'Ocultar los productos agotados al vender.',
              trailing: CascaSwitch(
                value: onlyInStock,
                semanticLabel: 'Solo productos con existencias',
                onChanged: setOnlyInStock,
              ),
            ),
            CascaSettingsRow(
              title: 'Imágenes de los productos',
              onTap: () => setShowImages(!showImages),
              description:
                  'Desactívalo para ahorrar datos y ver más productos en '
                  'pantalla.',
              trailing: CascaSwitch(
                value: showImages,
                semanticLabel: 'Imágenes de los productos',
                onChanged: setShowImages,
              ),
            ),
          ],
        ),
      ],
    );
  }
}
