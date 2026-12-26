import 'package:flutter_test/flutter_test.dart';
import 'package:heracles/screens/voice_settings_screen.dart';
import 'package:heracles/services/voice_service.dart';

void main() {
  test('voice help copy is Russian and retains privacy guidance', () {
    final cjk = RegExp(r'[\u3400-\u9fff]');
    expect(kVoiceHelpP1, contains('Потоковое распознавание'));
    expect(kVoiceHelpP2, contains('Распознавание целой записи'));
    expect(kVoiceHelpP3, contains('Записи никуда не отправляются'));
    for (final text in [kVoiceHelpP1, kVoiceHelpP2, kVoiceHelpP3]) {
      expect(cjk.hasMatch(text), isFalse, reason: text);
    }
  });

  test('streaming model diagnostics use Russian labels', () {
    const bundled = StreamingModelPaths(
      encoder: 'encoder.onnx',
      decoder: 'decoder.onnx',
      joiner: 'joiner.onnx',
      tokens: 'tokens.txt',
      bundled: true,
    );
    const optional = StreamingModelPaths(
      encoder: 'encoder.onnx',
      decoder: 'decoder.onnx',
      joiner: 'joiner.onnx',
      tokens: 'tokens.txt',
      bundled: false,
    );
    expect(bundled.label, 'Встроенная потоковая модель китайского языка (14M)');
    expect(kBundledExtractErrorMessage, 'Не удалось распаковать встроенную потоковую модель');
    expect(optional.label, 'Дополнительная потоковая модель китайского и английского языков');
  });
}
