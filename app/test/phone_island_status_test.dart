import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:heracles/services/agent_bridge.dart';
import 'package:heracles/services/device_capabilities.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('initial phone island fallback is fully Russian and has three status lines', () {
    expect(phoneIslandInitialText.split('\\n'), <String>[
      'Ожидание… подготовка задачи',
      'Готово: задача запущена',
      'Далее: ожидание решения модели',
    ]);
  });

  test('手机操作事件映射为等待中、处理中、已完成', () {
    expect(
      phoneIslandTextForEvent(
        AgentEvent(type: AgentEvent.kToolStarted, ts: 0, tool: 'ask_user'),
      ),
      'Ожидание: требуется ваше подтверждение',
    );
    expect(
      phoneIslandTextForEvent(
        AgentEvent(
          type: AgentEvent.kToolStarted,
          ts: 0,
          tool: 'phone_ui',
          args: const {'action': 'observe'},
        ),
      ),
      'Выполняется: просмотр экрана телефона',
    );
    expect(
      phoneIslandTextForEvent(
        AgentEvent(
          type: AgentEvent.kToolFinished,
          ts: 0,
          tool: 'phone_ui',
          ok: true,
        ),
      ),
      'Готово: действие на телефоне выполнено',
    );
  });

  test('approval notifications use Russian guidance and preserve the supplied prompt', () {
    final ask = AgentEvent(
      type: AgentEvent.kAskUser,
      ts: 0,
      questions: const [
        {'question': 'Какой вариант выбрать?', 'options': ['A', 'B']},
      ],
    );
    expect(approvalNotificationTitle(ask), 'Модель ждёт вашего ответа');
    expect(
      approvalNotificationBody(ask),
      'Какой вариант выбрать?\nНажмите, чтобы вернуться в Heracles и ответить.',
    );

    final approval = AgentEvent(
      type: AgentEvent.kApprovalRequired,
      ts: 0,
      reason: 'Требуется доступ к файлу',
    );
    expect(approvalNotificationTitle(approval), 'Модель ждёт подтверждения');
    expect(
      approvalNotificationBody(approval),
      'Требуется доступ к файлу\nНажмите, чтобы вернуться в Heracles и подтвердить или отклонить действие.',
    );
  });

  test('小岛不复述用户输入正文', () {
    final text = phoneIslandTextForEvent(
      AgentEvent(
        type: AgentEvent.kToolStarted,
        ts: 0,
        tool: 'phone_ui',
        args: const {'action': 'type', 'text': '我的密码是 123456'},
      ),
    );
    expect(text, 'Выполняется: ввод текста');
    expect(text, isNot(contains('123456')));
  });

  test('计划活跃步优先显示具体步骤', () {
    final text = phoneIslandTextForEvent(
      AgentEvent(
        type: AgentEvent.kPlanUpdated,
        ts: 0,
        planStepsDetailed: const [
          {'id': '1', 'title': '打开学习通', 'status': 'done'},
          {'id': '2', 'title': '进入作业页', 'status': 'active'},
        ],
      ),
    );
    expect(text, 'Выполняется: 进入作业页');
  });

  test('★ Прогресс острова: при отправке сообщения в QQ показываются выполненные действия, текущий и следующий шаг', () async {
    // 用户原话：「小岛的信息要完整，比如发送QQ消息，小岛上会显示已完成什么什么，
    // 接下来要干什么什么，要点击哪里等等。」
    final n = IslandNarrator();
    n.feed(
      AgentEvent(
        type: AgentEvent.kToolStarted,
        ts: 0,
        tool: 'phone_ui',
        args: const {'action': 'launch_app', 'target': 'QQ'},
      ),
    );
    n.feed(
      AgentEvent(
        type: AgentEvent.kToolFinished,
        ts: 0,
        tool: 'phone_ui',
        ok: true,
      ),
    );
    n.feed(
      AgentEvent(
        type: AgentEvent.kToolStarted,
        ts: 0,
        tool: 'phone_ui',
        args: const {'action': 'tap', 'text': '发送'},
      ),
    );
    final text = n.render();

    expect(text, contains('Выполняется: Нажать «发送»'), reason: 'Нужно указать текущий шаг');
    expect(text, contains('Готово: Открыть «QQ»'), reason: 'Нужно указать выполненные действия');
    expect(text, contains('Далее: Нажать «发送»'), reason: 'Нужно указать, куда нажать');
    expect(text.split('\n'), hasLength(3), reason: 'Три строки: текущий шаг / выполнено / далее');
  });

  test('★ 小岛进度不回显输入正文（隐私红线）', () async {
    final n = IslandNarrator();
    n.feed(
      AgentEvent(
        type: AgentEvent.kToolStarted,
        ts: 0,
        tool: 'phone_ui',
        args: const {'action': 'type', 'text': '我的密码是 123456'},
      ),
    );
    final text = n.render();
    expect(text, contains('Ввести текст'));
    expect(text, isNot(contains('123456')), reason: '输入内容绝不上岛');
    expect(text, isNot(contains('密码')));
  });

  test('★ 等待用户确认时小岛首行进入等待态（颜色/文案都靠它）', () async {
    final n = IslandNarrator();
    n.feed(
      AgentEvent(
        type: AgentEvent.kApprovalRequired,
        ts: 0,
        callId: 'c1',
        tool: 'phone_ui',
        reason: '操作你手机的真实界面',
      ),
    );
    expect(n.render().split('\n').first, startsWith('Ожидание: '));
  });

  test('★ 观察/等待不占「已完成」历史，动作做完后「下一步」不残留', () async {
    final n = IslandNarrator();
    // launch_app 完成 ⇒ 进历史
    n.feed(AgentEvent(type: AgentEvent.kToolStarted, ts: 0, tool: 'phone_ui',
        args: const {'action': 'launch_app', 'target': '计算器'}));
    n.feed(AgentEvent(type: AgentEvent.kToolFinished, ts: 0, tool: 'phone_ui', ok: true));
    // observe 完成 ⇒ 不该进历史
    n.feed(AgentEvent(type: AgentEvent.kToolStarted, ts: 0, tool: 'phone_ui',
        args: const {'action': 'observe'}));
    n.feed(AgentEvent(type: AgentEvent.kToolFinished, ts: 0, tool: 'phone_ui', ok: true));
    // tap 完成 ⇒ 进历史，且"下一步"被清掉
    n.feed(AgentEvent(type: AgentEvent.kToolStarted, ts: 0, tool: 'phone_ui',
        args: const {'action': 'tap', 'id': 'digit_7'}));
    n.feed(AgentEvent(type: AgentEvent.kToolFinished, ts: 0, tool: 'phone_ui', ok: true));

    final text = n.render();
    expect(text, contains('Готово: Открыть «计算器» → Нажать digit_7'));
    expect(text, isNot(contains('Просмотр текущего экрана')), reason: '观察不是成果，别占历史');
    expect(text, isNot(contains('Далее: Нажать digit_7')), reason: '做完了还挂着"下一步"是误导');
  });

  test('★ 按节点 id 点击时也要说出点哪里（真机账本实证的调用形状）', () async {
    // 真机账本里模型的调用是 {"action":"tap","id":"btn_equal_s"}——
    // 旧实现只认 text，于是岛上只显示"点击目标"，用户要的"点哪里"落空。
    final n = IslandNarrator();
    n.feed(
      AgentEvent(
        type: AgentEvent.kToolStarted,
        ts: 0,
        tool: 'phone_ui',
        args: const {'action': 'tap', 'id': 'com.miui.calculator:id/btn_equal_s'},
      ),
    );
    final text = n.render();
    expect(text, contains('btn_equal_s'), reason: '要说清点的是哪个节点');
    expect(text, isNot(contains('Нажать целевой элемент')), reason: '不能退化成模糊文案');
  });

  test('★ 失败时必须保留具体动作，并给出调整方向（不许直接停）', () async {
    final n = IslandNarrator();
    n.feed(AgentEvent(type: AgentEvent.kToolStarted, ts: 0, tool: 'phone_ui',
        args: const {'action': 'tap', 'id': 'btn_send'}));
    n.feed(AgentEvent(type: AgentEvent.kToolFinished, ts: 0, tool: 'phone_ui', ok: false));
    final text = n.render();
    expect(text, startsWith('Ошибка: '), reason: '失败要用红字状态词（原生侧按词着色）');
    expect(text, contains('Нажать btn_send'), reason: '失败也要说清是哪一步失败了');
    expect(text, contains('Далее: '), reason: '失败后必须给调整方向，不能只报错');
    expect(text, isNot(contains('Готово: Нажать btn_send')), reason: '失败的动作不能进"已完成"');
  });

  test('★ 计划变更时报「更新任务」，且带新目标', () async {
    final n = IslandNarrator();
    n.feed(AgentEvent(
      type: AgentEvent.kPlanUpdated,
      ts: 0,
      planStepsDetailed: const [
        {'id': '1', 'title': '搜索「后来你」', 'status': 'active'},
      ],
    ));
    final text = n.render();
    expect(text, startsWith('План обновлён: '), reason: '用户要求"更新任务"这一状态也上岛');
    expect(text, contains('搜索「后来你」'));
  });

  test('★ 内部步骤标题（本轮输出）不当「下一步」展示', () async {
    // 真机截图里出现过「下一步：本轮输出」—— 那是模型的轮次标签，对用户没意义。
    final n = IslandNarrator();
    n.feed(AgentEvent(type: AgentEvent.kStepStarted, ts: 0, title: '本轮输出'));
    final text = n.render();
    expect(text, isNot(contains('本轮输出')));
    expect(text, contains('Далее: ожидание решения модели'));
  });

  test('Native 的 islandAction 会进入 Dart 广播流', () async {
    AgentBridge();
    final received = AgentBridge.islandActions.first.timeout(
      const Duration(seconds: 1),
    );
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          'heracles/command',
          const StandardMethodCodec().encodeMethodCall(
            const MethodCall('islandAction', <String, Object?>{
              'action': 'exit',
              'sessionId': 's1',
              'workspacePath': '/tmp/ws',
            }),
          ),
          (_) {},
        );
    await Future<void>.delayed(Duration.zero);
    expect(await received, <String, String>{
      'action': 'exit',
      'sessionId': 's1',
      'workspacePath': '/tmp/ws',
    });
  });

  test('★ 小岛决策 gateDecision 必须带 gateId/value 进广播流（2026-11-24 回归）', () async {
    AgentBridge();
    // 真机 bug：Dart 侧白名单只放行 takeover/resume/exit ⇒ 用户在小岛上点了
    // 「允许/拒绝/选项」，Dart 永远收不到决策（点了没反应、账本无 answers）。
    final received = AgentBridge.islandActions
        .firstWhere((p) => p['action'] == 'gatedecision')
        .timeout(const Duration(seconds: 1));
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
          'heracles/command',
          const StandardMethodCodec().encodeMethodCall(
            const MethodCall('islandAction', <String, Object?>{
              'action': 'gateDecision',
              'gateId': 'q1',
              'value': 'busy',
              'sessionId': 's1',
              'workspacePath': '/tmp/ws',
            }),
          ),
          (_) {},
        );
    final payload = await received;
    expect(payload['gateId'], 'q1', reason: 'gateId 被丢弃 ⇒ 路由不到 replyAsk');
    expect(payload['value'], 'busy', reason: 'value 被丢弃 ⇒ 用户的选择丢失');
    expect(payload['sessionId'], 's1');
  });

  test('★ 审批事件镜像到小岛：卡上带 callId 与三个决策按钮', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('heracles/device'), (
          call,
        ) async {
          calls.add(call);
          return <String, Object?>{'ok': true};
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('heracles/device'), null);
    });

    await mirrorGateToIsland(
      AgentEvent(
        type: AgentEvent.kApprovalRequired,
        ts: 0,
        callId: 'call-1',
        tool: 'phone_ui',
        reason: '操作你手机的真实界面',
      ),
      DevicePhoneAutomationCapability(),
    );

    final gate = calls.firstWhere((c) => c.method == 'phone.island.gate');
    expect(gate.arguments['kind'], 'approval');
    expect(gate.arguments['gateId'], 'call-1');
    expect(gate.arguments['title'], '操作你手机的真实界面');
    final options = (gate.arguments['options'] as List).cast<Map>();
    expect(
      options.map((o) => o['value']),
      ['task', 'once', 'always', 'deny'],
      reason: '岛上确认卡必须提供「本轮允许」（对齐 dsh-go 的 ALLOW_APP_FOR_TASK）',
    );
  });

  test('★ 单题提问镜像到小岛：选项直答；多题不上岛（回 App 答）', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('heracles/device'), (
          call,
        ) async {
          calls.add(call);
          return <String, Object?>{'ok': true};
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('heracles/device'), null);
    });
    final island = DevicePhoneAutomationCapability();

    await mirrorGateToIsland(
      AgentEvent(
        type: AgentEvent.kAskUser,
        ts: 0,
        questions: const [
          {
            'id': 'q1',
            'question': '确认发送吗？',
            'multi': false,
            'options': [
              {'label': '确认发送', 'description': ''},
              {'label': '取消', 'description': ''},
            ],
          },
        ],
      ),
      island,
    );
    final gate = calls.lastWhere((c) => c.method == 'phone.island.gate');
    expect(gate.arguments['kind'], 'ask');
    expect(gate.arguments['gateId'], 'q1');
    expect(
      (gate.arguments['options'] as List).map((o) => o['value']),
      ['确认发送', '取消'],
    );

    calls.clear();
    await mirrorGateToIsland(
      AgentEvent(
        type: AgentEvent.kAskUser,
        ts: 0,
        questions: const [
          {
            'id': 'q1',
            'question': '第一题',
            'multi': false,
            'options': [
              {'label': 'A', 'description': ''},
            ],
          },
          {
            'id': 'q2',
            'question': '第二题',
            'multi': false,
            'options': [
              {'label': 'B', 'description': ''},
            ],
          },
        ],
      ),
      island,
    );
    expect(
      calls.where((c) => c.method == 'phone.island.gate'),
      isEmpty,
      reason: '多题提问需要自由文本/逐题作答，小岛不接（回 App）',
    );
  });

  test('★ 工具事件/提问关闭 ⇒ 清掉岛上决策卡', () async {
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('heracles/device'), (
          call,
        ) async {
          calls.add(call);
          return <String, Object?>{'ok': true};
        });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('heracles/device'), null);
    });
    final island = DevicePhoneAutomationCapability();

    await mirrorGateToIsland(
      AgentEvent(
        type: AgentEvent.kToolStarted,
        ts: 0,
        tool: 'phone_ui',
        args: const {'action': 'tap'},
      ),
      island,
    );
    expect(calls.last.method, 'phone.island.gate.clear');

    await mirrorGateToIsland(
      AgentEvent(type: AgentEvent.kAskClosed, ts: 0, outcome: 'timeout'),
      island,
    );
    expect(calls.last.method, 'phone.island.gate.clear');
  });
  test('★ 审批挂起时 tool_started 不能清掉决策卡（真机 bug 回归）', () async {
    // 真机日志：审批事件后同一毫秒框架又发 tool_started，旧实现当"决策结束"清卡
    // ⇒ 卡片刚 push（gate.channel options=4）就被自己收掉，用户永远看不到。
    final calls = <MethodCall>[];
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('heracles/device'), (call) async {
      calls.add(call);
      return <String, Object?>{'ok': true};
    });
    addTearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(const MethodChannel('heracles/device'), null);
    });

    await mirrorGateToIsland(
      AgentEvent(type: AgentEvent.kToolStarted, ts: 0, tool: 'run_shell_command'),
      DevicePhoneAutomationCapability(),
      hasPendingGate: () => true,
    );
    expect(
      calls.where((c) => c.method == 'phone.island.gate.clear'),
      isEmpty,
      reason: '审批还挂着就清卡 ⇒ 用户看不到决策卡（真机复现过的 bug）',
    );

    await mirrorGateToIsland(
      AgentEvent(type: AgentEvent.kToolFinished, ts: 0, tool: 'run_shell_command', ok: true),
      DevicePhoneAutomationCapability(),
      hasPendingGate: () => false,
    );
    expect(calls.last.method, 'phone.island.gate.clear');
  });

  test('★ 审批抽屉只在该 callId 匹配时关闭（空 id / 别的审批无关）', () {
    // 真机验证要切权限档，所以把判定抽成纯函数钉住：
    // 关错抽屉 = 用户以为没决定，实际已放行；不关 = 抽屉永远挡着。
    expect(shouldCloseApprovalSheet(openCallId: 'c1', eventCallId: 'c1'), isTrue);
    expect(shouldCloseApprovalSheet(openCallId: 'c1', eventCallId: 'c2'), isFalse);
    expect(shouldCloseApprovalSheet(openCallId: null, eventCallId: 'c1'), isFalse);
    expect(shouldCloseApprovalSheet(openCallId: '', eventCallId: ''), isFalse);
    expect(shouldCloseApprovalSheet(openCallId: 'c1', eventCallId: null), isFalse);
  });
}