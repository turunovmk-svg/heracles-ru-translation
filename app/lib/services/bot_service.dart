// Copyright (C) 2026 The Heracles Authors
// SPDX-License-Identifier: GPL-3.0
//
// **多通道机器人接入服务**（飞书长连接 / QQ 官方 v2 / 微信 ClawBot iLink / QQ OneBot 11）。
//
// 职责：
// 1. 配置与凭据分仓：非敏感项存 SharedPreferences，全部密钥/白名单只存 FlutterSecureStorage；
// 2. 连接器生命周期管理：启停、状态汇总、前台/后台离线排队与恢复 drain；
// 3. 真实 Agent 执行闭环：收到消息 → 派生稳定会话 `bot/<channel>-<type>-<peerId>` →
//    经 `LocalAgentExecutor(askGate: null)` 跑同一条 Agent 管线（危险操作 fail-closed 拒绝）→
//    把助手最终回复通过原通道发回用户。
library;

import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:heracles_backend/heracles_backend.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:heracles/i18n/l10n.dart';

import 'agent_bridge.dart';
import 'device_capabilities.dart';
import 'local_agent.dart';
import 'session_store.dart';
import 'settings_controller.dart';

/// 支持的机器人通道枚举。
enum BotChannelKind {
  feishu,
  qqOfficial,
  wechatClaw,
  qqOneBot,
}

/// 供 UI 展示的单通道实时状态快照。
class BotChannelSnapshot {
  const BotChannelSnapshot({
    required this.kind,
    required this.status,
    required this.enabled,
    this.failureReason,
    this.queuedCount = 0,
  });

  final BotChannelKind kind;
  final String status;
  final bool enabled;
  final String? failureReason;
  final int queuedCount;

  /// Канал статуса, локализованный для текущего языка приложения.
  String get statusLabel => switch (status) {
        ContractBot.statusConnected => tr('已连接'),
        ContractBot.statusConnecting => tr('连接中'),
        ContractBot.statusFailed => tr('失败'),
        ContractBot.statusDisabled => tr('已停用'),
        _ => tr('未配置'),
      };
}

/// 机器人任务挂起的审批请求（供全局弹窗与手机通知栏共同消费）。
class BotApprovalRequest {
  const BotApprovalRequest({
    required this.callId,
    required this.tool,
    required this.argsPreview,
    required this.risk,
    this.note,
    this.workspaceInside = true,
    required this.channelLabel,
  });

  final String callId;
  final String tool;
  final String argsPreview;
  final String risk;
  final String? note;
  final bool workspaceInside;
  final String channelLabel;
}

/// 微信 ClawBot 主动关怀（心跳推送）配置。
class WechatCareConfig {
  const WechatCareConfig({
    this.enabled = false,
    this.intervalMinutes = 120,
    this.quietStartHour = 23,
    this.quietEndHour = 8,
    this.customMessage = '',
  });

  final bool enabled;
  final int intervalMinutes;
  final int quietStartHour;
  final int quietEndHour;
  final String customMessage;

  /// 判断给定小时 [hour] (0..23) 是否处于勿扰时段（支持跨午夜，如 23..8）。
  bool isQuietHour(int hour) {
    if (quietStartHour == quietEndHour) return false;
    if (quietStartHour < quietEndHour) {
      return hour >= quietStartHour && hour < quietEndHour;
    }
    return hour >= quietStartHour || hour < quietEndHour;
  }

  /// 复制当前配置并按需替换指定字段。
  WechatCareConfig copyWith({
    bool? enabled,
    int? intervalMinutes,
    int? quietStartHour,
    int? quietEndHour,
    String? customMessage,
  }) =>
      WechatCareConfig(
        enabled: enabled ?? this.enabled,
        intervalMinutes: intervalMinutes ?? this.intervalMinutes,
        quietStartHour: quietStartHour ?? this.quietStartHour,
        quietEndHour: quietEndHour ?? this.quietEndHour,
        customMessage: customMessage ?? this.customMessage,
      );
}

/// 微信主动推送发送回调（生产走 `WechatClawConnector.sendText(proactive: true)`，单测可注入）。
typedef WechatProactiveSender = Future<bool> Function({
  required String peerId,
  required String text,
  String? contextToken,
});

/// 供智能体生成主动关怀语的上下文快照。
class WechatCarePromptContext {
  const WechatCarePromptContext({
    required this.now,
    required this.peerId,
    required this.prompt,
    required this.tasksSummary,
    required this.customHint,
  });

  final DateTime now;
  final String peerId;
  final String prompt;
  final String tasksSummary;
  final String customHint;
}

/// 微信主动关怀语生成回调（生产由 Agent 结合时段/上下文/任务/记忆生成，单测可注入）。
typedef WechatCareGenerator = Future<String?> Function(
  WechatCarePromptContext ctx,
);

/// Agent 执行回调签名（生产走 `LocalAgentExecutor`，单测可注入替身）。
typedef BotAgentRunner = Future<({String reply, bool approvalDenied})> Function(
  BotInboundMessage message,
);

/// 多通道机器人网关服务。
class BotService extends ChangeNotifier {
  BotService({
    FlutterSecureStorage? secureStorage,
    BotHttpClient? httpClient,
    this.agentRunner,
    this.wechatProactiveSenderForTest,
    this.wechatCareGeneratorForTest,
    DateTime Function()? clock,
  })  : _secure = secureStorage ?? const FlutterSecureStorage(),
        _http = httpClient,
        _clock = clock ?? DateTime.now;

  static final BotService instance = BotService();

  static const _kPrefsConfig = 'heracles.bot.channels.v1';

  // ---- SecureStorage 键（所有密钥/白名单绝不进 SharedPreferences 或日志）----
  static const _kFeishuSecret = 'heracles.bot.feishu.app_secret';
  static const _kFeishuAdmins = 'heracles.bot.feishu.admins';
  static const _kQqOfficialSecret = 'heracles.bot.qq_official.client_secret';
  static const _kQqOfficialAdmins = 'heracles.bot.qq_official.admins';
  static const _kWechatClawToken = 'heracles.bot.wechat_claw.bot_token';
  static const _kWechatClawAdmins = 'heracles.bot.wechat_claw.admins';
  static const _kWechatCarePeerId = 'heracles.bot.wechat_claw.last_peer_id';
  static const _kWechatCareContextToken =
      'heracles.bot.wechat_claw.last_context_token';
  static const _kOneBotToken = 'heracles.bot.qq.access_token';
  static const _kOneBotSelfId = 'heracles.bot.qq.self_id';
  static const _kOneBotAdmins = 'heracles.bot.qq.admins';

  final FlutterSecureStorage _secure;
  final BotHttpClient? _http;
  final BotAgentRunner? agentRunner;
  final WechatProactiveSender? wechatProactiveSenderForTest;
  final WechatCareGenerator? wechatCareGeneratorForTest;
  final DateTime Function() _clock;

  bool _loaded = false;
  bool _lifecycleStarted = false;
  AppLifecycleListener? _lifecycle;

  // ---- 非敏感配置 ----
  FeishuConfig _feishuCfg = const FeishuConfig(appId: '');
  QqOfficialConfig _qqOfficialCfg = const QqOfficialConfig(appId: '');
  WechatClawConfig _wechatClawCfg = const WechatClawConfig();
  WechatCareConfig _wechatCareCfg = const WechatCareConfig();
  OneBot11Config _oneBotCfg = const OneBot11Config(host: '127.0.0.1', port: 3001);

