# Актуальный статус требований — 2026-12-25

Этот блок имеет приоритет над историческими дополнениями ниже. Исторические SHA/CI не являются подтверждением текущего состояния.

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

### Актуальный checkpoint — 2026-12-25, dynamic UI/native sinks

- Последний code/test SHA перед этим docs-коммитом: `f73d20286dbea634c545e6613e6aefbcc4c98f28`; actual branch HEAD после docs-коммита требует отдельной проверки.
- PR #1 остаётся open/Draft/unmerged; base `main` = `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`.
- Новые изменения: добавлен пропущенный импорт `FriendlyError` в `automation_task_sheet.dart`; native `DeviceChannel.kt` и `DeviceShell.kt` перестали включать сырые `e.message` в пользовательский текст; `github_connect_sheet.dart` форматирует причину отказа через `FriendlyError.format()`. Добавлены source-coverage assertions. Код/тесты: `12baab59ec766a23d64396040bac25876cb2f03c`, `94a10ea3ba180c38f3683c88e171c173978d80ee`, `1f79b5eed560b38b5fff4476412cb2b524379df7`, `f9eaa74063f5cd8dcc9e02f9311866f39a6b778f`, `f789214820ea7b320ac50b4714bffb4f752af50a`, `c6c5cf488bb502b00d15659fbb6a07f25de419ba`, `f73d20286dbea634c545e6613e6aefbcc4c98f28`.
- CI #586 на SHA `f5123dd02a566251d1ee9a5019454a85757126f5` падал в Flutter Analyze из-за отсутствующего импорта; исправлено.
- CI #587 на SHA `12baab59ec766a23d64396040bac25876cb2f03c`: Dart Core & Backend Tests success; Flutter test stages passed before debug APK build, которая была in progress при последней проверке. Не exact-head для последующих native/GitHub changes.
- CI #593 на SHA `f73d20286dbea634c545e6613e6aefbcc4c98f28` был in progress; результат и артефакт ещё не подтверждены.
- Readiness **72% provisional**. LOC-02/03/04/06, exact-head CI и artifact/checksum остаются незакрытыми.

### Оставшиеся требования — приоритет

1. **CI/TEST:** получить green exact-head Dart core/backend, Flutter Analyze, localization/source-coverage/widget/regression tests и debug APK; исправить каждую первопричину failure.
2. **ARTIFACT:** зафиксировать artifact ID и SHA-256 ZIP для успешного exact-head run; APK не устанавливать.
3. **LOC-04:** завершить аудит динамических error/result/message/failureReason/tool-result/approval/sub-agent/background/native callback sinks; не показывать сырой неизвестный текст как обычный русский UI.
4. **LOC-02/03:** повторно проверить все Dart screens/widgets/services, Kotlin bridges/services, Android resources, notifications, background entrypoints и tutorial/onboarding; классифицировать совпадения.
5. **LOCALE/MIGRATION:** проверить сохранённые системные подписи и старые значения, не переписывая пользовательские данные.
6. **DICT/PLACEHOLDERS:** проверить дубли ключей, CJK в русских значениях, literal `tr()` coverage, placeholder consistency и fallback.
7. **OSS/LICENSES:** подтвердить воспроизводимость генератора и сохранность upstream license texts.
8. **DOCS/READINESS:** поддерживать один актуальный checkpoint и пересчитать готовность только по подтверждённым критериям.
9. **BLOCKERS:** физические тесты/установка APK, merge PR, release/deploy запрещены без явного разрешения пользователя.
