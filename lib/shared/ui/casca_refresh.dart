import 'dart:async';

import 'package:casca_app/app/theme/casca_radius.dart';
import 'package:casca_app/app/theme/casca_spacing.dart';
import 'package:casca_app/app/theme/casca_theme.dart';
import 'package:material_ui/material_ui.dart';

const Duration _noticeDuration = Duration(seconds: 4);
const String _failureMessage = 'No fue posible actualizar.';

class CascaRefresh extends StatefulWidget {
  const CascaRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
    this.indicatorKey,
  });

  final Future<void> Function() onRefresh;
  final Widget child;
  final GlobalKey<RefreshIndicatorState>? indicatorKey;

  @override
  State<CascaRefresh> createState() => _CascaRefreshState();
}

class _CascaRefreshState extends State<CascaRefresh> {
  Timer? _noticeTimer;
  bool _failed = false;

  Future<void> _refresh() async {
    _setFailed(false);
    try {
      await widget.onRefresh();
    } catch (_) {
      _setFailed(true);
    }
  }

  void _setFailed(bool failed) {
    if (!mounted) return;
    _noticeTimer?.cancel();
    if (failed) {
      _noticeTimer = Timer(_noticeDuration, () => _setFailed(false));
    }
    setState(() => _failed = failed);
  }

  @override
  void dispose() {
    _noticeTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.casca;

    return Stack(
      fit: StackFit.expand,
      children: [
        RefreshIndicator(
          key: widget.indicatorKey,
          color: colors.primary,
          backgroundColor: colors.surface,
          onRefresh: _refresh,
          child: widget.child,
        ),
        if (_failed)
          Positioned(
            top: CascaSpacing.space3,
            left: CascaSpacing.space4,
            right: CascaSpacing.space4,
            child: Center(
              child: Semantics(
                liveRegion: true,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: CascaSpacing.space4,
                    vertical: CascaSpacing.space3,
                  ),
                  decoration: BoxDecoration(
                    color: colors.dangerSoft,
                    borderRadius: CascaRadius.md,
                    border: Border.all(color: colors.danger),
                  ),
                  child: Text(
                    _failureMessage,
                    style: Theme.of(context).textTheme.bodyMedium
                        ?.copyWith(color: colors.danger),
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }
}