  // ---- 微信主动关怀心跳状态 ----
  String _lastWechatPeerId = '';
  String _lastWechatContextToken = '';
  DateTime? _lastWechatInboundAt;
  DateTime? _lastWechatCareSentAt;
  Timer? _wechatCareTimer;
  bool _wechatCareTicking = false;

  // ---- 活跃连接器 ----
  FeishuConnector? _feishu;
  QqOfficialConnector? _qqOfficial;
  WechatClawConnector? _wechatClaw;
  OneBot11Connector? _oneBot;

  final List<StreamSubscription<BotInboundMessage>> _subs =
      <StreamSubscription<BotInboundMessage>>[];

  /// 同会话入站消息串行链（防连续发多条消息撞上 SessionStore.appendMessage 并发闸）。
  final Map<String, Future<void>> _sessionChains = <String, Future<void>>{};

  /// 最近脱敏审计记录（最多保留 50 条，供 UI 查看，绝不含正文/密钥）。
  final List<BotAuditEvent> recentAudit = <BotAuditEvent>[];

  /// 当前挂起等待手机端审批的机器人请求（非 null 时由 App 全局弹出审批抽屉）。
  final ValueNotifier<BotApprovalRequest?> pendingApproval =
      ValueNotifier<BotApprovalRequest?>(null);

  /// 活跃机器人审批门禁表（`callId -> LocalAskGate`）。
  final Map<String, LocalAskGate> _pendingApprovalGates =
      <String, LocalAskGate>{};
  StreamSubscription<Map<String, String>>? _islandActionSub;

  /// 当前飞书通道的非敏感配置。
  FeishuConfig get feishuConfig => _feishuCfg;

  /// 当前 QQ 官方机器人通道的非敏感配置。
  QqOfficialConfig get qqOfficialConfig => _qqOfficialCfg;

  /// 当前微信 ClawBot 通道的非敏感配置。
  WechatClawConfig get wechatClawConfig => _wechatClawCfg;

  /// 当前微信主动关怀心跳配置。
  WechatCareConfig get wechatCareConfig => _wechatCareCfg;

  /// 当前 QQ OneBot 11 通道的非敏感配置。
  OneBot11Config get oneBotConfig => _oneBotCfg;

  /// 是否已完成初始配置加载。
  bool get loaded => _loaded;

  /// 是否已记录可发送微信主动关怀的对话目标。
  bool get hasWechatCareTarget => _lastWechatPeerId.isNotEmpty;

  /// 最近一次成功发送微信主动关怀的时间。
  DateTime? get lastWechatCareSentAt => _lastWechatCareSentAt;

  /// App 启动时调用（幂等）：加载配置、自动拉起已启用通道、监听前后台切换与通知栏审批回调。
  void startLifecycle() {
    if (_lifecycleStarted) return;
    _lifecycleStarted = true;
    unawaited(loadAndStartEnabled());
    _lifecycle = AppLifecycleListener(
      onResume: () => _setAppAvailable(true),
      onPause: () => _setAppAvailable(false),
    );
    _islandActionSub ??= AgentBridge.islandActions.listen((payload) {
      if (payload['action'] == 'gatedecision') {
        final gateId = (payload['gateId'] ?? '').trim();
        final value = (payload['value'] ?? '').trim();
        if (gateId.isNotEmpty && value.isNotEmpty) {
          unawaited(replyPendingApproval(callId: gateId, decision: value));
        }
      }
    });
  }

  /// 回传机器人任务的审批决定（来自 App 内弹窗或 Android 通知栏快捷按钮）。
  ///
  /// [decision] 取值：`once` / `always` / `task` / `deny`（其余按拒绝处理）。
  Future<bool> replyPendingApproval({
    required String callId,
    required String decision,
  }) async {
    final gate = _pendingApprovalGates.remove(callId);
    if (pendingApproval.value?.callId == callId) {
      pendingApproval.value = null;
    }
    unawaited(const DevicePhoneAutomationCapability().clearApprovalNotification());
    if (gate == null) return false;
    return gate.replyApproval(callId: callId, decision: decision);
  }

