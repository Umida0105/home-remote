import 'package:material_ui/material_ui.dart';

import '../services/haptics_service.dart';

const _radius = BorderRadius.all(Radius.circular(20));

/// Red of the power key, readable under white in both themes.
const powerKeyColor = Color(0xFFB3261E);

/// A surface that vibrates, shrinks and changes colour when it is pressed.
///
/// Without [onPressed] the key is shown faded.
class RemoteKeySurface extends StatefulWidget {
  const RemoteKeySurface({
    super.key,
    required this.label,
    required this.onPressed,
    required this.haptics,
    required this.child,
    this.background,
    this.foreground,
    this.shape,
  });

  /// Read aloud by screen readers instead of [child].
  final String label;
  final VoidCallback? onPressed;
  final HapticsService haptics;
  final Widget child;
  final Color? background;
  final Color? foreground;
  final ShapeBorder? shape;

  @override
  State<RemoteKeySurface> createState() => _RemoteKeySurfaceState();
}

class _RemoteKeySurfaceState extends State<RemoteKeySurface>
    with SingleTickerProviderStateMixin {
  late final AnimationController _press;

  @override
  void initState() {
    super.initState();
    _press = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 200),
    );
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _onHighlight(bool pressed) {
    if (pressed) {
      _press.value = 1;
    } else {
      _press.reverse();
    }
  }

  void _onTap() {
    widget.haptics.tap();
    _press.reverse(from: 1);
    widget.onPressed!();
  }

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).colorScheme;
    final background = widget.background ?? colors.surfaceContainerHighest;
    final foreground = widget.foreground ?? colors.onSurface;
    final onTap = widget.onPressed == null ? null : _onTap;
    return Semantics(
      container: true,
      excludeSemantics: true,
      button: true,
      enabled: onTap != null,
      label: widget.label,
      onTap: onTap,
      child: Opacity(
        opacity: onTap == null ? 0.3 : 1,
        child: AnimatedBuilder(
          animation: _press,
          builder: (_, child) => Transform.scale(
            scale: 1 - 0.06 * _press.value,
            child: Material(
              color: Color.lerp(background, foreground, 0.3 * _press.value),
              shape:
                  widget.shape ??
                  RoundedRectangleBorder(
                    borderRadius: _radius,
                    side: BorderSide(color: colors.outline, width: 1.5),
                  ),
              clipBehavior: Clip.antiAlias,
              child: child,
            ),
          ),
          child: InkWell(
            onTap: onTap,
            onHighlightChanged: _onHighlight,
            child: IconTheme.merge(
              data: IconThemeData(color: foreground),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: foreground),
                child: widget.child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A key with an icon, a text or both. The text shrinks rather than overflows.
class RemoteButton extends StatelessWidget {
  const RemoteButton({
    super.key,
    required this.label,
    required this.onPressed,
    required this.haptics,
    this.icon,
    this.value,
    this.iconOnly = false,
    this.fontSize = 18,
    this.iconSize = 30,
    this.background,
    this.foreground,
    this.shape,
  }) : assert(!iconOnly || icon != null);

  final String label;
  final VoidCallback? onPressed;
  final HapticsService haptics;
  final IconData? icon;

  /// The current setting, shown below [label].
  final String? value;
  final bool iconOnly;
  final double fontSize;
  final double iconSize;
  final Color? background;
  final Color? foreground;
  final ShapeBorder? shape;

  /// Breaks a long [text] into two lines of similar length.
  static String _twoLines(String text) {
    if (text.length <= 12) return text;
    final middle = text.length / 2;
    int? best;
    for (var i = text.indexOf(' '); i >= 0; i = text.indexOf(' ', i + 1)) {
      if (best == null || (i - middle).abs() < (best - middle).abs()) best = i;
    }
    return best == null ? text : text.replaceRange(best, best + 1, '\n');
  }

  @override
  Widget build(BuildContext context) {
    final style = TextStyle(
      fontSize: fontSize,
      height: 1.15,
      fontWeight: FontWeight.w700,
    );
    return RemoteKeySurface(
      label: value == null ? label : '$label: $value',
      onPressed: onPressed,
      haptics: haptics,
      background: background,
      foreground: foreground,
      shape: shape,
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Center(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (icon != null) Icon(icon, size: iconSize),
                if (!iconOnly)
                  Text(
                    _twoLines(label),
                    textAlign: TextAlign.center,
                    style: style,
                  ),
                if (value != null)
                  Text(
                    value!,
                    style: style.copyWith(fontWeight: FontWeight.w500),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Limits the width of a remote on large screens and lets it scroll.
class RemoteBody extends StatelessWidget {
  const RemoteBody({super.key, required this.children});

  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 460),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              spacing: 16,
              children: children,
            ),
          ),
        ),
      ),
    );
  }
}
