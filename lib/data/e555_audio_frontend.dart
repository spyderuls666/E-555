import 'dart:math' as math;
import 'dart:typed_data';

/// Local energy-based speech gate and bounded input gain. No cloud or model.
/// This is a heuristic (not a neural VAD). It cannot repair clipped input.
class E555AudioFrame {
  E555AudioFrame(this.samples, this.rms, this.peak, this.clipped, this.voiced, this.gain);
  final Float32List samples;
  final double rms, peak, gain;
  final int clipped;
  final bool voiced;
}

class E555AudioFrontend {
  double _noise = 0.0012;
  double _gain = 1.0;
  E555AudioFrame process(Float32List raw) {
    double energy = 0, peak = 0;
    int clipped = 0;
    for (final x in raw) {
      energy += x * x;
      peak = math.max(peak, x.abs());
      if (x.abs() >= 0.999) clipped++;
    }
    final rms = raw.isEmpty ? 0.0 : math.sqrt(energy / raw.length);
    final threshold = (_noise * 3.0).clamp(0.0020, 0.028).toDouble();
    final voiced = rms >= threshold && peak >= threshold * 1.4;
    if (!voiced) _noise = (_noise * 0.96 + rms * 0.04).clamp(0.0005, 0.009).toDouble();
    // Amplify quiet voiced frames, not silence; smoothly reduce gain for
    // loud input and immediately cap each frame below full scale.
    final target = voiced ? (0.055 / math.max(rms, 0.0001)).clamp(0.35, 8.0).toDouble() : 1.0;
    _gain += (target - _gain) * (target < _gain ? 0.60 : 0.22);
    final applied = math.min(voiced ? _gain : 1.0, 0.92 / math.max(peak, 0.0001));
    final output = Float32List(raw.length);
    for (var i = 0; i < raw.length; i++) { output[i] = raw[i] * applied; }
    return E555AudioFrame(output, rms, peak, clipped, voiced, applied);
  }
}
