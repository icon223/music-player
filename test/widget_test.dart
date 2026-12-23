import 'package:flutter_test/flutter_test.dart';
import 'package:mobile_music_dj/utils/equalizer.dart';

void main() {
  test('flat equalizer has five zeroed bands', () {
    final equalizer = EqualizerSettings.flat();
    expect(equalizer.bands, [0.0, 0.0, 0.0, 0.0, 0.0]);
  });
}
