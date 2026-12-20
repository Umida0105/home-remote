import 'package:flutter_test/flutter_test.dart';
import 'package:home_remote/models/ac_state.dart';

void main() {
  test('temperature is limited to 16-30 °C', () {
    expect(AcState(temperature: 5).temperature, 16);
    expect(AcState(temperature: 40).temperature, 30);
    expect(AcState().copyWith(temperature: 31).temperature, 30);
  });

  test('copyWith changes only the given fields', () {
    final state = AcState(power: true, mode: AcMode.heat, temperature: 22);
    expect(state.copyWith(), state);
    expect(
      state.copyWith(swingVertical: true),
      AcState(
        power: true,
        mode: AcMode.heat,
        temperature: 22,
        swingVertical: true,
      ),
    );
  });
}
