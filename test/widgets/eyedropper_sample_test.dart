import 'dart:typed_data';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gif_converter/widgets/video_edit_dialog.dart';

/// Build a raw RGBA buffer of [w]x[h] where each pixel colour comes from [rgb].
ByteData buildRgba(int w, int h, int Function(int x, int y) rgb) {
  final bytes = Uint8List(w * h * 4);
  for (var y = 0; y < h; y++) {
    for (var x = 0; x < w; x++) {
      final c = rgb(x, y);
      final i = (y * w + x) * 4;
      bytes[i] = (c >> 16) & 0xFF;
      bytes[i + 1] = (c >> 8) & 0xFF;
      bytes[i + 2] = c & 0xFF;
      bytes[i + 3] = 0xFF;
    }
  }
  return ByteData.view(bytes.buffer);
}

void main() {
  group('sampleFrameRgb', () {
    const display = Size(200, 100);

    test('uniform image returns that exact colour from anywhere', () {
      final data = buildRgba(16, 16, (x, y) => 0x3C8A55);
      expect(sampleFrameRgb(data, 16, 16, const Offset(0, 0), display),
          0x3C8A55);
      expect(sampleFrameRgb(data, 16, 16, const Offset(100, 50), display),
          0x3C8A55);
      expect(sampleFrameRgb(data, 16, 16, const Offset(200, 100), display),
          0x3C8A55);
    });

    test('maps display position to the correct image region', () {
      // Left half red, right half blue (wide enough that a radius-2 block at the
      // far edges stays inside one colour).
      final data =
          buildRgba(20, 10, (x, y) => x < 10 ? 0xFF0000 : 0x0000FF);
      // Far left of the display -> red region.
      expect(sampleFrameRgb(data, 20, 10, const Offset(2, 50), display),
          0xFF0000);
      // Far right of the display -> blue region.
      expect(sampleFrameRgb(data, 20, 10, const Offset(198, 50), display),
          0x0000FF);
    });

    test('clamps taps outside the display bounds', () {
      final data =
          buildRgba(20, 10, (x, y) => x < 10 ? 0xFF0000 : 0x0000FF);
      // Beyond the right/bottom edge still resolves to the last pixels (blue).
      expect(sampleFrameRgb(data, 20, 10, const Offset(9999, 9999), display),
          0x0000FF);
      // Negative maps to the first pixels (red).
      expect(sampleFrameRgb(data, 20, 10, const Offset(-50, -50), display),
          0xFF0000);
    });

    test('radius 0 samples a single exact pixel', () {
      // Per-pixel unique-ish colour based on x.
      final data = buildRgba(8, 1, (x, y) => (x * 0x101010) & 0xFFFFFF);
      // fx=1 -> cx=7 -> 7*0x101010 = 0x707070
      expect(
        sampleFrameRgb(data, 8, 1, const Offset(200, 0), display, radius: 0),
        0x707070,
      );
    });

    test('degenerate sizes are handled safely', () {
      final data = buildRgba(4, 4, (x, y) => 0x123456);
      // Zero image dimensions -> safe fallback.
      expect(sampleFrameRgb(data, 0, 0, const Offset(1, 1), display),
          0xFFFFFF);
      // Empty display -> samples the top-left pixel without dividing by zero.
      expect(sampleFrameRgb(data, 4, 4, const Offset(1, 1), Size.zero),
          0x123456);
    });
  });
}
