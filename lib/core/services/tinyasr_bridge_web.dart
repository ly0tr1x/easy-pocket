import 'dart:js_interop';
import 'dart:js_interop_unsafe';

extension type _TinyAsrJs(JSObject _) implements JSObject {
  external bool isSupported();
  external void start(JSObject callbacks);
  external void stop();
  external void cancel();
}

@JS('EasyPocketTinyASR')
external _TinyAsrJs? get _tinyAsr;

/// Web JS-interop bridge to `window.EasyPocketTinyASR` (`web/tinyasr_bridge.js`).
class TinyAsrBridge {
  static bool isSupported() {
    final api = _tinyAsr;
    if (api == null) return false;
    try {
      return api.isSupported();
    } catch (_) {
      return false;
    }
  }

  static void start({
    required void Function(String state, String message, double progress) onStatus,
    required void Function(String text, bool isFinal) onTranscript,
    required void Function(double level) onLevel,
  }) {
    final api = _tinyAsr;
    if (api == null) {
      onStatus('error', 'Motor de voz local no disponible en este navegador.', 0);
      return;
    }
    final callbacks = JSObject();
    callbacks['onStatus'] = ((JSString state, JSString message, JSNumber progress) {
      onStatus(state.toDart, message.toDart, progress.toDartDouble);
    }).toJS;
    callbacks['onTranscript'] = ((JSString text, JSBoolean isFinal) {
      onTranscript(text.toDart, isFinal.toDart);
    }).toJS;
    callbacks['onLevel'] = ((JSNumber level) {
      onLevel(level.toDartDouble);
    }).toJS;
    api.start(callbacks);
  }

  static void stop() {
    try {
      _tinyAsr?.stop();
    } catch (_) {}
  }

  static void cancel() {
    try {
      _tinyAsr?.cancel();
    } catch (_) {}
  }
}
