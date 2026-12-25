// Copyright (C) 2026 The Heracles Authors
// SPDX-License-Identifier: GPL-3.0
//
// **App 设置读写宿主实现**（对接 [SettingsController] 与 [ImageGenConfigService]）。
//
// · 覆盖全部非密钥设置：外观、主题、语言、字号、简洁模式、玻璃效果、步骤详略、
//   思考档位、忙碌发送、最大轮数、记忆、多智能体、桌面宠物、开发者模式、
//   决策入口、费用提醒阈值、隐私脱敏、自签证书、权限档位、确认方式、
//   默认提供商/模型、生图模型开关与模型名。
// · 严禁读取/修改任何 API Key / Token。
library;

import 'dart:convert';

import 'package:heracles_backend/heracles_backend.dart';

import '../models/settings.dart';
import 'image_gen_config_service.dart';
import 'settings_controller.dart';

class DeviceSettingsCapability implements SettingsCapability {
  DeviceSettingsCapability({
    this.controller,
    ImageGenConfigService? imageGenService,
  }) : _imageGenService = imageGenService ?? ImageGenConfigService.instance;

  final SettingsController? controller;
  final ImageGenConfigService _imageGenService;

  SettingsController? get _ctrl => controller ?? SettingsController.activeInstance;

  T? _parseEnum<T extends Enum>(List<T> values, dynamic raw) {
    final s = raw?.toString().trim().toLowerCase() ?? '';
    if (s.isEmpty) return null;
    for (final v in values) {
      if (v.name.toLowerCase() == s) return v;
    }
    return null;
  }

  bool? _parseBool(dynamic raw) {
    if (raw is bool) return raw;
    final s = raw?.toString().trim().toLowerCase() ?? '';
    if (s == 'true' || s == '1' || s == 'on' || s == 'yes') return true;
    if (s == 'false' || s == '0' || s == 'off' || s == 'no') return false;
    return null;
  }

