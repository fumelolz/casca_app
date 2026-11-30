import 'package:material_ui/material_ui.dart';

const double _pressedScale = 0.96;
const double _pressedOpacity = 0.65;
const Duration _pressDuration = Duration(milliseconds: 90);
const Duration _releaseDuration = Duration(milliseconds: 160);

class CascaPressable extends StatefulWidget {
  const CascaPressable({super.key, required this.onTap, required this.child});

  final VoidCallback? onTap;
  final Widget child;

  @override
  State<CascaPressable> createState() => _CascaPressableState();
}

class _CascaPressableState extends State<CascaPressable>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press = AnimationController(
    vsync: this,
    duration: _pressDuration,
    reverseDuration: _releaseDuration,
  );

  late final Animation<double> _scale = _press.drive(
    Tween<double>(begin: 1, end: _pressedScale),
  );

  late final Animation<double> _opacity = _press.drive(
    Tween<double>(begin: 1, end: _pressedOpacity),
  );

  void _releaseAfterShowing() {
    _press.forward().then((_) {
      if (mounted) _press.reverse();
    });
  }

  @override
  void didUpdateWidget(CascaPressable oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.onTap == null) _press.value = 0;
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final enabled = widget.onTap != null;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: widget.onTap,
      onTapDown: enabled ? (_) => _press.forward() : null,
      onTapUp: enabled ? (_) => _releaseAfterShowing() : null,
      onTapCancel: enabled ? _press.reverse : null,
      child: ScaleTransition(
        scale: reduceMotion ? kAlwaysCompleteAnimation : _scale,
        child: FadeTransition(opacity: _opacity, child: widget.child),
      ),
    );
  }
}
