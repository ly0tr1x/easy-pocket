/// Non-web stub for [TinyAsrBridge]. Android/iOS use native speech recognition.
class TinyAsrBridge {
  static bool isSupported() => false;

  static void start({
    required void Function(String state, String message, double progress) onStatus,
    required void Function(String text, bool isFinal) onTranscript,
    required void Function(double level) onLevel,
  }) {}

  static void stop() {}

  static void cancel() {}
}