  /// 读取持久化的非敏感配置。
  Future<void> load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final raw = prefs.getString(_kPrefsConfig);
      if (raw != null && raw.isNotEmpty) {
        final map = jsonDecode(raw);
        if (map is Map) {
          final f = map['feishu'];
          if (f is Map) {
            _feishuCfg = FeishuConfig(
              appId: (f['appId'] ?? '').toString(),
              baseUrl: (f['baseUrl'] ?? ContractBot.feishuDefaultBaseUrl)
                  .toString(),
              enabled: f['enabled'] == true,
              requireAllowlist: f['requireAllowlist'] == true,
            );
          }
          final q = map['qqOfficial'];
          if (q is Map) {
            _qqOfficialCfg = QqOfficialConfig(
              appId: (q['appId'] ?? '').toString(),
              sandbox: q['sandbox'] == true,
              enabled: q['enabled'] == true,
              requireAllowlist: q['requireAllowlist'] == true,
            );
          }
          final w = map['wechatClaw'];
          if (w is Map) {
            _wechatClawCfg = WechatClawConfig(
              baseUrl: (w['baseUrl'] ?? ContractBot.wechatClawDefaultBaseUrl)
                  .toString(),
              enabled: w['enabled'] == true,
              requireAllowlist: w['requireAllowlist'] == true,
            );
          }
          final wc = map['wechatCare'];
          if (wc is Map) {
            _wechatCareCfg = WechatCareConfig(
              enabled: wc['enabled'] == true,
              intervalMinutes:
                  ((wc['intervalMinutes'] as num?)?.toInt() ?? 120)
                      .clamp(15, 1440),
              quietStartHour:
                  ((wc['quietStartHour'] as num?)?.toInt() ?? 23).clamp(0, 23),
              quietEndHour:
                  ((wc['quietEndHour'] as num?)?.toInt() ?? 8).clamp(0, 23),
              customMessage: (wc['customMessage'] ?? '').toString(),
            );
          }
          final o = map['qqOneBot'];
          if (o is Map) {
            _oneBotCfg = OneBot11Config(
              host: (o['host'] ?? '127.0.0.1').toString(),
              port: (o['port'] as num?)?.toInt() ?? 3001,
              enabled: o['enabled'] == true,
            );
          }
        }
      }
    } catch (_) {}
    _lastWechatPeerId = await readSecret(_kWechatCarePeerId);
    _lastWechatContextToken = await readSecret(_kWechatCareContextToken);
    _loaded = true;
    notifyListeners();
  }

  /// 加载配置并按启用状态拉起各机器人通道。
  Future<void> loadAndStartEnabled() async {
    await load();
    if (_feishuCfg.enabled) unawaited(_restartFeishu());
    if (_qqOfficialCfg.enabled) unawaited(_restartQqOfficial());
    if (_wechatClawCfg.enabled) unawaited(_restartWechatClaw());
    if (_oneBotCfg.enabled) unawaited(_restartOneBot());
  }

  /// 将各通道的非敏感配置持久化到 SharedPreferences。
  Future<void> _persistConfigs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _kPrefsConfig,
      jsonEncode({
        'feishu': {
          'appId': _feishuCfg.appId,
          'baseUrl': _feishuCfg.baseUrl,
          'enabled': _feishuCfg.enabled,
          'requireAllowlist': _feishuCfg.requireAllowlist,
        },
        'qqOfficial': {
          'appId': _qqOfficialCfg.appId,
          'sandbox': _qqOfficialCfg.sandbox,
          'enabled': _qqOfficialCfg.enabled,
          'requireAllowlist': _qqOfficialCfg.requireAllowlist,
        },
        'wechatClaw': {
          'baseUrl': _wechatClawCfg.baseUrl,
          'enabled': _wechatClawCfg.enabled,
          'requireAllowlist': _wechatClawCfg.requireAllowlist,
        },
        'wechatCare': {
          'enabled': _wechatCareCfg.enabled,
          'intervalMinutes': _wechatCareCfg.intervalMinutes,
          'quietStartHour': _wechatCareCfg.quietStartHour,
          'quietEndHour': _wechatCareCfg.quietEndHour,
          'customMessage': _wechatCareCfg.customMessage,
        },
        'qqOneBot': {
          'host': _oneBotCfg.host,
          'port': _oneBotCfg.port,
          'enabled': _oneBotCfg.enabled,
        },
      }),
    );
  }

  // ---- 安全存储读写 ----
  /// 从安全存储读取指定 [key] 的值，缺失或异常时返回空串。
  Future<String> readSecret(String key) async {
    try {
      return (await _secure.read(key: key))?.trim() ?? '';
    } catch (_) {
      return '';
    }
  }

  /// 将密钥或白名单写入安全存储，若为空则删除对应键。
  Future<void> _writeSecret(String key, String value) async {
    final v = value.trim();
    if (v.isEmpty) {
      await _secure.delete(key: key);
    } else {
      await _secure.write(key: key, value: v);
    }
  }

  /// 将空白或标点分隔的 ID 文本解析为去重集合。
  static Set<String> parseIdList(String raw) => raw
      .split(RegExp(r'[\s,，;；]+'))
      .map((s) => s.trim())
      .where((s) => s.isNotEmpty)
      .toSet();

  /// 读取飞书应用的 App Secret。
  Future<String> readFeishuSecret() => readSecret(_kFeishuSecret);

  /// 读取飞书管理员白名单原始配置串。
  Future<String> readFeishuAdminsRaw() => readSecret(_kFeishuAdmins);

  /// 读取 QQ 官方机器人的 Client Secret。
  Future<String> readQqOfficialSecret() => readSecret(_kQqOfficialSecret);

  /// 读取 QQ 官方机器人管理员白名单原始配置串。
  Future<String> readQqOfficialAdminsRaw() => readSecret(_kQqOfficialAdmins);

  /// 读取微信 ClawBot 的 Bot Token。
  Future<String> readWechatClawToken() => readSecret(_kWechatClawToken);

  /// 读取微信 ClawBot 管理员白名单原始配置串。
  Future<String> readWechatClawAdminsRaw() => readSecret(_kWechatClawAdmins);

  /// 读取 OneBot 11 的访问令牌。
  Future<String> readOneBotToken() => readSecret(_kOneBotToken);

  /// 读取 OneBot 11 机器人自身的 QQ 号。
  Future<String> readOneBotSelfId() => readSecret(_kOneBotSelfId);

  /// 读取 OneBot 11 管理员白名单原始配置串。
  Future<String> readOneBotAdminsRaw() => readSecret(_kOneBotAdmins);

  // ---- 状态快照 ----
  /// 获取指定机器人通道 [kind] 的实时状态快照。
  BotChannelSnapshot snapshotOf(BotChannelKind kind) => switch (kind) {
        BotChannelKind.feishu => BotChannelSnapshot(
            kind: kind,
            status: _feishu?.status ??
                (_feishuCfg.appId.isEmpty
                    ? ContractBot.statusUnconfigured
                    : (_feishuCfg.enabled
                        ? ContractBot.statusConnecting
                        : ContractBot.statusDisabled)),
            enabled: _feishuCfg.enabled,
            failureReason: _feishu?.failureReason,
            queuedCount: _feishu?.queuedCount ?? 0,
          ),
        BotChannelKind.qqOfficial => BotChannelSnapshot(
            kind: kind,
            status: _qqOfficial?.status ??
                (_qqOfficialCfg.appId.isEmpty
                    ? ContractBot.statusUnconfigured
                    : (_qqOfficialCfg.enabled
                        ? ContractBot.statusConnecting
                        : ContractBot.statusDisabled)),
            enabled: _qqOfficialCfg.enabled,
            failureReason: _qqOfficial?.failureReason,
            queuedCount: _qqOfficial?.queuedCount ?? 0,
          ),
        BotChannelKind.wechatClaw => BotChannelSnapshot(
            kind: kind,
            status: _wechatClaw?.status ??
                (_wechatClawCfg.enabled
                    ? ContractBot.statusConnecting
                    : ContractBot.statusUnconfigured),
            enabled: _wechatClawCfg.enabled,
            failureReason: _wechatClaw?.failureReason,
            queuedCount: _wechatClaw?.queuedCount ?? 0,
          ),
        BotChannelKind.qqOneBot => BotChannelSnapshot(
            kind: kind,
            status: _oneBot?.status ??
                (_oneBotCfg.enabled
                    ? ContractBot.statusConnecting
                    : ContractBot.statusUnconfigured),
            enabled: _oneBotCfg.enabled,
            failureReason: _oneBot?.failureReason,
            queuedCount: _oneBot?.queuedCount ?? 0,
          ),
      };

  // ===========================================================================
  // 保存与启停各通道
  // ===========================================================================

  /// 保存飞书机器人配置与凭据并重启连接器。
  Future<void> saveFeishu({
    required String appId,
    required String appSecret,
    required String baseUrl,
    required String adminsRaw,
    required bool enabled,
  }) async {
    _feishuCfg = FeishuConfig(
      appId: appId.trim(),
      baseUrl: baseUrl.trim().isEmpty
          ? ContractBot.feishuDefaultBaseUrl
          : baseUrl.trim(),
      enabled: enabled,
    );
    await _writeSecret(_kFeishuSecret, appSecret);
    await _writeSecret(_kFeishuAdmins, adminsRaw);
    await _persistConfigs();
    await _restartFeishu();
    notifyListeners();
  }

  /// 使用临时凭据测试飞书机器人连通性。
  Future<({bool ok, String message})> testFeishu({
    required String appId,
    required String appSecret,
    required String baseUrl,
  }) {
    final probe = FeishuConnector(
      config: FeishuConfig(
        appId: appId.trim(),
        baseUrl: baseUrl.trim().isEmpty
            ? ContractBot.feishuDefaultBaseUrl
            : baseUrl.trim(),
        enabled: true,
      ),
      appSecretReader: () async => appSecret.trim(),
      adminReader: () async => const {},
      httpClient: _http,
    );
    return probe.testConnection();
  }

  /// 发起飞书扫码注册会话并返回二维码信息。
  Future<FeishuQrSession> requestFeishuQr({String? baseUrl}) {
    final c = FeishuConnector(
      config: FeishuConfig(
        appId: '',
        baseUrl: (baseUrl?.trim().isNotEmpty ?? false)
            ? baseUrl!.trim()
            : _feishuCfg.baseUrl,
        enabled: true,
      ),
      appSecretReader: () async => '',
      adminReader: () async => const {},
      httpClient: _http,
    );
    return c.requestQrRegistration();
  }

  /// 轮询飞书扫码注册的授权结果。
  Future<FeishuQrPollResult> pollFeishuQr(
    String deviceCode, {
    String? baseUrl,
  }) {
    final c = FeishuConnector(
      config: FeishuConfig(
        appId: '',
        baseUrl: (baseUrl?.trim().isNotEmpty ?? false)
            ? baseUrl!.trim()
            : _feishuCfg.baseUrl,
        enabled: true,
      ),
      appSecretReader: () async => '',
      adminReader: () async => const {},
      httpClient: _http,
    );
    return c.pollQrRegistration(deviceCode);
  }

  /// 保存 QQ 官方机器人配置与凭据并重启连接器。
  Future<void> saveQqOfficial({
    required String appId,
    required String clientSecret,
    required bool sandbox,
    required String adminsRaw,
    required bool enabled,
  }) async {
    _qqOfficialCfg = QqOfficialConfig(
      appId: appId.trim(),
      sandbox: sandbox,
      enabled: enabled,
    );
    await _writeSecret(_kQqOfficialSecret, clientSecret);
    await _writeSecret(_kQqOfficialAdmins, adminsRaw);
    await _persistConfigs();
    await _restartQqOfficial();
    notifyListeners();
  }

  /// 使用临时凭据测试 QQ 官方机器人连通性。
  Future<({bool ok, String message})> testQqOfficial({
    required String appId,
    required String clientSecret,
    required bool sandbox,
  }) {
    final probe = QqOfficialConnector(
      config: QqOfficialConfig(
        appId: appId.trim(),
        sandbox: sandbox,
        enabled: true,
      ),
      clientSecretReader: () async => clientSecret.trim(),
      adminReader: () async => const {},
      httpClient: _http,
    );
    return probe.testConnection();
  }

  /// 发起微信 ClawBot 扫码登录会话并返回二维码信息。
  Future<WechatQrSession> requestWechatQr({String? baseUrl}) {
    final c = WechatClawConnector(
      config: WechatClawConfig(
        baseUrl: (baseUrl?.trim().isNotEmpty ?? false)
            ? baseUrl!.trim()
            : _wechatClawCfg.baseUrl,
        enabled: true,
      ),
      botTokenReader: () async => '',
      adminReader: () async => const {},
      httpClient: _http,
    );
    return c.requestQrCode();
  }

  /// 轮询微信 ClawBot 扫码登录状态。
  Future<WechatQrPollResult> pollWechatQr(String qrcode, {String? baseUrl}) {
    final c = WechatClawConnector(
      config: WechatClawConfig(
        baseUrl: (baseUrl?.trim().isNotEmpty ?? false)
            ? baseUrl!.trim()
            : _wechatClawCfg.baseUrl,
        enabled: true,
      ),
      botTokenReader: () async => '',
      adminReader: () async => const {},
      httpClient: _http,
    );
    return c.pollQrStatus(qrcode);
  }

  /// 保存微信 ClawBot 配置与凭据并重启连接器。
  Future<void> saveWechatClaw({
    required String botToken,
    required String baseUrl,
    required String adminsRaw,
    required bool enabled,
  }) async {
    _wechatClawCfg = WechatClawConfig(
      baseUrl: baseUrl.trim().isEmpty
          ? ContractBot.wechatClawDefaultBaseUrl
          : baseUrl.trim(),
      enabled: enabled,
    );
    await _writeSecret(_kWechatClawToken, botToken);
    await _writeSecret(_kWechatClawAdmins, adminsRaw);
    await _persistConfigs();
    await _restartWechatClaw();
    notifyListeners();
  }

  /// 使用临时凭据测试微信 ClawBot 连通性。
  Future<({bool ok, String message})> testWechatClaw({
    required String botToken,
    required String baseUrl,
  }) {
    final probe = WechatClawConnector(
      config: WechatClawConfig(
        baseUrl: baseUrl.trim().isEmpty
            ? ContractBot.wechatClawDefaultBaseUrl
            : baseUrl.trim(),
        enabled: true,
      ),
      botTokenReader: () async => botToken.trim(),
      adminReader: () async => const {},
      httpClient: _http,
    );
    return probe.testConnection();
  }

  /// 保存 QQ OneBot 11 连接配置与凭据并重启连接器。
  Future<void> saveQqOneBot({
    required String host,
    required int port,
    required String accessToken,
    required String selfId,
    required String adminsRaw,
    required bool enabled,
  }) async {
    _oneBotCfg = OneBot11Config(
      host: host.trim().isEmpty ? '127.0.0.1' : host.trim(),
      port: port > 0 ? port : 3001,
      enabled: enabled,
    );
    await _writeSecret(_kOneBotToken, accessToken);
    await _writeSecret(_kOneBotSelfId, selfId);
    await _writeSecret(_kOneBotAdmins, adminsRaw);
    await _persistConfigs();
    await _restartOneBot();
    notifyListeners();
  }

  // ---- 内部重启逻辑 ----

  /// 记录一条脱敏审计事件，最多保留最近 50 条。
  void _recordAudit(BotAuditEvent ev) {
    recentAudit.insert(0, ev);
    if (recentAudit.length > 50) recentAudit.removeLast();
    notifyListeners();
  }

  /// 停止旧实例并按当前配置重启飞书连接器。
  Future<void> _restartFeishu() async {
    await _feishu?.stop();
    _feishu = null;
    if (!_feishuCfg.enabled) return;
    final conn = FeishuConnector(
      config: _feishuCfg,
      appSecretReader: readFeishuSecret,
      adminReader: () async => parseIdList(await readFeishuAdminsRaw()),
      httpClient: _http,
      auditSink: _recordAudit,
    );
    _feishu = conn;
    _subs.add(conn.inbound.listen(_onInbound));
    unawaited(conn.start().whenComplete(notifyListeners));
  }

  /// 停止旧实例并按当前配置重启 QQ 官方连接器。
  Future<void> _restartQqOfficial() async {
    await _qqOfficial?.stop();
    _qqOfficial = null;
    if (!_qqOfficialCfg.enabled) return;
    final conn = QqOfficialConnector(
      config: _qqOfficialCfg,
      clientSecretReader: readQqOfficialSecret,
      adminReader: () async => parseIdList(await readQqOfficialAdminsRaw()),
      httpClient: _http,
      auditSink: _recordAudit,
    );
    _qqOfficial = conn;
    _subs.add(conn.inbound.listen(_onInbound));
    unawaited(conn.start().whenComplete(notifyListeners));
  }

  /// 停止旧实例并按当前配置重启微信 ClawBot 连接器与关怀定时器。
  Future<void> _restartWechatClaw() async {
    await _wechatClaw?.stop();
    _wechatClaw = null;
    if (!_wechatClawCfg.enabled) {
      _restartWechatCareTimer();
      return;
    }
    final conn = WechatClawConnector(
      config: _wechatClawCfg,
      botTokenReader: readWechatClawToken,
      adminReader: () async => parseIdList(await readWechatClawAdminsRaw()),
      httpClient: _http,
      auditSink: _recordAudit,
      onStatusChanged: notifyListeners,
    );
    _wechatClaw = conn;
    _subs.add(conn.inbound.listen(_onInbound));
    unawaited(conn.start().whenComplete(notifyListeners));
    _restartWechatCareTimer();
  }

  /// 保存微信主动关怀（心跳推送）配置并按需启停心跳定时器。
  Future<void> saveWechatCareConfig(WechatCareConfig config) async {
    _wechatCareCfg = WechatCareConfig(
      enabled: config.enabled,
      intervalMinutes: config.intervalMinutes.clamp(15, 1440),
      quietStartHour: config.quietStartHour.clamp(0, 23),
      quietEndHour: config.quietEndHour.clamp(0, 23),
      customMessage: config.customMessage.trim(),
    );
    await _persistConfigs();
    _restartWechatCareTimer();
    notifyListeners();
  }

  /// 记录最近活跃的微信对话目标与 context_token（供主动关怀心跳持久化复用）。
  Future<void> recordWechatCareTarget({
    required String peerId,
    String? contextToken,
    DateTime? seenAt,
  }) async {
    final pid = peerId.trim();
    if (pid.isEmpty) return;
    _lastWechatPeerId = pid;
    _lastWechatInboundAt = seenAt ?? _clock();
    final ctx = (contextToken ?? '').trim();
    if (ctx.isNotEmpty) {
      _lastWechatContextToken = ctx;
      await _writeSecret(_kWechatCareContextToken, ctx);
    }
    await _writeSecret(_kWechatCarePeerId, pid);
    notifyListeners();
  }

  /// 按当前开关状态重建或取消微信主动关怀心跳定时器。
  void _restartWechatCareTimer() {
    _wechatCareTimer?.cancel();
    _wechatCareTimer = null;
    if (!_wechatCareCfg.enabled || !_wechatClawCfg.enabled) return;
    _wechatCareTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) => unawaited(tickWechatCareHeartbeat()),
    );
  }

  /// 判断当前时刻 [now] 是否满足微信主动关怀心跳触发条件。
  bool shouldTriggerWechatCare(DateTime now) {
    if (!_wechatCareCfg.enabled || !_wechatClawCfg.enabled) return false;
    if (wechatProactiveSenderForTest == null && _wechatClaw == null) {
      return false;
    }
    if (_wechatCareCfg.isQuietHour(now.hour)) return false;
    if (_lastWechatPeerId.isEmpty) return false;

    final interval = Duration(minutes: _wechatCareCfg.intervalMinutes);
    DateTime? latestActivity = _lastWechatCareSentAt;
    if (_lastWechatInboundAt != null &&
        (latestActivity == null ||
            _lastWechatInboundAt!.isAfter(latestActivity))) {
      latestActivity = _lastWechatInboundAt;
    }
    if (latestActivity == null) return true;
    return now.difference(latestActivity) >= interval;
  }

  /// 按时间段生成自然、简短的主动关怀文案（若有自定义文案则优先使用）。
  static String buildWechatCareMessage({
    required DateTime now,
    String customMessage = '',
  }) {
    final custom = customMessage.trim();
    if (custom.isNotEmpty) return custom;
    final h = now.hour;
    if (h >= 6 && h < 11) {
      return 'Доброе утро! Heracles на связи. Что сегодня помочь сделать с кодом или задачами? Просто напишите мне.';
    }
    if (h >= 11 && h < 14) {
      return 'Добрый день! Не забудьте немного отдохнуть. Можете поручить мне задачу или попросить проверить проект.';
    }
    if (h >= 14 && h < 18) {
      return 'Добрый день! Heracles работает нормально. Напишите, если нужно запустить проверки, изменить файлы или упорядочить материалы.';
    }
    return 'Добрый вечер! Помочь завершить задачу или подвести итоги? Напишите в любое время.';
  }

  /// 执行一次心跳检查；满足条件时通过微信 ClawBot 通道主动发送关怀消息。
  Future<bool> tickWechatCareHeartbeat({DateTime? now}) async {
    if (_wechatCareTicking) return false;
    final current = now ?? _clock();
    if (!shouldTriggerWechatCare(current)) return false;
    _wechatCareTicking = true;
    try {
      final r = await _dispatchWechatCare(now: current, manual: false);
      return r.ok;
    } finally {
      _wechatCareTicking = false;
    }
  }

  /// 立即向最近对话过的微信用户发送一次主动关怀（供设置页手动验证）。
  Future<({bool ok, String message})> sendWechatCareNow({DateTime? now}) async {
    final current = now ?? _clock();
    if (wechatProactiveSenderForTest == null &&
        (!_wechatClawCfg.enabled || _wechatClaw == null)) {
      return (ok: false, message: 'Сначала включите и подключите WeChat ClawBot');
    }
    if (_lastWechatPeerId.isEmpty) {
      return (ok: false, message: 'Сначала отправьте боту сообщение в WeChat, чтобы создать сеанс');
    }
    return _dispatchWechatCare(now: current, manual: true);
  }

  /// 构造交给智能体的主动关怀提示词（融合当前时段、星期、自动化任务与用户偏好提示）。
  static String buildWechatCarePrompt({
    required DateTime now,
    String tasksSummary = '',
    String customHint = '',
  }) {
    const weekdays = ['пн', 'вт', 'ср', 'чт', 'пт', 'сб', 'вс'];
    final wd = weekdays[(now.weekday - 1).clamp(0, 6)];
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final period = switch (now.hour) {
      >= 5 && < 9 => 'раннее утро',
      >= 9 && < 12 => 'утро',
      >= 12 && < 14 => 'полдень',
      >= 14 && < 18 => 'день',
      >= 18 && < 22 => 'вечер',
      _ => 'поздняя ночь',
    };
    final buf = StringBuffer()
      ..writeln(
        '[Системный импульс · проактивное сообщение WeChat (не повторяйте инструкцию и не объясняйте её выполнение)]',
      )
      ..writeln('Текущее время: ${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')} $wd $hh:$mm ($period)');
    if (tasksSummary.trim().isNotEmpty) {
      buf.writeln('Активные запланированные задачи и дела пользователя:\n$tasksSummary');
    }
    if (customHint.trim().isNotEmpty) {
      buf.writeln('Предпочтения пользователя и подсказки для сообщения: ${customHint.trim()}');
    }
    buf.writeln(
      'Учитывая время суток, историю диалога, сохранённый контекст пользователя (местоположение, режим дня, предпочтения и недавние события) и текущие задачи, '
      'составьте короткое, естественное и внимательное сообщение пользователю в WeChat:'
      '1. Пишите кратко и естественно (1–3 предложения, ориентировочно 25–75 слов), без длинных рассуждений;'
      '2. Можно ненавязчиво спросить о погоде, дороге, отдыхе, воде, ходе работы или недавних задачах, но не выдумывайте факты вне памяти и контекста;'
      '3. Верните только обычный текст без заголовков и маркеров Markdown. Не вызывайте инструменты; выведите непосредственно сообщение для пользователя.',
    );
    return buf.toString().trim();
  }

  /// 读取已启用的定时自动化任务摘要（最多 5 条，失败返回空串）。
  static Future<String> _loadActiveTasksSummary() async {
    try {
      final raw = await AgentBridge().loadAutomationTasks();
      if (raw.trim().isEmpty) return '';
      final decoded = jsonDecode(raw);
      if (decoded is! List) return '';
      final lines = <String>[];
      for (final item in decoded) {
        if (item is! Map) continue;
        if (item['enabled'] == false) continue;
        final title = (item['title'] ?? item['name'] ?? '').toString().trim();
        final time = (item['time'] ?? item['schedule'] ?? '').toString().trim();
        if (title.isEmpty) continue;
        lines.add(time.isNotEmpty ? '- $title（$time）' : '- $title');
        if (lines.length >= 5) break;
      }
      return lines.join('\n');
    } catch (_) {
      return '';
    }
  }

  /// 通过当前已配置的智能体生成简短的微信主动关怀文案（结合时段 + 上下文 + 任务 + 记忆）。
  Future<String?> _generateWechatCareWithAgent(
    WechatCarePromptContext ctx,
  ) async {
    try {
      final settings = (await SettingsController.load()).value;
      if (settings.effectiveProvider == null) return null;
      final ws = await resolveDefaultWorkspace(AgentBridge());
      if (ws == null) return null;

      final store = SessionStore(workspaceRoot: ws);
      final syntheticMsg = BotInboundMessage(
        channel: ContractBot.channelWechatClaw,
        chatType: BotChatType.private,
        peerId: ctx.peerId,
        senderId: ctx.peerId,
        messageId: 'care-${ctx.now.millisecondsSinceEpoch}',
        text: ctx.prompt,
        ts: ctx.now.millisecondsSinceEpoch,
      );
      final sid = storageSessionIdFor(syntheticMsg);
      await store.ensureSession(sid, sessionTitleFor(syntheticMsg));

      final executor = LocalAgentExecutor(
        workspacePath: ws,
        settings: settings,
        sessionStore: store,
        askGate: null,
      );
      final handle = await executor.run(
        request: ctx.prompt,
        sessionId: sid,
      );

      final textBuf = StringBuffer();
      String? finalText;
      await for (final ev in handle.events) {
        if (ev.type == 'step_delta' && ev.delta != null) {
          textBuf.write(ev.delta);
        } else if (ev.type == 'finished' &&
            ev.finalText != null &&
            ev.finalText!.trim().isNotEmpty) {
          finalText = ev.finalText!.trim();
        }
      }
      final raw = (finalText ?? textBuf.toString()).trim();
      if (raw.isEmpty) return null;
      final clean = BotGuard.stripMarkdown(raw).trim();
      if (clean.isEmpty) return null;
      // 主动关怀不宜过长，兜底截断在 180 字内
      return clean.length > 180 ? '${clean.substring(0, 179)}…' : clean;
    } catch (_) {
      return null;
    }
  }

  /// 生成并发送微信主动关怀消息，同时记录脱敏审计事件。
  Future<({bool ok, String message})> _dispatchWechatCare({
    required DateTime now,
    required bool manual,
  }) async {
    final tasksSummary = wechatCareGeneratorForTest != null
        ? ''
        : await _loadActiveTasksSummary();
    final prompt = buildWechatCarePrompt(
      now: now,
      tasksSummary: tasksSummary,
      customHint: _wechatCareCfg.customMessage,
    );
    final ctxObj = WechatCarePromptContext(
      now: now,
      peerId: _lastWechatPeerId,
      prompt: prompt,
      tasksSummary: tasksSummary,
      customHint: _wechatCareCfg.customMessage,
    );

    final generator =
        wechatCareGeneratorForTest ?? _generateWechatCareWithAgent;
    final generated = (await generator(ctxObj))?.trim() ?? '';
    final text = generated.isNotEmpty
        ? generated
        : buildWechatCareMessage(
            now: now,
            customMessage: _wechatCareCfg.customMessage,
          );
    final ctx = _lastWechatContextToken.isNotEmpty
        ? _lastWechatContextToken
        : null;
    final bool ok;
    if (wechatProactiveSenderForTest != null) {
      ok = await wechatProactiveSenderForTest!(
        peerId: _lastWechatPeerId,
        text: text,
        contextToken: ctx,
      );
    } else if (_wechatClaw != null) {
      ok = await _wechatClaw!.sendText(
        peerId: _lastWechatPeerId,
        text: text,
        contextToken: ctx,
        proactive: true,
      );
    } else {
      return (ok: false, message: 'WeChat ClawBot не подключён');
    }

    _recordAudit(
      BotAuditEvent(
        ts: now.millisecondsSinceEpoch,
        kind: ok ? 'proactive_care' : 'proactive_care_failed',
        chatType: 'private',
        peerId: _lastWechatPeerId,
        textLen: text.length,
        code: manual ? 'manual' : 'heartbeat',
      ),
    );
    if (ok) {
      _lastWechatCareSentAt = now;
      notifyListeners();
      return (ok: true, message: 'Проактивное сообщение отправлено в WeChat');
    }
    return (ok: false, message: 'Не удалось отправить сообщение. Убедитесь, что сеанс WeChat создан и лимит отправки не превышен.');
  }

  /// 停止旧实例并按当前配置重启 OneBot 11 连接器。
  Future<void> _restartOneBot() async {
    await _oneBot?.stop();
    _oneBot = null;
    if (!_oneBotCfg.enabled) return;
    final conn = OneBot11Connector(
      config: _oneBotCfg,
      tokenReader: readOneBotToken,
      botQqReader: readOneBotSelfId,
      adminReader: () async => parseIdList(await readOneBotAdminsRaw()),
      auditSink: _recordAudit,
    );
    _oneBot = conn;
    _subs.add(conn.inbound.listen(_onInbound));
    unawaited(conn.start().whenComplete(notifyListeners));
  }

  /// 同步前后台可用状态到各连接器，并在回前台时冲刷离线排队消息。
  void _setAppAvailable(bool available) {
    _feishu?.setAppAvailable(available);
    _qqOfficial?.setAppAvailable(available);
    _wechatClaw?.setAppAvailable(available);
    _oneBot?.setAppAvailable(available);
    if (available) {
      final queued = <BotInboundMessage>[
        ...?_feishu?.drainQueued(),
        ...?_qqOfficial?.drainQueued(),
        ...?_wechatClaw?.drainQueued(),
        ...?_oneBot?.drainQueued(),
      ];
      for (final msg in queued) {
        unawaited(_onInbound(msg));
      }
    }
    notifyListeners();
  }

  // ===========================================================================
  // 入站消息 → Agent 执行 → 回发原通道（文本 + 微信文件/图片附件）
  // ===========================================================================

  static final RegExp _mediaDirectiveRe = RegExp(
    r'^\s*\[(SEND_FILE|SEND_IMAGE)\s*[:：]\s*(.+?)\s*\]\s*$',
    caseSensitive: false,
  );

  /// 从助手回复中提取 `[SEND_FILE: path]` / `[SEND_IMAGE: path]` 指令，并从正文中剥离。
  static ({String text, List<({bool isImage, String path})> directives})
      extractMediaDirectives(String reply) {
    final keptLines = <String>[];
    final directives = <({bool isImage, String path})>[];
    for (final line in const LineSplitter().convert(reply)) {
      final m = _mediaDirectiveRe.firstMatch(line);
      if (m != null) {
        final kind = m.group(1)!.toUpperCase();
        var rawPath = m.group(2)!.trim();
        // 容忍模型把路径包在反引号或引号里
        if (rawPath.length >= 2 &&
            ((rawPath.startsWith('`') && rawPath.endsWith('`')) ||
                (rawPath.startsWith('"') && rawPath.endsWith('"')) ||
                (rawPath.startsWith("'") && rawPath.endsWith("'")))) {
          rawPath = rawPath.substring(1, rawPath.length - 1).trim();
        }
        if (rawPath.isNotEmpty) {
          directives.add((isImage: kind == 'SEND_IMAGE', path: rawPath));
        }
      } else {
        keptLines.add(line);
      }
    }
    final cleaned = keptLines.join('\n').trim();
    return (text: cleaned, directives: directives);
  }

  /// 将模型给出的相对/绝对路径安全解析到 [workspaceRoot] 内（防目录穿越）。
  static String? resolveWorkspaceFilePath(
    String workspaceRoot,
    String rawPath,
  ) {
    final root = workspaceRoot
        .trim()
        .replaceAll('\\', '/')
        .replaceAll(RegExp(r'/+$'), '');
    if (root.isEmpty) return null;
    final p = rawPath.trim().replaceAll('\\', '/');
    if (p.isEmpty || p.contains('\u0000')) return null;

    final combined = p.startsWith('/') ? p : '$root/$p';
    final segs = <String>[];
    for (final s in combined.split('/')) {
      if (s.isEmpty || s == '.') continue;
      if (s == '..') {
        if (segs.isEmpty) return null;
        segs.removeLast();
      } else {
        segs.add(s);
      }
    }
    final normalized = '/${segs.join('/')}';
    if (normalized == root || !normalized.startsWith('$root/')) {
      return null;
    }
    return normalized;
  }

  /// 接收通道入站消息，按会话 ID 串行排队交由 Agent 处理。
  Future<void> _onInbound(BotInboundMessage msg) {
    if (msg.channel == ContractBot.channelWechatClaw) {
      unawaited(
        recordWechatCareTarget(
          peerId: msg.peerId,
          contextToken: msg.contextToken,
        ),
      );
    }
    final sid = storageSessionIdFor(msg);
    final prev = _sessionChains[sid] ?? Future<void>.value();
    final next = prev.catchError((_) {}).then((_) => _processInbound(msg));
    _sessionChains[sid] = next;
    return next;
  }

  /// 执行单条入站消息的 Agent 推理，并将回复文本或媒体指令发回原通道。
  Future<void> _processInbound(BotInboundMessage msg) async {
    final runner = agentRunner ?? _defaultAgentRunner;
    final out = await runner(msg);
    if (out.approvalDenied) {
      await _replyApprovalDenied(msg, 'E_APPROVAL_REQUIRED');
      return;
    }
    final parsed = extractMediaDirectives(out.reply);
    if (parsed.text.isNotEmpty) {
      await _replyText(msg, parsed.text);
    }
    if (parsed.directives.isNotEmpty) {
      await _replyMediaDirectives(msg, parsed.directives);
    }
  }

  /// 读取工作区内的目标文件或图片，并通过微信 ClawBot 通道回发。
  Future<void> _replyMediaDirectives(
    BotInboundMessage msg,
    List<({bool isImage, String path})> directives,
  ) async {
    if (msg.channel != ContractBot.channelWechatClaw || _wechatClaw == null) {
      return;
    }
    final ws = await resolveDefaultWorkspace(AgentBridge());
    if (ws == null) {
      await _replyText(msg, 'Не удалось отправить файл: рабочая область по умолчанию временно недоступна.');
      return;
    }
    const ch = DeviceChannelClient();
    for (final d in directives) {
      final resolved = resolveWorkspaceFilePath(ws, d.path);
      if (resolved == null) {
        await _replyText(msg, 'Не удалось отправить «${d.path}»: разрешено отправлять только файлы из рабочей области.');
        continue;
      }
      final raw = await ch.call('fs.readBytes', <String, Object?>{
        'path': resolved,
      });
      final err = errorOf(raw);
      if (err != null) {
        await _replyText(msg, 'Не удалось прочитать файл «${d.path}»: $err');
        continue;
      }
      final dynamic rawBytes = raw['bytes'];
      final List<int> bytes;
      if (rawBytes is Uint8List) {
        bytes = rawBytes;
      } else if (rawBytes is List) {
        bytes = rawBytes.cast<int>();
      } else {
        await _replyText(msg, 'Не удалось прочитать файл «${d.path}»: бинарное содержимое не получено.');
        continue;
      }
      final fileName = resolved.split('/').last;
      final res = d.isImage
          ? await _wechatClaw!.sendImage(
              peerId: msg.peerId,
              bytes: bytes,
              contextToken: msg.contextToken,
            )
          : await _wechatClaw!.sendFile(
              peerId: msg.peerId,
              fileName: fileName,
              bytes: bytes,
              contextToken: msg.contextToken,
            );
      if (!res.ok) {
        await _replyText(
          msg,
          'Не удалось отправить ${d.isImage ? 'изображение' : 'файл'} «$fileName»: ${res.error ?? 'неизвестная ошибка'}',
        );
      }
    }
  }

  /// 将文本回复路由到对应的机器人通道发送。
  Future<void> _replyText(BotInboundMessage msg, String text) async {
    switch (msg.channel) {
      case ContractBot.channelFeishu:
        await _feishu?.sendText(
          chatType: msg.chatType,
          peerId: msg.peerId,
          replyToMessageId: msg.messageId,
          text: text,
        );
      case ContractBot.channelQqOfficial:
        await _qqOfficial?.sendText(
          chatType: msg.chatType,
          peerId: msg.peerId,
          replyToMessageId: msg.messageId,
          text: text,
        );
      case ContractBot.channelWechatClaw:
        await _wechatClaw?.sendText(
          peerId: msg.peerId,
          contextToken: msg.contextToken,
          text: text,
        );
      default:
        await _oneBot?.sendText(
          chatType: msg.chatType,
          peerId: msg.peerId,
          text: text,
        );
    }
  }

  /// 向原通道记录或回复因需要手机审批而被拒绝的提示。
  Future<void> _replyApprovalDenied(
    BotInboundMessage msg,
    String reasonCode,
  ) async {
    switch (msg.channel) {
      case ContractBot.channelFeishu:
        await _feishu?.recordApprovalDenied(
          chatType: msg.chatType,
          peerId: msg.peerId,
          replyToMessageId: msg.messageId,
          reasonCode: reasonCode,
        );
      case ContractBot.channelQqOfficial:
        await _qqOfficial?.recordApprovalDenied(
          chatType: msg.chatType,
          peerId: msg.peerId,
          replyToMessageId: msg.messageId,
          reasonCode: reasonCode,
        );
      case ContractBot.channelWechatClaw:
        await _wechatClaw?.recordApprovalDenied(
          peerId: msg.peerId,
          contextToken: msg.contextToken,
          reasonCode: reasonCode,
        );
      default:
        _oneBot?.recordApprovalDenied(msg: msg, code: reasonCode);
        await _oneBot?.sendText(
          chatType: msg.chatType,
          peerId: msg.peerId,
          text: 'Для этого действия требовалось подтверждение на телефоне; действие отклонено ($reasonCode)',
        );
    }
  }

  /// 将 `BotInboundMessage.heraclesSessionId` 转为单层文件名安全的会话 ID
  /// （`SessionStore` 存放在 `<默认工作区>/.heracles/sessions/<sid>.jsonl`，不能含 `/`）。
  static String storageSessionIdFor(BotInboundMessage msg) =>
      msg.heraclesSessionId.replaceAll(RegExp(r'[^0-9A-Za-z_-]'), '-');

  /// 机器人任务窗口在默认工作区侧边栏里的展示标题。
  static String sessionTitleFor(BotInboundMessage msg) {
    final prefix = switch (msg.channel) {
      ContractBot.channelWechatClaw => tr('微信 ClawBot'),
      ContractBot.channelFeishu => tr('飞书机器人'),
      ContractBot.channelQqOfficial => tr('QQ 官方机器人'),
      _ => tr('QQ 机器人'),
    };
    final scope = trIfNeeded(msg.chatType == BotChatType.group ? '群聊' : '私聊');
    return '$prefix · $scope';
  }

  /// 默认机器人 Agent 执行器，负责会话初始化、审批挂起通知与回复收集。
  Future<({String reply, bool approvalDenied})> _defaultAgentRunner(
    BotInboundMessage msg,
  ) async {
    final settings = (await SettingsController.load()).value;
    if (settings.effectiveProvider == null) {
      return (reply: 'Сначала настройте доступную модель и API Key в параметрах Heracles.', approvalDenied: false);
    }
    // 机器人聊天的任务窗口默认固定在「默认工作区」（app-workspace），
    // 确保通过微信/飞书/QQ 下发的写文件等指令全部落在默认工作区中。
    final ws = await resolveDefaultWorkspace(AgentBridge());
    if (ws == null) {
      return (reply: 'Рабочая область по умолчанию временно недоступна. Откройте Heracles, чтобы инициализировать её.', approvalDenied: false);
    }

    final store = SessionStore(workspaceRoot: ws);
    final sid = storageSessionIdFor(msg);
    await store.ensureSession(sid, sessionTitleFor(msg));

    final botContextHint = msg.channel == ContractBot.channelWechatClaw
        ? '[Инструкция для диалога с ботом WeChat (не повторяйте её):'
            '1. Продолжайте диалог с учётом контекста и не представляйтесь заново в каждом ответе;'
            '2. Если пользователь просит отправить файл из рабочей области (.html/.pdf/.txt/.zip и т. п.) или изображение (.png/.jpg/.webp), '
            'убедитесь, что файл сохранён в рабочей области, затем добавьте в конце ответа отдельную строку `[SEND_FILE: относительный_путь_к_файлу]` '
            'или `[SEND_IMAGE: относительный_путь_к_изображению]` (можно несколько строк); система отправит файл или изображение в WeChat, '
            'не вставляйте большие фрагменты кода целиком в сообщение чата.]'
        : '';

    final bridge = AgentBridge();
    final askGate = LocalAskGate();
    askGate.seedAllowed(await bridge.alwaysAllowedTools());
    askGate.confirmMode = settings.confirmMode;
    askGate.onAlwaysAllow = (tool) async {
      final prefs = await SharedPreferences.getInstance();
      final list = prefs.getStringList('heracles.approvals')?.toSet() ?? <String>{};
      if (list.add(tool)) {
        await prefs.setStringList('heracles.approvals', list.toList());
      }
    };

    final executor = LocalAgentExecutor(
      workspacePath: ws,
      settings: settings,
      sessionStore: store,
      // 审批通过手机通知栏（允许一次/拒绝）与 App 内全局弹窗共同完成，
      // 5 分钟无人确认仍严格 fail-closed 拒绝（不静默提权）。
      askGate: askGate,
      extraContextBlock: botContextHint,
    );

    final channelLabel = switch (msg.channel) {
      ContractBot.channelWechatClaw => 'WeChat',
      ContractBot.channelFeishu => 'Feishu',
      ContractBot.channelQqOfficial => 'QQ',
      _ => 'Бот',
    };

    final buf = StringBuffer();
    String? finalText;
    var denied = false;
    final runCallIds = <String>{};
    final phoneCap = const DevicePhoneAutomationCapability();

    final handle = await executor.run(
      request: msg.text,
      sessionId: sid,
    );
    final sub = handle.events.listen((ev) {
      if (ev.type == 'finished' &&
          ev.finalText != null &&
          ev.finalText!.trim().isNotEmpty) {
        finalText = ev.finalText;
      } else if (ev.type == 'step_delta' && ev.delta != null) {
        buf.write(ev.delta);
      } else if (ev.type == AgentEvent.kApprovalRequired) {
        final rawId = (ev.callId ?? '').trim();
        final callId = rawId.isEmpty
            ? 'bot-${DateTime.now().millisecondsSinceEpoch}'
            : rawId;
        runCallIds.add(callId);
        _pendingApprovalGates[callId] = askGate;

        final tool = (ev.tool ?? 'действие инструмента').trim();
        final argsMap = ev.args;
        final argsPreview = (argsMap == null || argsMap.isEmpty)
            ? ''
            : argsMap.entries.map((e) => '${e.key}: ${e.value}').join('\n');
        final risk = (ev.reason ?? ev.message ?? 'для продолжения требуется ваше подтверждение').trim();
        final note = ev.message?.trim();

        pendingApproval.value = BotApprovalRequest(
          callId: callId,
          tool: tool,
          argsPreview: argsPreview,
          risk: risk,
          note: note,
          workspaceInside: ev.workspaceInside ?? true,
          channelLabel: channelLabel,
        );

        final notifyBody = risk.isEmpty
            ? 'Запрошено выполнение действия $tool. Откройте Heracles через уведомление или подтвердите действие кнопкой ниже.'
            : '$tool：$risk';
        unawaited(phoneCap.notifyApproval(
          callId: callId,
          title: 'Требуется подтверждение: $channelLabel',
          body: notifyBody,
        ));
        unawaited(_replyText(
          msg,
          '⏳ Подтвердите действие «$tool» на телефоне. Отправлено уведомление; запрос действует 5 минут.',
        ));
      } else if (ev.type == AgentEvent.kApprovalClosed) {
        final cid = (ev.callId ?? '').trim();
        if (cid.isNotEmpty) {
          _pendingApprovalGates.remove(cid);
          if (pendingApproval.value?.callId == cid) {
            pendingApproval.value = null;
          }
          unawaited(phoneCap.clearApprovalNotification());
        }
      } else if (ev.type == 'blocked' || ev.type == 'approval_denied') {
        denied = true;
      }
    });
    try {
      final res = await handle.result;
      if (res.failureReason != null && res.failureReason!.trim().isNotEmpty) {
        return (reply: 'Не удалось выполнить действие: ${res.failureReason}', approvalDenied: denied);
      }
      final text = (finalText ?? buf.toString()).trim();
      return (
        reply: text.isEmpty ? 'Готово.' : text,
        approvalDenied: denied && text.isEmpty,
      );
    } catch (e) {
      return (reply: 'Ошибка при выполнении: $e', approvalDenied: false);
    } finally {
      await sub.cancel();
      for (final cid in runCallIds) {
        _pendingApprovalGates.remove(cid);
        if (pendingApproval.value?.callId == cid) {
          pendingApproval.value = null;
        }
      }
      if (runCallIds.isNotEmpty) {
        unawaited(phoneCap.clearApprovalNotification());
      }
    }
  }

  /// 解析机器人默认使用的「默认工作区」（内置 `app-workspace`）。
  ///
  /// 优先调用 [AgentBridge.ensureAppWorkspace] 获取或创建默认工作区；
  /// 不优先取其他用户工作区，保证机器人写文件等操作稳定落在默认工作区。
  static Future<String?> resolveDefaultWorkspace(AgentBridge bridge) async {
    try {
      final app = await bridge.ensureAppWorkspace();
      final appPath = (app?['path'] as String?)?.trim() ?? '';
      if (appPath.isNotEmpty) return appPath;
    } catch (_) {
      // 兜底从工作区登记表里找默认工作区
    }
    try {
      final list = await bridge.listWorkspaces();
      for (final m in list) {
        final p = (m['path'] as String?)?.trim() ?? '';
        final id = (m['id'] as String?)?.trim() ?? '';
        final name = (m['name'] as String?)?.trim() ?? '';
        final isApp = m['isAppWorkspace'] == true ||
            m['isDefault'] == true ||
            id == 'app' ||
            name == 'Рабочая область по умолчанию' ||
            name == '默认工作区' ||
            p.endsWith('/app-workspace') ||
            p.endsWith(r'\app-workspace');
        if (isApp && p.isNotEmpty) return p;
      }
    } catch (_) {}
    return null;
  }

  /// 停止所有活跃连接器（不销毁 ChangeNotifier，便于生命周期/测试复用）。
  Future<void> stopAll() async {
    _wechatCareTimer?.cancel();
    _wechatCareTimer = null;
    await _feishu?.stop();
    await _qqOfficial?.stop();
    await _wechatClaw?.stop();
    await _oneBot?.stop();
    _feishu = null;
    _qqOfficial = null;
    _wechatClaw = null;
    _oneBot = null;
  }

  /// 释放生命周期监听、取消订阅并停止所有活跃连接器。
  @override
  void dispose() {
    _lifecycle?.dispose();
    for (final s in _subs) {
      unawaited(s.cancel());
    }
    unawaited(stopAll());
    super.dispose();
  }
}
