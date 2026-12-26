import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heracles/models/settings.dart';
import 'package:heracles/screens/group_chat_screen.dart';
import 'package:heracles/services/group_chat_store.dart';
import 'package:heracles/services/settings_controller.dart';
import 'package:heracles/theme/app_theme.dart';
import 'package:heracles_backend/heracles_backend.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/secure_storage_mock.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    installSecureStorageMock();
    SharedPreferences.setMockInitialValues(<String, Object>{});
  });

  test('GroupChatStore keeps multiple rooms and messages completely isolated', () async {
    const roomA = GroupRoom(
      id: 'room-a',
      title: '架构评审',
      updatedAtMs: 100,
    );
    const roomB = GroupRoom(
      id: 'room-b',
      title: '狼人杀局',
      updatedAtMs: 200,
    );
    await GroupChatStore.saveRoom(roomA);
    await GroupChatStore.saveRoom(roomB);

    await GroupChatStore.appendMessage(
      'room-a',
      const GroupMessage(
        id: 'm1',
        ts: 1,
        round: 1,
        senderKind: GroupSenderKind.god,
        senderId: 'god',
        senderName: 'God',
        content: '只在房间 A 的消息',
      ),
    );

    final rooms = await GroupChatStore.listRooms();
    expect(rooms.map((r) => r.id).toList(), ['room-b', 'room-a']);

    final msgsA = await GroupChatStore.loadMessages('room-a');
    final msgsB = await GroupChatStore.loadMessages('room-b');
    expect(msgsA.length, 1);
    expect(msgsA.single.content, '只在房间 A 的消息');
    expect(msgsB, isEmpty);

    await GroupChatStore.deleteRoom('room-a');
    final afterDelete = await GroupChatStore.listRooms();
    expect(afterDelete.map((r) => r.id).toList(), ['room-b']);
    expect(await GroupChatStore.loadMessages('room-a'), isEmpty);
  });

  test('listConfiguredModels returns only real models from configured providers', () {
    const settings = AppSettings(
      providers: [
        ModelProviderConfig(
          id: 'p1',
          name: 'DeepSeek',
          baseUrl: 'https://api.deepseek.com/v1',
          apiKey: 'sk-1',
          model: 'deepseek-chat',
          modelCatalog: ['deepseek-chat', 'deepseek-reasoner'],
        ),
        ModelProviderConfig(
          id: 'p2',
          name: 'Unconfigured',
          baseUrl: 'https://example.com/v1',
          apiKey: '',
          model: 'should-not-appear',
        ),
      ],
    );
    final models = GroupChatStore.listConfiguredModels(settings);
    expect(models.map((m) => m.modelId).toList(), [
      'deepseek-chat',
      'deepseek-reasoner',
    ]);
  });

  testWidgets('GroupChatScreen runs multi-round discussion displaying member and real modelId', (
    tester,
  ) async {
    const room = GroupRoom(
      id: 'room-arena',
      title: '模型擂台',
      godRules: '每人简短表达观点',
      defaultRounds: 2,
      members: [
        GroupMember(
          id: 'm1',
          name: '小李',
          providerId: 'p1',
          modelId: 'deepseek-chat',
          enabled: true,
        ),
        GroupMember(
          id: 'm2',
          name: '小王',
          providerId: 'p2',
          modelId: 'gpt-4o',
          enabled: true,
        ),
      ],
      updatedAtMs: 1000,
    );
    await GroupChatStore.saveRoom(room);

    final settingsCtrl = await SettingsController.load();

    await tester.pumpWidget(
      HueScope(
        hue: Hue.lightHue,
        child: MaterialApp(
          theme: buildHeraclesTheme(dark: false),
          home: GroupChatScreen(
            settingsController: settingsCtrl,
            modelInvokerForTest: ({
              required GroupMember member,
              required String systemPrompt,
              required List<GroupTurnPromptMessage> messages,
              required GroupCancelToken cancelToken,
            }) async* {
              yield '${member.name}使用${member.modelId}发言';
            },
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('模型擂台（2）'), findsOneWidget);
    expect(find.text('Макс. кругов · 2 раунда'), findsOneWidget);
    expect(find.byKey(const Key('group-more-btn')), findsOneWidget);

    await tester.enterText(find.byKey(const Key('group-god-input')), '开始辩论');
    await tester.pump();
    await tester.tap(find.byKey(const Key('group-send-btn')));
    await tester.pumpAndSettle();

    final persistedMessages = await GroupChatStore.loadMessages(room.id);
    expect(persistedMessages.map((message) => message.content), contains('开始辩论'));
    expect(
      persistedMessages.where((message) => message.content.contains('小李使用deepseek-chat发言')),
      hasLength(2),
    );
    expect(
      persistedMessages.where((message) => message.content.contains('小王使用gpt-4o发言')),
      hasLength(2),
    );

    final messageList = find.byType(ListView).first;
    await tester.scrollUntilVisible(
      find.text('开始辩论'),
      240,
      scrollable: messageList,
    );
    expect(find.text('开始辩论'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('小李使用deepseek-chat发言'),
      240,
      scrollable: messageList,
    );
    expect(find.text('小李 · deepseek-chat'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('小王使用gpt-4o发言'),
      240,
      scrollable: messageList,
    );
    expect(find.text('小王 · gpt-4o'), findsOneWidget);

    // 长按成员头像直接 @角色
    await tester.ensureVisible(find.byKey(const ValueKey<String>('group-avatar-m1')).first);
    await tester.pumpAndSettle();
    await tester.longPress(find.byKey(const ValueKey<String>('group-avatar-m1')).first);
    await tester.pump();
    final inputField = tester.widget<TextField>(find.byKey(const Key('group-god-input')));
    expect(inputField.controller?.text, '@小李 ');

    // 点右上角三个点进入群聊信息页，关闭「显示群成员昵称」HSwitch
    await tester.tap(find.byKey(const Key('group-more-btn')));
    await tester.pumpAndSettle();
    expect(find.text('Информация о групповом чате（2）'), findsOneWidget);
    expect(find.text('Показывать псевдонимы участников'), findsOneWidget);
    await tester.tap(find.byKey(const Key('group-show-names-switch')));
    await tester.pumpAndSettle();
    Navigator.of(tester.element(find.text('群聊信息（2）'))).pop();
    await tester.pumpAndSettle();
    expect(find.text('小李 · deepseek-chat'), findsNothing);
  });
}
