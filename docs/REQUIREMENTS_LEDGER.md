# Актуальный статус требований — 2026-12-25, CI #632 и native compile fix

Этот блок имеет приоритет над историческими дополнениями ниже.

- PR #1 открыт/draft/unmerged; `main` = `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`, не изменён.
- Code/test SHA: `ce84586d140236950981548bb7d362356dbbbe10`.
- CI #632 на code/test SHA `ce84586d140236950981548bb7d362356dbbbe10`: Dart Core & Backend Tests и Flutter Analyze/widget/regression этапы прошли; debug APK build упал из-за HTTP 429 Too Many Requests от Maven Central при скачивании Kotlin Gradle plugin BOM, поэтому APK upload был пропущен. CI [#633 / 51833848734](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51833848734) на текущем HEAD `774db108a00143d7405645fb259687d4ac20f7be`: Dart Core & Backend Tests прошёл, debug APK build ещё выполняется; итоговый APK/checksum пока не подтверждены.
- FIX-01: `SandboxBridge.kt` — `SandboxException.code` имеет тип `Int`; устранён вызов `isNotBlank()` у integer и добавлен targeted regression guard.
- LOC-01: onboarding title helper вызывает `tr(text)`; добавлен тест шести заголовков. Не оборачивать аргументы helper повторным `tr()`.
- TEST-01: CI #628 провалил два widget-теста на промежуточном изменении двойного перевода; источник восстановлен.
- TEST-02: CI #630 выявил слишком широкую проверку в regression-тесте; исправлено сужением до точного ошибочного выражения. Подтверждение ожидается в #632.
- LOC-02: проверка простых словарных пар: 1 623 записи / 1 559 уникальных ключей; 0 конфликтующих дублей и 0 распознанных mismatch именованных placeholders. Не полный Dart parse.
- LOC-03/04: дополнительный выборочный проход по Flutter screens/widgets/services и notification/accessibility sinks не подтвердил новых непереведённых CJK UI-литералов в просмотренных областях; полный аудит динамических сообщений и всех пользовательских путей остаётся открытым.
- CI-01: debug APK artifact ID и checksums для текущего SHA отсутствуют до завершения CI.
- Readiness: **72% provisional**, не повышать до полного аудита и успешного exact-head CI.
- SAFE-01: merge/release/deploy не выполнялись; APK не устанавливался; физических тестов нет.

## Приоритетный остаток работ
1. Завершить CI #632 и исправить любые оставшиеся failures.
2. Подтвердить APK artifact ID, archive digest и APK SHA-256.
3. Обновить журнал/реестр и получить CI на конечном documentation HEAD.
4. Продолжить аудит прямых английских/CJK UI-строк в экранах и виджетах.
5. Проследить dynamic errors/messages/results, tool outputs, notifications и background/native callbacks до UI.
6. Усилить dictionary, placeholder, missing-key и fallback checks.
7. Исправлять найденные дефекты пакетами code + regression tests и повторно сканировать.
8. Получить зелёный полный CI на финальном HEAD, затем пересчитать readiness.
9. Соблюдать запреты на merge, main changes, release/deploy и физические тесты без разрешения.

---

# Requirements Ledger — Heracles RU Translationи compile fix

Этот блок имеет приоритет над историческими дополнениями ниже. Исторические результаты не подтверждают текущий HEAD.

