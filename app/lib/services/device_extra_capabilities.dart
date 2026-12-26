// Copyright (C) 2026 The Heracles Authors
// SPDX-License-Identifier: GPL-3.0
//
// **Android / 媒体扩展能力宿主实现**（真实接入剪贴板与原生 TTS 播报）。
library;

import 'package:flutter/services.dart';
import 'package:heracles_backend/heracles_backend.dart';

import 'github_auth.dart';
import 'mcp_service.dart';
import 'session_store.dart';
import 'skills_service.dart';
import 'voice_tts.dart';

class DeviceAndroidMediaCapability implements AndroidMediaCapability {
  DeviceAndroidMediaCapability({VoiceTtsService? tts})
      : _tts = tts ?? VoiceTtsService.shared;

  final VoiceTtsService _tts;

  @override
  Future<CapabilityResult> clipboardRead() async {
    try {
      final data = await Clipboard.getData(Clipboard.kTextPlain);
      final text = data?.text ?? '';
      return CapabilitySuccess(text.isEmpty ? 'Буфер обмена пуст' : text);
    } catch (e) {
      return CapabilityFailure('Не удалось прочитать буфер обмена: $e');
    }
  }

  @override
  Future<CapabilityResult> clipboardWrite(String text) async {
    try {
      await Clipboard.setData(ClipboardData(text: text));
      return const CapabilitySuccess('Буфер обмена обновлён');
    } catch (e) {
      return CapabilityFailure('Не удалось записать в буфер обмена: $e');
    }
  }

  @override
  Future<CapabilityResult> ttsSpeak(String text) async {
    if (text.trim().isEmpty) return const CapabilityFailure('Текст для озвучивания не должен быть пустым');
    final ok = await _tts.speak(text);
    return ok
        ? const CapabilitySuccess('Озвучивание запущено')
        : const CapabilityFailure('Системное озвучивание TTS не удалось');
  }

  @override
  Future<CapabilityResult> readLogcat({String? tag, int tailLines = 80}) async =>
      const CapabilityFailure('Для чтения используйте logcat -d -t 80 в контролируемой оболочке');

  @override
  Future<CapabilityResult> shareFile(String path) async =>
      const CapabilityFailure('Чтобы отправить файл, используйте системную команду «Поделиться» в предпросмотре рабочей области');

  @override
  Future<CapabilityResult> openUrl(String url) async =>
      const CapabilityFailure('Откройте ссылку во встроенном браузере');

  @override
  Future<CapabilityResult> openFile(String path) async =>
      const CapabilityFailure('Откройте файл из списка файлов рабочей области');

  @override
  Future<CapabilityResult> listInstalledApps() async =>
      const CapabilityFailure('Требуется системное разрешение на запрос или pm list packages в контролируемой оболочке');

  @override
  Future<CapabilityResult> pickMedia() async =>
      const CapabilityFailure('Попросите пользователя выбрать изображение через «+ → Галерея» в поле ввода');

  @override
  Future<CapabilityResult> pickFile() async =>
      const CapabilityFailure('Попросите пользователя выбрать файл через «+ → Файл» в поле ввода');

  @override
  Future<CapabilityResult> extractVideoFrame(String videoPath, String outputPath) async =>
      const CapabilityFailure('Для извлечения кадров требуется ffmpeg в песочнице');

  @override
  Future<CapabilityResult> transcribeAudio(String audioPath) async =>
      const CapabilityFailure('Механизм офлайн-распознавания аудио пока не подключён к этому инструменту');

  @override
  Future<CapabilityResult> ocrImage(String imagePath) async =>
      const CapabilityFailure('Механизм офлайн-OCR пока не подключён; для распознавания можно передать изображение визуальной модели через view_image');
}

/// 生态管理真实宿主实现：对接 [SkillsService]、[McpService] 与 [GitHubAuth]。
class DeviceEcosystemCapability implements EcosystemCapability {
  DeviceEcosystemCapability({required this.workspaceRoot});

  final String workspaceRoot;

  SkillsService get _skills => SkillsService(workspace: workspaceRoot);
  McpService get _mcp => McpService();

  @override
  Future<CapabilityResult> listSkills() async {
    final snap = await _skills.listSkills();
    if (!snap.ok) {
      return CapabilityFailure(snap.error ?? 'Не удалось получить список навыков');
    }
    final all = snap.all;
    if (all.isEmpty) {
      return const CapabilitySuccess('Установленные навыки отсутствуют');
    }
    final lines = all
        .map((s) => '- ${s.name} [${s.enabled ? 'on' : 'off'}] ${s.description}')
        .toList();
    return CapabilitySuccess(lines.join('\n'));
  }

  @override
  Future<CapabilityResult> toggleSkill(String name, bool enabled) async {
    final r = await _skills.setSkillEnabled(name, enabled);
    return r.ok
        ? CapabilitySuccess('Навык $name ${enabled ? 'включён' : 'отключён'}')
        : CapabilityFailure(r.error ?? 'Не удалось изменить состояние навыка');
  }

  @override
  Future<CapabilityResult> removeSkill(String name) async {
    final r = await _skills.removeSkill(name);
    return r.ok
        ? CapabilitySuccess('Навык удалён: $name')
        : CapabilityFailure(r.error ?? 'Не удалось удалить навык');
  }

