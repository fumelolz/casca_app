import 'package:material_ui/material_ui.dart';

const Color _backdropColor = Color(0x520F172A);
const Duration _transition = Duration(milliseconds: 250);
const double _edgeSwipeWidth = 20;
const double _flingVelocity = 300;
const double _openThreshold = 0.5;

class MobileDrawer extends StatefulWidget {
  const MobileDrawer({
    super.key,
    required this.open,
    required this.width,
    required this.onOpen,
    required this.onClose,
    required this.child,
  });

  final bool open;
  final double width;
  final VoidCallback onOpen;
  final VoidCallback onClose;
  final Widget child;

  @override
  State<MobileDrawer> createState() => _MobileDrawerState();
}

class _MobileDrawerState extends State<MobileDrawer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _progress = AnimationController(
    vsync: this,
    value: widget.open ? 1 : 0,
  );

  @override
  void didUpdateWidget(MobileDrawer oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.open != widget.open) _settle(widget.open);
  }

  @override
  void dispose() {
    _progress.dispose();
    super.dispose();
  }

  void _settle(bool open) {
    final target = open ? 1.0 : 0.0;
    if (MediaQuery.disableAnimationsOf(context)) {
      _progress.value = target;
      return;
    }
    _progress.animateTo(target, duration: _transition, curve: Curves.easeOut);
  }

  void _follow(DragUpdateDetails details) {
    _progress.value += details.delta.dx / widget.width;
  }

  void _release(DragEndDetails details) {
    final velocity = details.primaryVelocity ?? 0;
    final open = velocity.abs() > _flingVelocity
        ? velocity > 0
        : _progress.value > _openThreshold;
    _settle(open);
    if (open == widget.open) return;
    open ? widget.onOpen() : widget.onClose();
  }

  Widget _draggable({
    required Widget child,
    HitTestBehavior behavior = HitTestBehavior.translucent,
    VoidCallback? onTap,
  }) {
    return GestureDetector(
      behavior: behavior,
      onTap: onTap,
      onHorizontalDragUpdate: _follow,
      onHorizontalDragEnd: _release,
      onHorizontalDragCancel: () => _settle(widget.open),
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final open = widget.open;

    return AnimatedBuilder(
      animation: _progress,
      child: _draggable(child: widget.child),
      builder: (context, drawer) => Stack(
        children: [
          if (open || _progress.value > 0)
            Positioned.fill(
              key: const ValueKey('drawer-backdrop'),
              child: Semantics(
                button: true,
                label: 'Cerrar menú de navegación',
                excludeSemantics: true,
                child: _draggable(
                  behavior: HitTestBehavior.opaque,
                  onTap: widget.onClose,
                  child: FadeTransition(
                    opacity: _progress,
                    child: const ColoredBox(color: _backdropColor),
                  ),
                ),
              ),
            ),
          if (!open)
            Positioned(
              key: const ValueKey('drawer-edge'),
              top: 0,
              left: 0,
              bottom: 0,
              width: _edgeSwipeWidth,
              child: _draggable(child: const SizedBox.expand()),
            ),
          Positioned(
            key: const ValueKey('drawer-panel'),
            top: 0,
            bottom: 0,
            left: (_progress.value - 1) * widget.width,
            width: widget.width,
            child: ExcludeFocus(
              excluding: !open,
              child: ExcludeSemantics(
                excluding: !open,
                child: IgnorePointer(ignoring: !open, child: drawer),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