  double? _parseDouble(dynamic raw) {
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw?.toString().trim() ?? '');
  }

  int? _parseInt(dynamic raw) {
    if (raw is int) return raw;
    if (raw is num) return raw.toInt();
    return int.tryParse(raw?.toString().trim() ?? '');
  }

  @override
  Future<CapabilityResult> listSettings() async {
    final ctrl = _ctrl;
    if (ctrl == null) {
      return const CapabilityFailure('В текущем окружении не подключён контроллер настроек');
    }
    final s = ctrl.value;
    await _imageGenService.load();
    final img = _imageGenService.config;
    final data = <String, dynamic>{
      'appearance': {'value': s.appearance.name, 'options': AppAppearance.values.map((e) => e.name).toList()},
      'theme_style': {'value': s.themeStyle.name, 'options': AppThemeStyle.values.map((e) => e.name).toList()},
      'language': {'value': s.language.name, 'options': AppLanguage.values.map((e) => e.name).toList()},
      'model_output_language': {'value': s.modelOutputLanguage.name, 'options': AppLanguage.values.map((e) => e.name).toList()},
      'font_size': {'value': s.fontSize, 'range': '12..20'},
      'step_detail': {'value': s.stepDetail.name, 'options': StepDetail.values.map((e) => e.name).toList()},
      'reasoning_level': {'value': s.reasoningLevel.name, 'options': ReasoningLevel.values.map((e) => e.name).toList()},
      'busy_send': {'value': s.busySend.name, 'options': BusySendBehavior.values.map((e) => e.name).toList()},
      'glass_effect': {'value': s.glassEffect, 'type': 'bool'},
      'minimal_mode': {'value': s.minimalMode, 'type': 'bool'},
      'max_turns': {'value': s.maxTurns, 'type': 'int (0=по умолчанию)'},
      'memory_global_enabled': {'value': s.memoryGlobalEnabled, 'type': 'bool'},
      'memory_pooling': {'value': s.memoryPooling, 'type': 'bool'},
      'multi_agent_enabled': {'value': s.multiAgentEnabled, 'type': 'bool'},
      'multi_agent_direct_chat_enabled': {'value': s.multiAgentDirectChatEnabled, 'type': 'bool'},
      'sub_agent_max_depth': {'value': s.subAgentMaxDepthOverride, 'type': 'int?'},
      'sub_agent_max_parallel': {'value': s.subAgentMaxParallelOverride, 'type': 'int?'},
      'pet_enabled': {'value': s.petEnabled, 'type': 'bool'},
      'pet_style_id': {'value': s.petStyleId, 'type': 'string'},
      'decision_entry_enabled': {'value': s.decisionEntryEnabled, 'type': 'bool'},
      'session_budget_alert_cny': {'value': s.sessionBudgetAlertCny, 'type': 'number (>=0)'},
      'active_provider_id': {
        'value': s.activeProviderId,
        'options': s.providers.map((p) => '${p.id} (${p.name})').toList(),
      },
      'active_model': {'value': s.effectiveProvider?.model},
      'image_gen_enabled': {'value': img.enabled, 'type': 'bool'},
      'image_gen_reuse_active_provider': {'value': img.reuseActiveProvider, 'type': 'bool'},
      'image_gen_model': {'value': img.model, 'type': 'string'},
      // 安全/权限敏感键（变更时需用户审批确认）：
      'permission': {'value': s.permission.name, 'options': PermissionMode.values.map((e) => e.name).toList(), 'sensitive': true},
      'confirm_mode': {'value': s.confirmMode.name, 'options': ConfirmMode.values.map((e) => e.name).toList(), 'sensitive': true},
      'developer_mode': {'value': s.developerMode, 'type': 'bool', 'sensitive': true},
      'allow_self_signed_certs': {'value': s.allowSelfSignedCerts, 'type': 'bool', 'sensitive': true},
      'privacy_redact_enabled': {'value': s.privacyRedactEnabled, 'type': 'bool', 'sensitive': true},
    };
    return CapabilitySuccess(const JsonEncoder.withIndent('  ').convert(data));
  }

  @override
  Future<CapabilityResult> updateSetting({
    required String key,
    required dynamic value,
  }) async {
    final k = key.trim();
    if (isSecretSettingKey(k)) {
      return const CapabilityFailure('Чтение и изменение API Key / Token и других секретов через диалог запрещено');
    }
    final ctrl = _ctrl;
    if (ctrl == null) {
      return const CapabilityFailure('В текущем окружении не подключён контроллер настроек');
    }

    switch (k) {
      case 'appearance':
        final v = _parseEnum(AppAppearance.values, value);
        if (v == null) return CapabilityFailure('Недопустимое значение параметра appearance: $value');
        await ctrl.setAppearance(v);
        return CapabilitySuccess('Внешний вид переключён: ${v.name}');
      case 'theme_style':
        final v = _parseEnum(AppThemeStyle.values, value);
        if (v == null) return CapabilityFailure('Недопустимое значение параметра theme_style: $value');
        await ctrl.setThemeStyle(v);
        return CapabilitySuccess('Стиль темы изменён: ${v.name}');
      case 'language':
        final v = _parseEnum(AppLanguage.values, value);
        if (v == null) return CapabilityFailure('Недопустимое значение параметра language: $value (поддерживаются zh / en)');
        await ctrl.setLanguage(v);
        return CapabilitySuccess('Язык интерфейса изменён: ${v.name}');
      case 'model_output_language':
        final v = _parseEnum(AppLanguage.values, value);
        if (v == null) return CapabilityFailure('Недопустимое значение языка ответов модели: $value');
        await ctrl.setModelOutputLanguage(v);
        return CapabilitySuccess('Язык ответов модели изменён: ${v.name}');
      case 'font_size':
        final v = _parseDouble(value);
        if (v == null) return CapabilityFailure('Недопустимый размер шрифта: $value');
        final clamped = v.clamp(12.0, 20.0);
        await ctrl.setFontSize(clamped);
        return CapabilitySuccess('Размер шрифта изменён: $clamped');
      case 'step_detail':
        final v = _parseEnum(StepDetail.values, value);
        if (v == null) return CapabilityFailure('Недопустимая детализация шагов: $value');
        await ctrl.setStepDetail(v);
        return CapabilitySuccess('Детализация шагов изменена: ${v.name}');
      case 'reasoning_level':
        final v = _parseEnum(ReasoningLevel.values, value);
        if (v == null) return CapabilityFailure('Недопустимый уровень рассуждений: $value');
        await ctrl.setReasoningLevel(v);
        return CapabilitySuccess('Уровень рассуждений изменён: ${v.name}');
      case 'busy_send':
        final v = _parseEnum(BusySendBehavior.values, value);
        if (v == null) return CapabilityFailure('Недопустимый режим отправки: $value');
        await ctrl.setBusySend(v);
        return CapabilitySuccess('Режим отправки при занятости изменён: ${v.name}');
      case 'glass_effect':
        final v = _parseBool(value);
        if (v == null) return CapabilityFailure('Ожидалось логическое значение, получено: $value');
        await ctrl.setGlassEffect(v);
        return CapabilitySuccess('Эффект матового стекла ${v ? 'включён' : 'выключен'}');
      case 'minimal_mode':
        final v = _parseBool(value);
        if (v == null) return CapabilityFailure('Ожидалось логическое значение, получено: $value');
        await ctrl.setMinimalMode(v);
        return CapabilitySuccess('Упрощённый режим ${v ? 'включён' : 'выключен'}');
      case 'max_turns':
        final v = _parseInt(value);
        if (v == null || v < 0) return CapabilityFailure('Недопустимое число ходов: $value');
        await ctrl.setMaxTurns(v);
        return CapabilitySuccess('Максимальное число ходов: $v');
      case 'memory_global_enabled':
        final v = _parseBool(value);
        if (v == null) return CapabilityFailure('Ожидалось логическое значение, получено: $value');
        await ctrl.setMemoryGlobalEnabled(v);
        return CapabilitySuccess('Глобальная память ${v ? 'включена' : 'выключена'}');
      case 'memory_pooling':
        final v = _parseBool(value);
        if (v == null) return CapabilityFailure('Ожидалось логическое значение, получено: $value');
        await ctrl.setMemoryPooling(v);
        return CapabilitySuccess('Объединение памяти ${v ? 'включено' : 'выключено'}');
      case 'multi_agent_enabled':
        final v = _parseBool(value);
        if (v == null) return CapabilityFailure('Ожидалось логическое значение, получено: $value');
        await ctrl.setMultiAgentEnabled(v);
        return CapabilitySuccess('Совместная работа агентов ${v ? 'включена' : 'выключена'}');
      case 'multi_agent_direct_chat_enabled':
        final v = _parseBool(value);
        if (v == null) return CapabilityFailure('Ожидалось логическое значение, получено: $value');
        await ctrl.setMultiAgentDirectChatEnabled(v);
        return CapabilitySuccess('Прямой чат с дочерними агентами ${v ? 'включён' : 'выключен'}');
      case 'sub_agent_max_depth':
        final v = value == null ? null : _parseInt(value);
        await ctrl.setSubAgentMaxDepth(v);
        return CapabilitySuccess('Максимальная глубина дочерних агентов: ${v ?? 'по умолчанию'}');
      case 'sub_agent_max_parallel':
        final v = value == null ? null : _parseInt(value);
        await ctrl.setSubAgentMaxParallel(v);
        return CapabilitySuccess('Максимальное число параллельных дочерних агентов: ${v ?? 'по умолчанию'}');
      case 'pet_enabled':
        final v = _parseBool(value);
        if (v == null) return CapabilityFailure('Ожидалось логическое значение, получено: $value');
        await ctrl.setPetEnabled(v);
        return CapabilitySuccess('Настольный питомец ${v ? 'показан' : 'скрыт'}');
      case 'pet_style_id':
        final v = value?.toString().trim() ?? '';
        if (v.isEmpty) return const CapabilityFailure('pet_style_id не может быть пустым');
        await ctrl.setPetStyleId(v);
        return CapabilitySuccess('Стиль настольного питомца изменён: $v');
      case 'decision_entry_enabled':
        final v = _parseBool(value);
        if (v == null) return CapabilityFailure('Ожидалось логическое значение, получено: $value');
        await ctrl.setDecisionEntryEnabled(v);
        return CapabilitySuccess('Кнопка решений в верхней панели ${v ? 'показана' : 'скрыта'}');
      case 'session_budget_alert_cny':
        final v = _parseDouble(value);
        if (v == null || v < 0) {
          return CapabilityFailure('Недопустимый порог расходов сеанса: $value');
        }
        await ctrl.setSessionBudgetAlertCny(v);
        return CapabilitySuccess('Порог уведомления о расходах сеанса: ¥$v');
      case 'active_provider_id':
        final id = value?.toString().trim() ?? '';
        final found = ctrl.value.providers.any((p) => p.id == id);
        if (!found) return CapabilityFailure('Поставщик с идентификатором $id не найден');
        await ctrl.setActiveProvider(id);
        return CapabilitySuccess('Текущий поставщик изменён: $id');
      case 'active_model':
        final model = value?.toString().trim() ?? '';
        final active = ctrl.value.effectiveProvider;
        if (active == null) return const CapabilityFailure('Нет активного поставщика');
        if (model.isEmpty) return const CapabilityFailure('Название модели не может быть пустым');
        await ctrl.setProviderModel(active.id, model);
        return CapabilitySuccess('Текущая модель изменена: $model');
      case 'image_gen_enabled':
        final v = _parseBool(value);
        if (v == null) return CapabilityFailure('Ожидалось логическое значение, получено: $value');
        await _imageGenService.load();
        await _imageGenService.save(_imageGenService.config.copyWith(enabled: v));
        return CapabilitySuccess('Генерация изображений ${v ? 'включена' : 'выключена'}');
      case 'image_gen_reuse_active_provider':
        final v = _parseBool(value);
        if (v == null) return CapabilityFailure('Ожидалось логическое значение, получено: $value');
        await _imageGenService.load();
        await _imageGenService.save(
          _imageGenService.config.copyWith(reuseActiveProvider: v),
        );
        return CapabilitySuccess('Повторное использование ключа поставщика для генерации изображений ${v ? 'включено' : 'выключено'}');
      case 'image_gen_model':
        final model = value?.toString().trim() ?? '';
        await _imageGenService.load();
        await _imageGenService.save(_imageGenService.config.copyWith(model: model));
        return CapabilitySuccess('Модель генерации изображений: $model');
      case 'permission':
        final v = _parseEnum(PermissionMode.values, value);
        if (v == null) return CapabilityFailure('Недопустимый уровень доступа: $value');
        await ctrl.setPermission(v);
        return CapabilitySuccess('Уровень доступа изменён: ${v.name}');
      case 'confirm_mode':
        final v = _parseEnum(ConfirmMode.values, value);
        if (v == null) return CapabilityFailure('Недопустимый режим подтверждения: $value');
        await ctrl.setConfirmMode(v);
        return CapabilitySuccess('Режим подтверждения изменён: ${v.name}');
      case 'developer_mode':
        final v = _parseBool(value);
        if (v == null) return CapabilityFailure('Ожидалось логическое значение, получено: $value');
        await ctrl.setDeveloperMode(v);
        return CapabilitySuccess('Режим разработчика ${v ? 'включён' : 'выключен'}');
      case 'allow_self_signed_certs':
        final v = _parseBool(value);
        if (v == null) return CapabilityFailure('Ожидалось логическое значение, получено: $value');
        await ctrl.setAllowSelfSignedCerts(v);
        return CapabilitySuccess('Самоподписанные сертификаты локальной сети ${v ? 'разрешены' : 'запрещены'}');
      case 'privacy_redact_enabled':
        final v = _parseBool(value);
        if (v == null) return CapabilityFailure('Ожидалось логическое значение, получено: $value');
        await ctrl.setPrivacyRedactEnabled(v);
        return CapabilitySuccess('Локальное скрытие личных данных ${v ? 'включено' : 'выключено'}');
      default:
        return CapabilityFailure('Неподдерживаемый параметр: $k. Сначала вызовите list_settings, чтобы узнать допустимые ключи.');
    }
  }
}
