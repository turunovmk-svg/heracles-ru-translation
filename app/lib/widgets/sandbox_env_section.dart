// Copyright (C) 2026 The Heracles Authors
// SPDX-License-Identifier: GPL-3.0
//
// **V0.4 沙箱环境区**（2026-11-02，对应 #3/T0）。
//
// 数据全部来自真实通道（`SandboxService.envProfile / installEnv / uninstallEnv /
// detectProjectEnv`，契约见 docs/INTERFACE.md §N15）：
//   · 隔离档位：只有 process(L1) 已实现；container/vm 必须显示「未实现」+ note，
//     **禁止画成可用、禁止给安装按钮**；
//   · 网络策略：whitelistOnly / allowAllOutbound 如实展示；riskLevel=high 打风险标；
//     riskNote 必须以俄语展示，并保留"策略级、非硬隔离"的安全边界；
//   · **已安装环境**（2026-12-03 用户重新定义）：
//       「沙箱可以装载任意环境，每一次的安装记录，就是这个环境安装了就会显示在
//        这个已安装环境里面。这是一个列表，右侧可以点击移除。意思是**不要在这里
//        显示没有安装的环境**。」
//     ⇒ 列表只列**已安装**的（profile.envs，探测为主）；未安装的只在「+ 安装环境」
//       弹层里出现（那是安装入口，不是"已安装"列表）。
//   · 安装/卸载走真实 API；进行中禁用防连点；失败显示 error/message 人话，
//     **绝不显示成功**；verifiedVersion==null 显示「未校验」，不编版本；
//   · 降级：envProfile 抛异常/通道未实现 ⇒「当前版本不支持环境管理」+ 原因，
//     不返回假数据、不画假开关；
//   · 项目识别：detectProjectEnv 空结果 ⇒「认不出项目类型」，不猜命令。

import 'package:flutter/material.dart';

import '../i18n/l10n.dart';
import '../services/sandbox_service.dart';
import '../services/friendly_error.dart';
import '../theme/app_theme.dart';
import '../theme/cupertino_kit.dart';
import 'bw_approval.dart';

/// 5 个配方（与 backend sandbox 的 recipe 名逐字一致）。
const List<String> kSandboxEnvRecipes = <String>[
  'node',
  'python3',
  'deno',
  'bun',
  'go',
];

class SandboxEnvSection extends StatefulWidget {
  const SandboxEnvSection({super.key, this.service});

  /// 可注入（测试用）；默认新建一个 SandboxService。
  final SandboxService? service;

  /// 创建沙箱环境区域的状态对象。
  @override
  State<SandboxEnvSection> createState() => _SandboxEnvSectionState();
}

class _SandboxEnvSectionState extends State<SandboxEnvSection> {
  late final SandboxService _service = widget.service ?? SandboxService();

  SandboxEnvProfile? _profile;
  String? _degrade;
  bool _loading = true;

  /// 正在安装/卸载的配方（按钮禁用 + 转圈）
  final Set<String> _busy = <String>{};

  /// 每个配方最近一次操作结果的人话（成功/失败都写这里）
  final Map<String, String> _notes = <String, String>{};

  /// 项目识别结果（空 = 认不出）
  List<String> _projectEnvs = const <String>[];

  /// 初始化状态并加载沙箱环境配置。
  @override
  void initState() {
    super.initState();
    _load();
  }

  /// 从通道拉取沙箱环境配置与项目识别结果，失败时进入降级提示。
  Future<void> _load() async {
    if (!mounted) return;
    setState(() {
      _loading = true;
      _degrade = null;
    });
    try {
      final p = await _service.envProfile();
      List<String> detected = const <String>[];
      try {
        detected = await _service.detectProjectEnv(const <String>[]);
      } catch (_) {
        // 识别失败不影响环境清单；空 = 认不出
        detected = const <String>[];
      }
      if (!mounted) return;
      setState(() {
        _profile = p;
        _projectEnvs = detected;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _degrade = _humanError(e);
        _loading = false;
      });
    }
  }

  /// 执行指定环境的安装或卸载，记录结果回执并刷新真实状态。
  Future<void> _run(String name, {required bool install}) async {
    if (_busy.contains(name)) return;
    setState(() => _busy.add(name));
    try {
      final r = install
          ? await _service.installEnv(name)
          : await _service.uninstallEnv(name);
      if (!mounted) return;
      setState(() {
        _notes[name] = _resultText(r, name: name, install: install);
      });
      final registryWarning = r.registryWarning;
      if (registryWarning != null && registryWarning.isNotEmpty && mounted) {
        setState(() => _notes[name] =
            '${_notes[name]}（${trUserMessage(registryWarning)}）');
      }
      // 成功/失败都重查一次真实状态（不乐观改 UI）
      await _load();
    } catch (e) {
      if (!mounted) return;
      setState(() => _notes[name] = _humanError(e));
    } finally {
      if (mounted) setState(() => _busy.remove(name));
    }
  }