  @override
  Future<CapabilityResult> listMcpServers() async {
    final servers = await _mcp.listServers();
    if (servers.isEmpty) {
      return const CapabilitySuccess('Нет подключённых MCP-серверов');
    }
    final lines = servers
        .map((s) => '- ${s.name} (${s.transport}) ${s.url}')
        .toList();
    return CapabilitySuccess(lines.join('\n'));
  }

  @override
  Future<CapabilityResult> disconnectMcp(String name) async {
    final r = await _mcp.deleteServer(name);
    return r.ok
        ? CapabilitySuccess('Соединение с MCP-сервером разорвано: $name')
        : CapabilityFailure(r.error ?? 'Не удалось отключить MCP-сервер');
  }

  @override
  Future<CapabilityResult> listConnectedAccounts() async {
    final gh = GitHubAuth(clientId: '');
    final connected = await gh.isConnected();
    final login = connected ? await gh.readLogin() : '';
    return CapabilitySuccess(
      connected
          ? 'GitHub: подключён${login.isNotEmpty ? ' ($login)' : ''}'
          : 'GitHub: не подключён',
    );
  }

  @override
  Future<CapabilityResult> searchMarketplace(String query) async =>
      const CapabilityFailure('Интерфейс поиска в онлайн-каталоге плагинов не настроен');

  @override
  Future<CapabilityResult> listMcpResources(String serverName) async =>
      const CapabilityFailure('Протокол чтения ресурсов MCP пока не подключён');

  @override
  Future<CapabilityResult> readMcpResource(String serverName, String uri) async =>
      const CapabilityFailure('Протокол чтения ресурсов MCP пока не подключён');
}

/// 会话与记忆真实宿主实现：对接 [SessionStore]。
class DeviceSessionMemoryCapability implements SessionMemoryCapability {
  DeviceSessionMemoryCapability({required this.workspaceRoot});

  final String workspaceRoot;

  SessionStore get _store => SessionStore(workspaceRoot: workspaceRoot);

  @override
  Future<CapabilityResult> listSessions() async {
    final list = await _store.listSessions();
    if (list.isEmpty) {
      return const CapabilitySuccess('В текущей рабочей области нет диалогов');
    }
    final lines = list
        .map((s) => '${s.id} [${s.archived ? 'archived' : 'active'}] ${s.title}')
        .toList();
    return CapabilitySuccess(lines.join('\n'));
  }

  @override
  Future<CapabilityResult> searchSessions(String query) async {
    final q = query.trim().toLowerCase();
    if (q.isEmpty) return const CapabilityFailure('Параметр query не должен быть пустым');
    final list = await _store.listSessions();
    final hits = <String>[];
    for (final s in list) {
      if (s.title.toLowerCase().contains(q)) {
        hits.add('${s.id}: ${s.title}');
        continue;
      }
      final msgs = await _store.loadMessages(s.id);
      for (final m in msgs) {
        final content = (m['text'] ?? m['content'] ?? '').toString();
        if (content.toLowerCase().contains(q)) {
          final snippet = content.length > 100 ? '${content.substring(0, 100)}…' : content;
          hits.add('${s.id} (${s.title}): $snippet');
          break;
        }
      }
      if (hits.length >= 15) break;
    }
    return CapabilitySuccess(
      hits.isEmpty ? 'Диалоги по запросу не найдены: $query' : hits.join('\n'),
    );
  }

  @override
  Future<CapabilityResult> readTranscript(String sessionId) async {
    final msgs = await _store.loadMessages(sessionId);
    if (msgs.isEmpty) {
      return CapabilityFailure('Диалог пуст или не существует: $sessionId');
    }
    final lines = msgs.take(60).map((m) {
      final role = m['role'] ?? 'msg';
      final text = (m['text'] ?? m['content'] ?? '').toString();
      return '[$role] $text';
    }).toList();
    return CapabilitySuccess(lines.join('\n'));
  }

  @override
  Future<CapabilityResult> renameSession(String sessionId, String title) async {
    final ok = await _store.renameSession(sessionId, title);
    return ok
        ? CapabilitySuccess('Сеанс $sessionId переименован: $title')
        : CapabilityFailure('Не удалось переименовать сеанс: $sessionId');
  }

  @override
  Future<CapabilityResult> archiveSession(String sessionId) async {
    final ok = await _store.toggleArchive(sessionId);
    return ok
        ? CapabilitySuccess('Изменён статус архивации сеанса: $sessionId')
        : CapabilityFailure('Не удалось изменить архивный статус сеанса: $sessionId');
  }

  @override
  Future<CapabilityResult> forkSession(String sessionId) async =>
      const CapabilityFailure('Создание ответвления сеанса пока не подключено к фоновому исполнительному контуру');

  @override
  Future<CapabilityResult> compactNow() async =>
      const CapabilityFailure('Запустите сжатие контекста через верхнюю панель сеанса');

  @override
  Future<CapabilityResult> listMemories() async =>
      const CapabilityFailure('Просмотрите глобальную память на соответствующей странице или через read_file(MEMORY.md)');

  @override
  Future<CapabilityResult> deleteMemory(String memoryId) async =>
      const CapabilityFailure('Удалите запись вручную на странице глобальной памяти');

  @override
  Future<CapabilityResult> upsertArtifact(String name, String content) async =>
      const CapabilityFailure('Запишите данные в рабочую область через write_file и откройте предпросмотр');
}
