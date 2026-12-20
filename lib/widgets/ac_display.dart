import 'package:material_ui/material_ui.dart';

import '../models/ac_state.dart';
import 'ac_state_ui.dart';

const _ink = Color(0xFF14200F);

/// The small screen of an air conditioner remote.
class AcDisplay extends StatelessWidget {
  const AcDisplay({super.key, required this.state});

  final AcState state;

  String get _description => [
    state.power ? 'Klima açık' : 'Klima kapalı',
    '${state.temperature} derece',
    state.mode.label,
    'Fan hızı ${state.fanSpeed.label}',
    if (state.swingVertical) 'Yukarı aşağı üfleme açık',
    if (state.swingHorizontal) 'Sağa sola üfleme açık',
  ].join(', ');

  @override
  Widget build(BuildContext context) {
    const style = TextStyle(
      color: _ink,
      fontSize: 20,
      fontWeight: FontWeight.w700,
    );
    return Semantics(
      container: true,
      liveRegion: true,
      excludeSemantics: true,
      label: _description,
      child: Container(
        height: 200,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        decoration: BoxDecoration(
          color: const Color(0xFFC5D6B0),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: const Color(0xFF3A4039), width: 5),
        ),
        child: AnimatedOpacity(
          duration: const Duration(milliseconds: 150),
          opacity: state.power ? 1 : 0.65,
          child: Column(
            children: [
              _Line(
                left: [
                  Icon(state.mode.icon, color: _ink, size: 30),
                  const SizedBox(width: 8),
                  Text(state.mode.label, style: style),
                ],
                right: [Text(state.power ? 'Açık' : 'Kapalı', style: style)],
              ),
              Expanded(
                child: FittedBox(
                  child: Text(
                    '${state.temperature}°C',
                    style: style.copyWith(
                      fontSize: 88,
                      height: 1.1,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ),
              _Line(
                left: [
                  const Icon(Icons.air, color: _ink, size: 26),
                  const SizedBox(width: 6),
                  if (state.fanSpeed != AcFanSpeed.auto) ...[
                    _FanBars(level: state.fanSpeed.index),
                    const SizedBox(width: 8),
                  ],
                  Text(state.fanSpeed.label, style: style),
                ],
                right: [
                  _SwingArrow(Icons.swap_vert, active: state.swingVertical),
                  const SizedBox(width: 8),
                  _SwingArrow(Icons.swap_horiz, active: state.swingHorizontal),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Line extends StatelessWidget {
  const _Line({required this.left, required this.right});

  final List<Widget> left;
  final List<Widget> right;

  @override
  Widget build(BuildContext context) {
    Widget side(List<Widget> children, Alignment alignment) => Expanded(
      child: FittedBox(
        fit: BoxFit.scaleDown,
        alignment: alignment,
        child: Row(children: children),
      ),
    );
    return SizedBox(
      height: 34,
      child: Row(
        children: [
          side(left, Alignment.centerLeft),
          side(right, Alignment.centerRight),
        ],
      ),
    );
  }
}

class _FanBars extends StatelessWidget {
  const _FanBars({required this.level});

  /// From 1 to 3.
  final int level;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      spacing: 4,
      children: [
        for (var bar = 1; bar <= 3; bar++)
          Container(
            width: 8,
            height: 4 + 6.0 * bar,
            color: _ink.withValues(alpha: bar <= level ? 1 : 0.15),
          ),
      ],
    );
  }
}

class _SwingArrow extends StatelessWidget {
  const _SwingArrow(this.icon, {required this.active});

  final IconData icon;
  final bool active;

  @override
  Widget build(BuildContext context) =>
      Icon(icon, size: 32, color: _ink.withValues(alpha: active ? 1 : 0.15));
}
