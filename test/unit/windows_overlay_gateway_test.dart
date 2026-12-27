import 'package:echo/domain/interfaces/overlay_gateway.dart';
import 'package:echo/domain/models/permission_status.dart';
import 'package:echo/platform/windows/windows_overlay_gateway.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const channel = MethodChannel('echo/windows_overlay_test');
  late List<MethodCall> calls;
  late WindowsOverlayGateway gateway;

  setUp(() {
    calls = <MethodCall>[];
    gateway = const WindowsOverlayGateway(channel: channel);
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
          calls.add(call);
          return call.method == 'showOverlay' ? true : true;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('bridges topmost overlay and tray notification calls', () async {
    expect(
      await gateway.getOverlayPermissionStatus(),
      PermissionStatus.notRequired,
    );
    expect(
      await gateway.getNotificationPermissionStatus(),
      PermissionStatus.notRequired,
    );

    const payload = OverlayPayload(
      state: 'ringing',
      voiceName: 'Shubh',
      task: 'Finish Flutter docs',
      activityLabel: 'Discord',
      message: 'Quick check-in.',
      requiredCloseTaps: 3,
    );
    expect(await gateway.showOverlay(payload), isTrue);
    expect(calls.last.method, 'showOverlay');
    expect((calls.last.arguments as Map)['requiredCloseTaps'], 3);

    await gateway.showPromptNotification(
      title: 'Echo check-in',
      body: 'Explain why you switched.',
    );
    expect(calls.last.method, 'showNotification');

    await gateway.cancelPromptNotification();
    expect(calls.last.method, 'cancelNotification');

    await gateway.dismissOverlay();
    expect(calls.last.method, 'dismissOverlay');
  });
}
