import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import '../l10n/generated/app_localizations.dart';
import '../services/haptics_service.dart';
import 'remote_button.dart';

/// Four direction keys around an OK key. Keys without a callback are faded.
class DirectionRing extends StatelessWidget {
  const DirectionRing({
    super.key,
    required this.size,
    required this.haptics,
    this.onUp,
    this.onDown,
    this.onLeft,
    this.onRight,
    this.onOk,
  });

  final double size;
  final HapticsService haptics;
  final VoidCallback? onUp;
  final VoidCallback? onDown;
  final VoidCallback? onLeft;
  final VoidCallback? onRight;
  final VoidCallback? onOk;

  /// Diameter of the OK key relative to the ring.
  static const _okSize = 0.42;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colors = Theme.of(context).colorScheme;
    final thickness = size * (1 - _okSize) / 2;

    Widget arrow(
      String label,
      IconData icon,
      Alignment side,
      VoidCallback? onPressed,
    ) => Positioned.fill(
      child: ClipPath(
        clipper: _ArrowClipper(side),
        child: RemoteKeySurface(
          label: label,
          haptics: haptics,
          onPressed: onPressed,
          shape: CircleBorder(
            side: BorderSide(color: colors.outline, width: 1.5),
          ),
          child: Align(
            alignment: side,
            child: SizedBox.square(
              dimension: thickness,
              child: Icon(icon, size: thickness * 0.75),
            ),
          ),
        ),
      ),
    );

    return SizedBox.square(
      dimension: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          arrow(l10n.up, Icons.keyboard_arrow_up, Alignment.topCenter, onUp),
          arrow(
            l10n.down,
            Icons.keyboard_arrow_down,
            Alignment.bottomCenter,
            onDown,
          ),
          arrow(
            l10n.left,
            Icons.keyboard_arrow_left,
            Alignment.centerLeft,
            onLeft,
          ),
          arrow(
            l10n.right,
            Icons.keyboard_arrow_right,
            Alignment.centerRight,
            onRight,
          ),
          SizedBox.square(
            dimension: size * _okSize - 8,
            child: RemoteButton(
              label: l10n.ok,
              fontSize: 24,
              haptics: haptics,
              onPressed: onOk,
              background: colors.primary,
              foreground: colors.onPrimary,
              shape: const CircleBorder(),
            ),
          ),
        ],
      ),
    );
  }
}

/// Cuts a quarter of a ring, so that each arrow only reacts to its own part.
class _ArrowClipper extends CustomClipper<Path> {
  const _ArrowClipper(this.side);

  final Alignment side;

  @override
  Path getClip(Size size) {
    const gap = 0.03;
    final outer = Offset.zero & size;
    final inner = Rect.fromCircle(
      center: outer.center,
      radius: size.width / 2 * DirectionRing._okSize,
    );
    final start = math.atan2(side.y, side.x) - math.pi / 4;
    const sweep = math.pi / 2;
    return Path()
      ..arcTo(outer, start + gap, sweep - 2 * gap, true)
      ..arcTo(inner, start + sweep - 2 * gap, 4 * gap - sweep, false)
      ..close();
  }

  /// Keeps the areas of the arrows apart for screen readers.
  @override
  Rect getApproximateClipRect(Size size) => getClip(size).getBounds();

  @override
  bool shouldReclip(_ArrowClipper oldClipper) => oldClipper.side != side;
}
