import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mathworld_mobile/services/celebration_sound.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('mathsuper/celebration');
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  test('Sound opt-out sends no platform event; success and Premium are distinct', () async {
    final events = <MethodCall>[];
    messenger.setMockMethodCallHandler(channel, (call) async {
      events.add(call);
      return null;
    });
    await CelebrationSound.play(enabled: false, premium: true);
    expect(events, isEmpty);
    await CelebrationSound.play(enabled: true);
    await CelebrationSound.play(enabled: true, premium: true);
    expect(events.map((e) => e.method), ['play', 'play']);
    expect(events.map((e) => e.arguments), [{'premium': false}, {'premium': true}]);
  });

  test('Platform feedback failure does not interrupt student flow', () async {
    messenger.setMockMethodCallHandler(channel, (_) async {
      throw PlatformException(code: 'audio_unavailable');
    });
    await CelebrationSound.play(enabled: true);
    messenger.setMockMethodCallHandler(channel, null);
    await CelebrationSound.play(enabled: true);
  });
}