  /// 结果人话：ok=false **绝不显示成功**；版本没校验就说「未校验」。
  static String _resultText(SandboxEnvInstallResult r,
      {required String name, required bool install}) {
    if (!r.ok) {
      final why = FriendlyError.format(r.error ?? r.message ?? 'Причина не указана').message;
      final operation =
          install ? 'Не удалось установить' : 'Не удалось удалить';
      return '$operation: $why';
    }
    final ver = r.verifiedVersion == null
        ? 'Версия не проверена'
        : 'Версия ${r.verifiedVersion}';
    final size = r.approxBytes > 0
        ? ' · примерно ${(r.approxBytes / (1024 * 1024)).toStringAsFixed(0)} МБ'
        : '';
    return '${install ? 'Установлено' : 'Удалено'}: $name · $ver$size';
  }

  /// 将通道或服务异常转换为可读的中文错误提示。
  static String _humanError(Object e) {
    final s = e.toString();
    // 通道未实现/未接通是"能力缺失"，不是用户操作错误
    if (s.contains('未知方法') || s.contains('MethodNotFound') || s.toLowerCase().contains('метод не поддерживается')) {
      return 'Эта версия не поддерживает управление окружением (канал envProfile не реализован)';
    }
    final safe = FriendlyError.format(s).message;
    if (s.contains('不存在') || s.toLowerCase().contains('не найден') || s.toLowerCase().contains('не существует') || s.contains('not found')) {
      return 'Служба окружения недоступна: $safe';
    }
    return 'Не удалось прочитать сведения об окружении: $safe';
  }

  /// Переводит известные части предупреждения, сохраняя смысл риска.
  /// Если остаётся непереведённый китайский текст, не показывает его пользователю.
  static String _riskNoteText(String source) {
    final text = source
        .replaceAll('允许自由出网', 'Разрешён свободный доступ в сеть')
        .replaceAll(
          'Agent 可能被提示注入外带数据',
          'агент может стать целью атаки с внедрением промпта, что может привести к утечке данных',
        )
        .replaceAll(
          '强制力为策略级（代理环境变量 + 包管理器配置 + DNS 约束），非硬隔离',
          'Ограничения действуют на уровне политик (переменные окружения прокси, настройки пакетного менеджера и ограничения DNS), а не жёсткой изоляции',
        )
        .replaceAll(
          '强制力为策略级，非硬隔离',
          'Ограничения действуют на уровне политик, а не жёсткой изоляции',
        );
    if (RegExp(r'[\u3400-\u9fff]').hasMatch(text)) {
      return 'Предупреждение: ограничения действуют на уровне политик, а не жёсткой изоляции. Дополнительные сведения о рисках не удалось перевести.';
    }
    return text;
  }

  /// 已安装的配方（**只列真实的**；未知名字不画成长假开关）。
  List<String> get _installed {
    final envs = _profile?.envs ?? const <String>[];
    return [
      for (final name in kSandboxEnvRecipes)
        if (envs.contains(name)) name,
    ];
  }

  /// 还没装的配方（只出现在「+ 安装环境」里）。
  List<String> get _installable {
    final envs = _profile?.envs ?? const <String>[];
    return [
      for (final name in kSandboxEnvRecipes)
        if (!envs.contains(name)) name,
    ];
  }

  /// 当前隔离档位已实现且未在加载时是否允许执行安装或移除操作。
  bool get _canAct =>
      (_profile?.tierImplemented ?? false) && !_loading;