- PR #1 открыт/draft/unmerged; `main` = `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`, не изменён.
- Code/test SHA: `f25a8332b7ceb8a46b42ec1cc71d3ea2f5c8c38a`.
- CI [#630 / 51833525865](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51833525865) запущен на указанном code/test SHA; ещё выполнялся на момент записи. APK/checksum не подтверждены.
- FIX-01: `SandboxBridge.kt` — удалён вызов `isNotBlank()` у integer `SandboxException.code`; добавлен static regression guard.
- LOC-01: onboarding title helper уже применяет `tr(text)`; добавлен тест для всех шести русских переводов и проверки использования helper. Заголовки не оборачивать повторно в `tr()`.
- LOC-02: статическая проверка простых словарных пар: 1 623 записи, 1 559 уникальных ключей, 0 конфликтующих дублей с разными значениями, 0 распознанных mismatch именованных placeholders; ограничение regex extraction остаётся.
- LOC-03: широкий проход по Flutter screens/widgets/services и native notifications/resources не выявил подтверждённых прямых CJK UI literals в большинстве проверенных строк; полного AST/runtime sink аудита нет.
- LOC-04: динамические ошибки и фоновые сообщения частично покрыты существующими regression tests; весь поток ошибок до user-visible sinks ещё нужно закрыть.
- TEST-01: CI #628 на промежуточном SHA провалил два onboarding widget-теста из-за двойного `tr()`; source correction уже отменена в `d63df644e72087f5da9e79c267ab4af039b0779e`. Повторное подтверждение на исправленном HEAD ожидается.
- TEST-02: CI #627 обнаружил Kotlin compilation failure `SandboxBridge.kt:75` (`isNotBlank` для Int); исправление в `f25a8332b7ceb8a46b42ec1cc71d3ea2f5c8c38a`, ожидается exact-head CI.
- CI-01: debug APK artifact and checksums for current code SHA are not yet available.
- Readiness: **72% provisional**, не повышать до полного аудита и успешного exact-head CI.
- SAFE-01: PR открыт/draft; merge/release/deploy не выполнялись; APK не устанавливался; физических тестов нет.

## Приоритетный остаток работ
1. Завершить CI #630 на code/test SHA и исправить возможные ошибки.
2. Зафиксировать debug APK artifact ID, archive digest и APK SHA-256, если сборка успешна.
3. Синхронизировать docs и получить CI на финальном documentation HEAD.
4. Продолжить поиск прямых английских/CJK UI literals в экранах, виджетах и onboarding.
5. Проследить динамические errors/messages/results, agent/tool outputs, notifications и background/native callbacks до UI.
6. Усилить проверки словарей, duplicates, placeholders, missing translations и fallback.
7. Исправлять дефекты пакетами code + regression test и повторно сканировать.
8. Получить зелёный полный CI на конечном HEAD; затем пересчитать readiness.
9. Соблюдать ограничения: не merge, не менять `main`, не release/deploy, не устанавливать APK и не проводить физические тесты без разрешения.

---

# Requirements Ledger — Heracles RU Translationи аудит ресурсов

Этот блок имеет приоритет над историческими дополнениями ниже. Исторические SHA/CI не подтверждают текущий HEAD.

- PR #1 открыт/draft/unmerged; `main` = `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`, проверен напрямую и не изменён.
- Последний code/test SHA: `adb98af777670a3523f60558f81dd8d4fe366636`; документальные коммиты: `31d74982da97f00dc2053c7613a4125f87260fde` и `7f4fc60263be7bcf84a2e96953c4a38d291ae3ff`. Последний известный PR HEAD: `7f4fc60263be7bcf84a2e96953c4a38d291ae3ff`.
- CI [#625 / 51832231319](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51832231319) привязан к этому SHA. Dart Core & Backend Tests, Flutter Analyze, localization/source-coverage checks и core widget/regression tests прошли; debug APK build ещё выполнялся при последнем опросе. Артефакт APK и checksum пока не подтверждены.
- Исправлено: удалён неиспользуемый импорт локализации в `app/lib/services/agent_bridge.dart`, который ломал Analyze в CI #624 на предыдущем SHA.
- Аудит словарей: 1 623 простых литеральных записи / 1 559 уникальных ключей; конфликтующих дублей с разными значениями — 0; mismatch именованных placeholders в распознанных парах — 0. Ограничение: regex-извлечение не разбирает все варианты Dart-синтаксиса.
- Native resources: проверено 11 XML; русские Android string resources не содержат найденных CJK значений; попадания в XML относятся к комментариям. Выборочный аудит Kotlin показывает китайские комментарии/логи, но не закрывает все runtime sinks.
- LOC-01: механизм принудительной русской локали реализован; exact-head localization tests прошли в CI #625, итоговый CI всё ещё ожидается из-за сборки APK.
- LOC-02: **частично** — простые дубли/placeholders проверены, но полная проверка словарей и терминологии не завершена.
- LOC-03: **частично** — полный аудит всех прямых Flutter/native UI-строк не закрыт.
- LOC-04: **частично** — известные динамические sinks уже закрывались предыдущими пакетами; все ошибки, agent/tool results и фоновые/native сообщения ещё нужно проследить до границы отображения.
- TEST-01: source-coverage regression tests прошли в текущем CI до этапа APK; тест остаётся targeted guard, не полным AST/source audit.
- TEST-02: core/backend, analyze, localization и widget/regression этапы прошли на текущем SHA; окончательное завершение workflow ещё не подтверждено.
- CI-01: APK artifact/checksum для текущего SHA ожидаются. Старые ZIP/APK артефакты не переносить на новый HEAD.
- Readiness: **72% provisional**, не повышать до закрытия оставшегося аудита и exact-head CI.
- SAFE-01: PR остаётся открытым/draft; `main` не менялся; APK не устанавливался; физических тестов не было.

## Приоритетный остаток работ
1. Дождаться финала CI #625 и зафиксировать APK artifact ID, archive digest и SHA-256 APK, если опубликованы.
2. Обновить журнал и ledger по реальному результату CI, затем получить exact-head CI для документационного commit.
3. Продолжить полный аудит прямых UI literals в Flutter, включая browser/history/session/integrations/accessibility/help/onboarding.
4. Проследить динамические errors/messages/results/failureReason/tool outputs, native bridge/camera/file picker, notifications и background tasks до user-visible sink.
5. Проверить Android native strings/resources и отличать UI от comments/logs/protocol identifiers/user data.
6. Усилить проверку словарей, дубликатов, placeholders, CJK values, missing literal `tr()` keys и fallback.
7. Исправлять найденные дефекты пакетами code + regression tests, затем повторять скан.
8. Получить зелёный полный CI и debug APK/checksum на окончательном HEAD.
9. Пересчитать readiness по закрытым критериям. Не merge/release/deploy, не устанавливать APK и не проводить физические тесты без разрешения.

---

# Requirements Ledger — Heracles RU Translationк имеет приоритет над историческими дополнениями ниже. Исторические SHA/CI не являются подтверждением текущего состояния.

- Последний PR code/test SHA до документального обновления: `88f8ff761e2632aa7efe5010c92e908a1cabd141`; PR #1 открыт/draft/unmerged, base `main` = `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`.
- Текущий CI: [#580 / 51822393206](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51822393206) — выполняется на SHA `88f8ff761e2632aa7efe5010c92e908a1cabd141`; результат и APK/checksum пока не подтверждены.
- На CI #575, SHA `42fb5e1d36d5d0f2a2b04874c274a955a35a6646`, прошли Dart Core & Backend Tests, локализационные проверки и core widget/regression tests; сборка APK ещё выполнялась на последней проверке.
- В текущем пакете исправлены: устаревшее source-coverage ожидание search-settings; динамический текст фоновых уведомлений; сырые ошибки automation runner и background entry; неправильное повторное `tr()` для уже русских tutorial-текстов. Добавлены регрессионные проверки. Расширен поиск прямых китайских литералов в UI-метках/заголовках/toast.
- LOC-01: механизм принудительной русской локали уже реализован; текущая exact-head проверка #580 ожидает результата.
- LOC-02/LOC-03/LOC-04/LOC-06: **частично**. Нельзя считать закрытыми до систематического аудита всех UI/native dynamic sinks, dictionaries, duplicates и placeholders.
- TEST-01: source-coverage расширен, включая статические UI sinks, automation/background errors и tutorial direct copy. Это targeted regression coverage, не полный AST-аудит.
- CI-01: для текущего HEAD нет подтверждённого нового артефакта/checksum. Старые ZIP-артефакты относятся к прежним SHA и не заменяют текущую сборку.
- Readiness: **72% provisional**, без повышения до закрытия полного аудита и зелёного exact-head CI.
- Запреты сохраняются: не менять `main`, не сливать PR, не выпускать релиз и не развёртывать; не устанавливать APK и не запускать физические тесты без разрешения.

## Приоритетный остаток работ
1. Дождаться и проверить CI #580 на SHA `88f8ff761e2632aa7efe5010c92e908a1cabd141`; зафиксировать итог обоих jobs, artifact и checksum.
2. При падениях исправить первопричину и получить зелёный CI на новом exact-head SHA.
3. Проверить динамические native bridge errors (в частности камера, установщик/permissions), фоновые результаты и передачу исключений до UI.
4. Продолжить аудит прямых китайских литералов и необработанных динамических сообщений по всем Flutter screens/widgets/services и Android resources/notifications.
5. Проверить словарные дубликаты, placeholders, fallback и терминологию; не переводить API identifiers, команды, пути, URL и пользовательские данные.
6. Повторить скан после исправлений, актуализировать readiness только по закрытым критериям.
7. После документальных коммитов подтвердить конечный HEAD полным CI и привязать debug APK/checksum к точному SHA.

---

# Requirements Ledger — Heracles RU Translation

Обновлено: 2026-12-25. Статусы основаны на просмотренных исходниках, тестах и GitHub Actions; «частично» не означает полного покрытия.

## Статусы
- **Подтверждено** — есть проверяемое доказательство для обозначенного объёма.
- **Частично** — покрыта конкретная часть, но остаются непроверенные пути.
- **Ожидает проверки** — для текущего состояния нет exact-head CI или достаточного теста.

| ID | Требование | Текущее состояние | Критерий завершения / следующее действие |
|---|---|---|---|
| LOC-01 | Принудительное применение русской локали | Подтверждено тестом на кодовом SHA 4b09679ef4a2f70a55981dfb54cc4b365c60c4a7 | Повторно проверить на актуальном PR-head после документационных изменений. |
| LOC-02 | Основные словари: согласованные дубликаты и placeholders | Частично | Проверить дубликаты, несовпадающие значения и placeholders между ru_common.dart, ru_screens.dart, ru_widgets.dart и другими словарями. |
| LOC-03 | Видимые экраны и диалоги не показывают непереведённые китайские строки | Частично | Продолжить аудит реальных пользовательских экранов; отличать tr() keys, комментарии и протоколы от отображаемого текста. |
| LOC-04 | Динамические сервисные ошибки проходят безопасный переводческий слой | Частично | Проверять UI sinks, trUserMessage(), неизвестные исключения, voice/skills/sandbox/device capabilities и результаты агентов. |
| LOC-05 | Session-store ошибки локализованы без повреждения внутренней логики | Частично — подтверждено тестом на SHA `68618adbb9fe03c958906993d798861b664b5753` | Проверить дополнительные пути `lastError` до UI; сохранить стабильные sentinels и расширить тесты только на доказанные пользовательские sinks. |
| LOC-06 | Подсказки, пресеты, заголовки и статусы встроенных инструментов русифицированы | Частично | Завершить аудит браузера, истории/сессий, интеграций, accessibility и подсказок. |
| TEST-01 | Source-coverage защищает от возврата известных китайских UI-строк | Подтверждено для имеющихся assertions | Расширять тест только на доказанные UI sinks; это не полноценный Dart-парсер и не гарантия полной локализации. |
| TEST-02 | Analyze, localization, widget/regression и backend/core tests проходят | Подтверждено для кодового SHA `68618adbb9fe03c958906993d798861b664b5753` (CI #359) | Повторить exact-head CI после документационного коммита; не переносить успех на новый SHA. |
| CI-01 | Артефакт debug APK привязан к тому же SHA, что и зелёный CI | Подтверждено для SHA `68618adbb9fe03c958906993d798861b664b5753` (run `51789107285`) | ZIP SHA-256: `a7ae0de836e0f57db0020b1deda1e040634b146d179bb749aa71d1e6b3535b49`; перепроверить артефакт на следующем exact-head CI. Не устанавливать APK без разрешения. |
| DOC-01 | Есть единая навигация и журнал требований | Частично выполнено этим документационным пакетом | Проверить ссылки и согласовать ledger со следующими фактическими изменениями. |
| SAFE-01 | main, release/deploy и физические тесты не меняются без разрешения | Подтверждено на текущем checkpoint | Сохранять PR #1 open/draft/unmerged; продолжать в рабочей ветке. |

## Приоритетный остаток работ
1. Обновить журнал после завершившегося CI #359 и получить exact-head CI для документационного коммита.
2. Продолжить аудит браузера, истории/сессий, интеграций, accessibility и подсказок; найденные доказанные дефекты исправлять вместе с regression tests.
3. Проследить динамические ошибки до границы отображения; отдельно проверить session-store sentinels и неизвестные ошибки.
4. Проверить дубликаты словарей и placeholders; добавлять точечные regression tests для подтверждённых дефектов.
5. Повторить полный CI на финальном кодовом HEAD, записать SHA, run ID, статусы и checksum артефакта.
6. Пересчитать готовность по закрытым критериям. До этого сохранять 72% как предварительную оценку.

## Ограничения доказательств
- Зелёный CI означает, что прошли настроенные проверки, а не что весь интерфейс доказанно переведён.
- Source-coverage тест — целевая регрессия, не AST-анализатор Dart и не исчерпывающий поиск динамических строк.
- Китайский литерал сам по себе не доказывает дефект: он может быть ключом tr(), протокольным значением, комментарием или пользовательскими данными.
- Любое изменение после проверенного SHA требует отдельного учёта CI для нового HEAD.


## Дополнение 2026-12-25 — текущая точка после CI #359

- Кодовый HEAD `68618adbb9fe03c958906993d798861b664b5753` прошёл оба job в [CI #359](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51789107285); артефакт `heracles-ru-debug-apk` опубликован, ZIP SHA-256: `a7ae0de836e0f57db0020b1deda1e040634b146d179bb749aa71d1e6b3535b49`.
- Закрыты точечные регрессии для неизвестных session-store ошибок и шести динамических исключений в chat screen. Это подтверждает только покрытые пути, а не полноту локализации приложения.
- Текущий документальный пакет ещё не проверен CI; после его коммита нужен новый exact-head run.
- PR #1 остаётся открытым draft и не слит; main неизменён. APK не устанавливался, устройство не тестировалось.


## Дополнение 2026-12-25 — аудит динамических исключений

- LOC-04 остаётся **частично**: точечно исправлены и защищены source-coverage тестом необработанные исключения в MCP, onboarding sandbox, robot-access QR, search settings, memory settings и JEV diagnostics. Это ещё не доказывает покрытие всех динамических источников во всём приложении.
- TEST-01 расширен проверками, что указанные пользовательские экраны пропускают динамические ошибки через `trUserMessage()` и `FriendlyError.format()`, а не напрямую показывают `$e`/ `e.toString()`.
- Регрессионный тест `FriendlyError` теперь покрывает неизвестное смешанное русско-английское исключение и сохранение полностью русской ошибки рабочего пространства.
- Кодовые коммиты после SHA `5ecd7dda767005d1c8b87d094d99f0efa749a43b` ещё не подтверждены CI. Run #370 на том SHA прошёл backend/core job и на последней проверке строил debug APK; его нельзя считать доказательством для новых изменений.
- Следующее обязательное действие: получить CI на точном конечном SHA, проверить оба job, сохранить run ID и checksum артефакта; при любом падении сразу исправить и повторить.


## Дополнение — динамические ошибки onboarding, robot-access и voice

- LOC-04: дополнительно обработаны ошибки Termux в onboarding, ответы операций robot-access/QR и состояния ошибок voice-модели. Тест source-coverage расширен на эти границы.
- Тест ожидает более специфичный русский перевод сетевой ошибки, если FriendlyError распознаёт SocketException/Connection reset, а не обязательно общий fallback. Неизвестный смешанный текст не должен показывать английский фрагмент.
- Текущий кодовый SHA перед последним документальным обновлением: 42b30eb3e8696bd498d979f0bb51282767c101f7. Последний доступный CI #382 был на более старом SHA dfb54dc0e82f0b55d1d0d9ab6539e43ac3209f41; для актуального HEAD требуется отдельное подтверждение.


## Последний checkpoint — 2026-12-25

- Динамические исключения в search-settings save/clear и settings-screen model-catalog добавлены в safe formatting boundary.
- Source-coverage test теперь использует raw Dart strings для буквальных маркеров $e; старые analyze failures на SHA 6a05c40df2fabfe30992c774a4283a73674c99c7 предшествуют исправлению.
- Latest code/test SHA перед этим документальным коммитом: 581366d4b8d87983bdf5efceb90381abd4211330. Exact-head CI для него обязателен; текущие активные runs относятся к более ранним SHA.
- LOC-04 остаётся частично закрытым до завершения аудита остальных сервисных сообщений и подтверждения точного CI. Readiness остаётся 72% provisional.


## Follow-up — source-coverage expectation fix

- The robot-access source-coverage assertions were aligned with the new safe formatting wrapper in code/test SHA c54f006b970435c22f5c987e3683744bbb23393e.
- CI #387's localization failure is from an older SHA and stale expectations; it is not evidence against the current code. The correction still requires exact-head CI.


## Дополнение — неизвестные смешанные ошибки

- Added a dedicated FriendlyError regression for unknown mixed-language text, separate from the SocketException case that should map to a specific Russian network message.
- Code/test SHA: a20534a2783ff88e055361980ce2f3775eaf2b60. CI #396 was in progress on that SHA at last poll; this documentation commit changes HEAD, so final exact-head CI must be checked after it starts.


## Актуальный остаток локализации — 2026-12-25

- LOC-04 / динамические сообщения остаются частично закрытыми. Исправлен новый подтверждённый случай: неизвестные английские-only service/error strings больше не возвращаются из `trUserMessage()` без изменений; добавлены regression assertions. Code/test SHA: `e84ac693caa4680eb5ce3e2fd0745bd432d65448`; CI #400 на этом SHA ещё должен быть подтверждён.
- При повторном аудите `app/lib/services/device_capabilities.dart` обнаружено много пользовательских сообщений на китайском языке в файловых операциях, ошибках канала, shell, web_fetch, уведомлениях и памяти. Следующий крупный пакет должен перевести их в источник и дополнить regression tests, сохранив машинные ключи/команды/пути/URL.
- Далее: (1) закрыть CI #400; (2) перевести оставшиеся строки device capabilities; (3) провести полный поиск прямых CJK UI/tool-result строк и динамических sinks по всему `app/lib`; (4) проверить нативные Android strings/notifications; (5) сверить ключи/дубликаты/placeholders; (6) получить exact-head CI + APK checksum; (7) актуализировать readiness. Никаких merge/release/deploy или физических тестов без разрешения.
- Readiness: **72% provisional** — не менять до объективного закрытия перечисленных пунктов.


## Пакет локализации native bridge и device capabilities — 2026-12-25

- LOC-04: исправлен общий fallback для неизвестных английских-only сообщений; затем переведены пользовательские/tool-result сообщения в `device_capabilities.dart`, включая файловые операции, shell, web_fetch/SSRF, уведомления и память. Повторный source scan не обнаружил исполняемых китайских строк в этом Dart-файле.
- Android bridge: переведены пользовательские ошибки в `DeviceFs.kt`, `DeviceShell.kt`, `SkillsBridge.kt`; уведомление/выбор файлов в `DeviceChannel.kt`; фоновые уведомления в `AgentChatService.kt`, `AgentBuildService.kt`, `MeetingService.kt`; ошибки `MemoryStore.kt` и `AgentSummaryHistory.kt`. Шаблоны AGENTS/SOUL, создаваемые для рабочей области, переведены на русский.
- Regression guard расширен на Dart capabilities и выбранные native-файлы. Текущий code/test SHA: `d36eb3039701ec11b8ccb6dceb9ae716d3ee46c9`.
- CI #400 зелёный только для старого SHA `e84ac693caa4680eb5ce3e2fd0745bd432d65448`; артефакт ZIP ID `17859129876`, digest `sha256:c03c3f3afe2c85631710a79135f1efdd052e2412934b52938960308d9a1e10d3`. Новый exact-head CI отсутствует и обязателен.
- Остаётся: получить CI на текущем коде; продолжить систематический аудит остальных Kotlin/ресурсных файлов, нативных логов только если они попадают в UI, всех динамических ошибок, словарей и placeholders; после этого обновить readiness. PR не сливать, main не менять, APK не устанавливать, устройство не тестировать без разрешения.
- Readiness: **72% provisional**.


## Актуальная точка продолжения — 2026-12-25

- LOC-04 остаётся **частично**: динамический текст автоматизации обрабатывается через `FriendlyError.format()`; `device_capabilities.dart` использует `trUserMessage()` для выбранных исключений. Это не подтверждает обработку всех ошибок.
- TEST-01: добавлены source-coverage assertions для этих двух файлов в code/test SHA `890b528b5d6ff3d2b3ad3c6a4744a98ea256a19e`. Требуется CI exact-head; локальный запуск не выполнялся.
- CI #540 / run `51821034296` был в процессе на предыдущем SHA `dda347f09f1432f9cb72f388f4fff66cead1a880`; его результат не переносить на последующие коммиты.
- LOC-02/LOC-03/LOC-04/LOC-06 остаются частичными до завершения полного аудита Dart UI/services, Kotlin/resources, уведомлений/фоновых путей, словарных дублей и placeholders.
- Readiness: **72% provisional**, без повышения. PR #1 открыт/draft; `main` не изменён. Запреты на merge/release/deploy/установку APK/физические тесты сохраняются.
- Приоритет: получить exact-head CI, исправить любые падения, затем продолжить аудит и регрессионные тесты оставшихся динамических пользовательских сообщений.


## Актуальная контрольная точка — 2026-12-25, аудит локализации

- Предыдущий code/test SHA: `88f8ff761e2632aa7efe5010c92e908a1cabd141`; docs checkpoint commit создаётся после него. Проверять статус workflow по фактическому HEAD PR, а не переносить результаты со старых SHA.
- PR #1 остаётся open/draft/unmerged; base/main SHA `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`, main не изменён.
- Исправлены новые найденные hard-coded пользовательские строки: tutorial, подписи workbench, approval descriptions/toast, нативная инструкция разрешений, ошибки/route labels shell, метаданные лицензий и русское имя встроенной рабочей области. Добавлена совместимость со старым именем workspace и legacy output-step marker.
- Динамические error sinks в search settings, file preview и automation wiring теперь используют `FriendlyError.format()`; расширены regression/source-coverage assertions. В лицензиях переведены только поля происхождения/примечания и вручную добавленное пояснение о лицензии Stellar; текст самих upstream-лицензий оставлен без изменения.
- Повторный скан Dart screens/widgets/services, прочих Dart, native Kotlin и Android XML не показал новых явных исполняемых CJK UI-строк в проверенных областях; оставшиеся CJK-попадания относятся преимущественно к комментариям, логам, regex/парсингу старых сообщений и compatibility markers. Это сильнее предыдущей выборочной проверки, но не считается доказательством полного runtime-покрытия.
- CI на SHA `88f8ff761e2632aa7efe5010c92e908a1cabd141`: run [51822393206](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51822393206), на момент записи выполнялся/ожидал; артефакт и итоговый checksum не подтверждены. Промежуточный run `51821923261` на SHA `00cc664f6681557fe4e881fcea43063dd818f9f4` падал из-за старого тестового ожидания tutorial; в следующих коммитах tutorial переведён напрямую. Нужен зелёный exact-head CI на актуальном HEAD, включая docs commit.
- LOC-02/LOC-03/LOC-04/LOC-06 остаются частичными до завершения динамических sink-путей, полного runtime/source-coverage, проверки placeholders/терминологии и exact-head CI.
- Readiness остаётся **72% provisional**. Не повышать до выполнения критериев ниже.

### Актуальный checkpoint — 2026-12-25, native errors и OSS inventory

- Code/test SHA перед docs-коммитом: `e92589490c8bd2800f27e73839bc1f933993c852`. PR #1 открыт/Draft/unmerged; base `main` = `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`.
- Native `DeviceChannel.kt`/`DeviceShell.kt` больше не раскрывают произвольное `e.message` в пользовательском тексте. GitHub Device Flow, meeting organization validation и meeting participant failures используют `FriendlyError.format()`; already-localized approval strings больше не переводятся повторно. Добавлены source-coverage assertions.
- OSS generator metadata labels исправлены на русский; `open_source_licenses.dart` регенерирован (97 записей), `pubspec.lock` синхронизирован с разрешёнными зависимостями. CI проверяет воспроизводимость генератора; upstream license texts не переводились вручную.
- CI #613 / 51825153510 на SHA `e925894...`: Dart Core & Backend Tests success; Flutter Analyze, localization/source-coverage и widget/regression stages прошли; debug APK build in progress на последней проверке. Artifact кандидаты license/lock существуют, APK пока не подтверждён.
- CI #606 / 51824277140 на SHA `30e68d07a9d7635dacaa70a0b46cc2135e109b65` полностью green; debug APK artifact `17863517402`, archive digest `sha256:b083d2a6674c8a7c6e4c714dc360e3e7dd38e1b8a8273a25815bf58642fa352a`. Это предыдущий SHA. APK SHA-256 для актуального HEAD ещё не подтверждён.
- Готовность **72% provisional**, не повышена: систематический полный audit ещё не завершён.

### Оставшиеся требования — приоритет

1. **CI/TEST:** дождаться зелёного exact-head CI после docs update; устранить реальные ошибки и при необходимости повторить flaky SQLite backend test.
2. **ARTIFACT:** получить debug APK artifact для точного конечного SHA; сохранить artifact ID, archive digest и отдельный SHA-256 APK.
3. **LOC-04:** завершить audit динамических errors/results/failureReason/tool outputs/approval/meeting/background/native callback sinks.
4. **LOC-02/03:** полный повторный поиск пользовательских CJK/English строк в Dart, Kotlin, XML, notifications, tutorial, background и native bridge paths.
5. **DICT/PLACEHOLDERS:** проверить дубли, CJK в русских значениях, placeholder consistency, missing literal `tr()` keys и fallback.
6. **OSS/LICENSES:** подтвердить воспроизводимость генератора относительно committed lockfile и сохранность upstream license texts.
7. **DOCS/READINESS:** сохранить единый актуальный checkpoint; readiness менять только при объективно закрытых требованиях.
8. **BLOCKERS:** не merge, release/deploy, не устанавливать APK и не запускать физические тесты без явного разрешения.

