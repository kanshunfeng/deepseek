import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:voice_player/main.dart';

void main() {
  const channel = MethodChannel('voice_player/audio');
  final calls = <String>[];

  setUp(() {
    calls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (call) async {
      calls.add(call.method);
      return null;
    });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  testWidgets('打开自动播放，中间按钮切换暂停/继续',
      (WidgetTester tester) async {
    await tester.pumpWidget(const VoicePlayerApp());
    await tester.pump();

    expect(calls, ['play']);
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
    expect(find.text('正在播放'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.pause_rounded));
    await tester.pumpAndSettle();
    expect(calls, ['play', 'pause']);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);
    expect(find.text('已暂停'), findsOneWidget);

    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump(const Duration(milliseconds: 250));
    expect(calls, ['play', 'pause', 'resume']);
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
  });

  testWidgets('播放完毕后按钮变为重播，点击重新播放',
      (WidgetTester tester) async {
    await tester.pumpWidget(const VoicePlayerApp());
    await tester.pump();

    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      channel.name,
      const StandardMethodCodec()
          .encodeMethodCall(const MethodCall('onCompleted')),
      (_) {},
    );
    await tester.pumpAndSettle();

    expect(find.text('播放完毕'), findsOneWidget);
    expect(find.byIcon(Icons.play_arrow_rounded), findsOneWidget);

    await tester.tap(find.byIcon(Icons.play_arrow_rounded));
    await tester.pump(const Duration(milliseconds: 250));
    expect(calls, ['play', 'play']);
    expect(find.byIcon(Icons.pause_rounded), findsOneWidget);
  });
}