  /// 弹出可安装环境选择底部抽屉并在选中后触发安装。
  Future<void> _openInstallSheet() async {
    if (!_canAct) return;
    final names = _installable;
    final picked = await showModalBottomSheet<String>(
      context: context,
      backgroundColor: Colors.transparent,
      isScrollControlled: true,
      shape: const RoundedRectangleBorder(),
      builder: (ctx) {
        final h = Hue.of(ctx);
        return BwSheetShell(
          onDismissRequest: () => Navigator.of(ctx).pop(),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(
                HSpace.lg, HSpace.sm, HSpace.lg, HSpace.lg),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(
                  tr('安装环境'),
                  style: TextStyle(
                      fontSize: kTitleSize,
                      fontWeight: FontWeight.w700,
                      color: h.text),
                ),
                const SizedBox(height: HSpace.md),
                if (names.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: HSpace.sm),
                    child: Text(
                      tr('全部环境都已安装'),
                      key: const Key('sandbox-env-install-empty'),
                      style: TextStyle(fontSize: kBodySize, color: h.textDim),
                    ),
                  )
                else
                  for (var i = 0; i < names.length; i++) ...[
                    if (i > 0) const SizedBox(height: 8),
                    BwActionCard(
                      key: Key('sandbox-env-install-${names[i]}'),
                      h: h,
                      icon: AppIcons.terminal,
                      label: names[i],
                      onTap: () => Navigator.of(ctx).pop(names[i]),
                    ),
                  ],
              ],
            ),
          ),
        );
      },
    );
    if (picked == null || !mounted) return;
    await _run(picked, install: true);
  }

  /// 构建沙箱环境管理区卡片（含隔离档位、网络策略、项目识别与已安装列表）。
  @override
  Widget build(BuildContext context) {
    final h = Hue.of(context);
    return Container(
      key: const Key('sandbox-env-section'),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: h.surfaceAlt,
        borderRadius: BorderRadius.circular(HRadius.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(AppIcons.terminal, size: 16, color: h.textDim),
              const SizedBox(width: 8),
              Text(tr('环境'),
                  style: TextStyle(
                      fontSize: kBodySize,
                      fontWeight: FontWeight.w600,
                      color: h.text)),
              const Spacer(),
              if (_loading)
                SizedBox(
                  width: 14,
                  height: 14,
                  child: CircularProgressIndicator(
                      strokeWidth: 2, color: h.textFaint),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (_degrade != null) ...[
            Text(
              'Эта версия не поддерживает управление окружением',
              key: const Key('sandbox-env-degrade'),
              style: TextStyle(
                  fontSize: kBodySize,
                  fontWeight: FontWeight.w600,
                  color: h.text),
            ),
            const SizedBox(height: 4),
            Text(_degrade!,
                style: TextStyle(
                    fontSize: kBodySize, height: 1.45, color: h.textFaint)),
          ] else if (_profile != null) ...[
            _isolationRow(h, _profile!),
            const SizedBox(height: 8),
            _networkRows(h, _profile!),
            const SizedBox(height: 8),
            _projectRow(h),
            const SizedBox(height: 12),
            // ---- 已安装环境（只有真装了的才在这里） ----
            Row(
              children: [
                Text(tr('已安装环境'),
                    style: TextStyle(
                        fontSize: kBodySize,
                        fontWeight: FontWeight.w600,
                        color: h.textDim)),
                const Spacer(),
                IconButton(
                  key: const Key('sandbox-env-install'),
                  tooltip: tr('安装环境'),
                  icon: const Icon(Icons.add, size: 20),
                  onPressed: _canAct ? _openInstallSheet : null,
                ),
              ],
            ),
            if (_installed.isEmpty)
              Padding(
                padding: const EdgeInsets.only(bottom: 4),
                child: Text(tr('还没有安装环境'),
                    key: const Key('sandbox-env-empty'),
                    style:
                        TextStyle(fontSize: kBodySize, color: h.textFaint)),
              )
            else
              for (final name in _installed) _installedRow(h, name),
            // 操作回执（安装失败/版本未校验等）—— 失败的环境不在上面列表里，
            // 但**必须**让人看见失败原因。
            for (final name in kSandboxEnvRecipes)
              if (_notes[name] != null) _noteRow(h, name),
          ],
        ],
      ),
    );
  }

  /// 构建隔离档位状态行及未实现说明。
  Widget _isolationRow(Hue h, SandboxEnvProfile p) {
    final implemented = p.tierImplemented && p.isolationTier == 'process';
    final tierText = implemented
        ? 'Реализовано (уровень L1, изоляция процесса)'
        : 'Не реализовано (${p.isolationTier})';
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: 76,
              child: Text(tr('隔离档位'),
                  style: TextStyle(fontSize: kBodySize, color: h.textDim)),
            ),
            Expanded(
              child: Text(
                tierText,
                key: const Key('sandbox-env-tier'),
                style: TextStyle(
                    fontSize: kBodySize,
                    fontWeight: FontWeight.w600,
                    color: implemented ? h.text : h.textFaint),
              ),
            ),
          ],
        ),
        if (!implemented && (p.tierNote ?? '').isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2, left: 76),
            child: Text(trUserMessage(p.tierNote!),
                key: const Key('sandbox-env-tier-note'),
                style: TextStyle(
                    fontSize: kBodySize, height: 1.4, color: h.textFaint)),
          ),
      ],
    );
  }

  /// 构建网络策略、高风险标识、白名单与代理信息行。
  Widget _networkRows(Hue h, SandboxEnvProfile p) {
    final mode = p.allowAllOutbound
        ? 'Свободный доступ в сеть (включён)'
        : (p.whitelistOnly ? 'Только белый список' : 'Без ограничений');
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SizedBox(
              width: 76,
              child: Text(tr('网络策略'),
                  style: TextStyle(fontSize: kBodySize, color: h.textDim)),
            ),
            Expanded(
              child: Text(mode,
                  key: const Key('sandbox-env-network'),
                  style: TextStyle(fontSize: kBodySize, color: h.text)),
            ),
            if (p.riskLevel == 'high')
              Container(
                key: const Key('sandbox-env-risk-badge'),
                padding:
                    const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                decoration: BoxDecoration(
                  color: h.accent.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(HRadius.sm),
                ),
                child: Text(tr('高风险'),
                    style: TextStyle(fontSize: kBodySize, color: h.accent)),
              ),
          ],
        ),
        Padding(
          padding: const EdgeInsets.only(top: 2, left: 76),
          child: Text(
            _riskNoteText(p.riskNote),
            key: const Key('sandbox-env-risk-note'),
            style:
                TextStyle(fontSize: kBodySize, height: 1.4, color: h.textFaint),
          ),
        ),
        if (p.hosts.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2, left: 76),
            child: Text(tr('白名单：{hosts}{more}', args: {'hosts': p.hosts.take(6).join(', '), 'more': p.hosts.length > 6 ? ' и ещё ${p.hosts.length}' : ''}),
                style: TextStyle(
                    fontSize: kBodySize, height: 1.4, color: h.textFaint)),
          ),
        if (p.proxy.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 2, left: 76),
            child: Text(tr('代理：{proxy}', args: {'proxy': p.proxy}),
                style: TextStyle(
                    fontSize: kBodySize, height: 1.4, color: h.textFaint)),
          ),
      ],
    );
  }

  /// 构建当前工作区的项目类型识别结果行。
  Widget _projectRow(Hue h) {
    final text = _projectEnvs.isEmpty
        ? 'Не удалось определить тип проекта (подходящие файлы не найдены)'
        : 'Обнаружено: ${_projectEnvs.join(', ')}';
    return Row(
      children: [
        SizedBox(
          width: 76,
          child: Text(tr('项目识别'),
              style: TextStyle(fontSize: kBodySize, color: h.textDim)),
        ),
        Expanded(
          child: Text(text,
              key: const Key('sandbox-env-project'),
              style: TextStyle(
                  fontSize: kBodySize,
                  color: _projectEnvs.isEmpty ? h.textFaint : h.text)),
        ),
      ],
    );
  }

  /// 构建单个已安装环境的状态行及移除操作按钮。
  Widget _installedRow(Hue h, String name) {
    final busy = _busy.contains(name);
    return Padding(
      key: Key('sandbox-env-$name'),
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: [
          Icon(AppIcons.check, size: 16, color: h.textDim),
          const SizedBox(width: HSpace.sm),
          SizedBox(
            width: 84,
            child:
                Text(name, style: TextStyle(fontSize: kBodySize, color: h.text)),
          ),
          Expanded(
            child: Text(
              'Установлено',
              key: Key('sandbox-env-$name-status'),
              style: TextStyle(fontSize: kBodySize, color: h.textDim),
            ),
          ),
          if (busy)
            const Padding(
              padding: EdgeInsets.symmetric(horizontal: 8),
              child: SizedBox(
                width: 14,
                height: 14,
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            )
          else
            TextButton(
              key: Key('sandbox-env-$name-remove'),
              onPressed: _canAct ? () => _run(name, install: false) : null,
              child: Text(tr('移除'),
                  style: TextStyle(
                      fontSize: kBodySize,
                      color: _canAct ? h.accent : h.textFaint)),
            ),
        ],
      ),
    );
  }

  /// 构建指定环境最近一次安装或移除操作的回执提示行。
  Widget _noteRow(Hue h, String name) {
    return Padding(
      padding: const EdgeInsets.only(left: 24, bottom: 2),
      child: Text(
        _notes[name]!,
        key: Key('sandbox-env-$name-note'),
        style: TextStyle(fontSize: kBodySize, height: 1.4, color: h.textFaint),
      ),
    );
  }
}
