# Текущая авторитетная контрольная точка — 2026-12-25, CI #632 и compile fix

Этот блок — единственный источник текущего статуса. Исторические записи ниже сохранены для аудита, но не описывают актуальный HEAD.

- Репозиторий: `turunovmk-svg/heracles-ru-translation`; ветка `fix/russian-locale-actually-applied`.
- PR #1: https://github.com/turunovmk-svg/heracles-ru-translation/pull/1 — открыт, draft, не слит. `main` = `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`, не изменён.
- Последний code/test SHA: `ce84586d140236950981548bb7d362356dbbbe10`.
- В `SandboxBridge.kt` исправлен Kotlin compile blocker: `SandboxException.code` — `Int`; ошибочный `isNotBlank()` удалён, используется nullable integer code. В `russian_source_coverage_test.dart` есть targeted guard для точного выражения.
- Onboarding: `_pageTitle` уже вызывает `tr(text)`; заголовки оставлены исходными ключами, чтобы избежать двойного перевода. Добавлен тест, проверяющий русские значения шести шагов и использование shared helper.
- CI #628 на промежуточном SHA `bedf29ad0ab222605c79043ea33428361f8acb92` провалил два onboarding widget-теста после временного двойного `tr()`; источник возвращён к корректному helper path.
- CI #630 на `f25a8332b7ceb8a46b42ec1cc71d3ea2f5c8c38a` провалил localization regression из-за слишком широкой проверки `isNotBlank()` во всём Kotlin-файле (в файле есть другие допустимые применения). Проверка сужена до ошибочного `?.code?.takeIf { it.isNotBlank() }`.
- CI #627/#629 на более ранних SHA подтвердили Kotlin compile failure в `SandboxBridge.kt:75`; исправление уже присутствует в текущем code/test SHA.
- CI [#632 / 51833753612](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51833753612) на code/test SHA `ce84586d140236950981548bb7d362356dbbbe10` прошёл Dart Core & Backend и Flutter Analyze/widget/regression этапы, но debug APK build завершился ошибкой внешней зависимости: Maven Central ответил HTTP 429 Too Many Requests при скачивании Kotlin Gradle plugin BOM; APK upload пропущен. Это сетевой/репозиторный сбой, не доказательство ошибки локализационного кода. CI [#633 / 51833848734](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51833848734) запущен на HEAD `774db108a00143d7405645fb259687d4ac20f7be`: Dart Core & Backend Tests успешен, debug APK build всё ещё in_progress, финал не подтверждён.
- Дополнительный выборочный аудит screens/widgets/services: в просмотренных областях прямые CJK-фрагменты без `tr()` в основном оказались комментариями, диагностикой или legacy/protocol markers; проверены agent files, automation/chat/group chat/MCP/settings/skills/sandbox/voice/onboarding/tutorial/browser/workspace/tool cards и dynamic error helpers. В `robot_access_screen.dart` multiline `tr()` key присутствует в `ru_screens.dart`. Native notifications, AgentWatchdog, AutomationScheduler и accessibility island strings в проверенных sink-ах русские. Это выборочный grep, не полный AST/runtime sink audit.
- Словари: 1 623 распознанных простых литеральных записи, 1 559 уникальных ключей, 0 конфликтующих дублей с разными значениями и 0 распознанных mismatch именованных placeholders. Ограничение: regex, не полный Dart-парсер.
- Readiness: **72% provisional**, без повышения; полный аудит пользовательских строк и зелёный exact-head CI ещё не подтверждены.
- Ограничения: не менять `main`, не сливать PR, не делать release/deploy, не устанавливать APK и не запускать физические тесты без разрешения.

## Единственная актуальная точка продолжения

1. Дождаться CI #632 на текущем code/test SHA; исправить ошибки и повторить.
2. Подтвердить Kotlin compilation и debug APK build; записать artifact ID, SHA-256 архива и SHA-256 APK, если доступны.
3. Синхронизировать документационный HEAD и получить полный CI на финальном HEAD.
4. Продолжить аудит английских/CJK прямых UI-литералов, динамических error/message/result sinks, уведомлений, native bridge и фоновых путей.
5. Усилить проверки словарей, placeholders и fallback; каждый подтверждённый дефект исправлять пакетом code + regression test.
6. Повторно сканировать исправленные области и пересчитать readiness только по доказательствам.

---

# Статус локализации Heracles RUка — 2026-12-25, CI #630 и native compile fix

Этот блок — единственный источник текущего статуса. Исторические записи ниже сохранены для аудита и не являются актуальным статусом.

- Репозиторий: `turunovmk-svg/heracles-ru-translation`; ветка `fix/russian-locale-actually-applied`.
- PR #1: https://github.com/turunovmk-svg/heracles-ru-translation/pull/1 — открыт, draft, не слит.
- `main`: `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`, не изменён.
- Последний code/test SHA: `f25a8332b7ceb8a46b42ec1cc71d3ea2f5c8c38a`.
- Коммит `f25a8332b7ceb8a46b42ec1cc71d3ea2f5c8c38a`: исправлен Kotlin compile blocker в `SandboxBridge.kt`: `SandboxException.code` имеет тип `Int`, поэтому `isNotBlank()` не компилировался; теперь используется nullable integer code. В `russian_source_coverage_test.dart` добавлена проверка этого контракта.
- Коммит `d63df644e72087f5da9e79c267ab4af039b0779e`: regression-тест для заголовков onboarding. Метод `_pageTitle` уже вызывает `tr(text)`; заголовки оставлены в виде исходных ключей, чтобы избежать двойного перевода. Тест проверяет русские значения всех шести заголовков и shared-helper path.
- Промежуточный CI #628 на `bedf29ad0ab222605c79043ea33428361f8acb92` завершился ошибкой: неверная временная обёртка `tr()` вокруг аргументов `_pageTitle` привела к двум проваленным widget-тестам. Исправление уже в последующих коммитах; этот результат не считается успешным.
- CI #629 на `d63df644e72087f5da9e79c267ab4af039b0779e` проверял версию до Kotlin compile fix; в предшествующем CI #627 подтверждена причина сборочного падения: `SandboxBridge.kt:75`, unresolved reference `isNotBlank` на Int. #629 не является доказательством исправления.
- CI [#630 / 51833525865](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51833525865) запущен на code/test SHA `f25a8332b7ceb8a46b42ec1cc71d3ea2f5c8c38a`; на момент записи ещё выполнялся. Итог Analyze, локализационных/widget/regression-тестов, Kotlin compilation, APK build и checksum пока не подтверждён.
- Предыдущие успешные шаги до APK: CI #629 на старом SHA проходил Flutter Analyze и localization/source-coverage checks; его build всё ещё был до Kotlin fix.
- Широкий статический проход охватил экраны, виджеты, сервисы, onboarding, native notifications и XML resources. Обнаруженные CJK-фрагменты в большинстве проверенных строк — комментарии, legacy-compatibility markers или внутренние протоколы; они не переводились без необходимости. Это не полный AST/runtime sink audit.
- Словари: 1 623 распознанных простых литеральных записей, 1 559 уникальных ключей, 0 конфликтующих дублей с разными значениями и 0 распознанных mismatch именованных placeholders; regex-проверка не заменяет Dart-парсер.
- Readiness: **72% provisional**, без повышения. Полный аудит всех пользовательских строк и зелёный exact-head CI ещё не подтверждены.
- Ограничения: не менять `main`, не сливать PR, не делать release/deploy, не устанавливать APK и не запускать физические тесты без разрешения.

## Единственная актуальная точка продолжения

1. Получить итог CI #630 на `f25a8332b7ceb8a46b42ec1cc71d3ea2f5c8c38a`; если compile/test/build падает — исправить причину и повторить CI.
2. Получить APK artifact ID, SHA-256 архива и SHA-256 APK из успешного exact-head run; временные lockfile/OSS артефакты не считать APK.
3. Проверить CI на документальном HEAD после синхронизации этого журнала и реестра.
4. Продолжить аудит английских и китайских прямых UI-литералов, dynamic error/message/result sinks, уведомлений, native bridge и фоновых путей.
5. Проверить словари/placeholder/fallback расширенным синтаксическим анализом; подтверждённые дефекты исправлять пакетом code + regression test.
6. Повторно сканировать исправленные области, обновить критерии и пересчитать readiness только по доказательствам.

---

# Статус локализации Heracles RUка — 2026-12-25, обновление CI #625 и аудит ресурсов

Этот блок — единственный источник текущего статуса. Исторические записи ниже нужны для аудита, но их SHA/CI не описывают текущее состояние.

- Репозиторий: `turunovmk-svg/heracles-ru-translation`
- Рабочая ветка: `fix/russian-locale-actually-applied`
- PR #1: https://github.com/turunovmk-svg/heracles-ru-translation/pull/1 — открыт, draft, не слит.
- `main`: `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`, проверен напрямую через GitHub Branch API; не изменён.
- Последний code/test SHA: `adb98af777670a3523f60558f81dd8d4fe366636`; затем выполнены два документальных коммита `31d74982da97f00dc2053c7613a4125f87260fde` (журнал) и `7f4fc60263be7bcf84a2e96953c4a38d291ae3ff` (реестр). Последний известный PR HEAD после них: `7f4fc60263be7bcf84a2e96953c4a38d291ae3ff`.
- Исправление последнего цикла: удалён неиспользуемый импорт `../i18n/l10n.dart` из `app/lib/services/agent_bridge.dart`; предыдущий CI #624 на SHA `fe3d27eb06a98b830eaedf50785eb79ec4c90725` падал на Flutter Analyze из-за этого импорта.
- Текущий CI [#625 / 51832231319](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51832231319) запущен для точного SHA `adb98af777670a3523f60558f81dd8d4fe366636`. При последней проверке Dart Core & Backend Tests завершились успешно; Flutter Analyze, локализационные тесты и core widget/regression suite прошли; сборка debug APK ещё выполнялась, загрузка APK/checksum ожидала. Итог пока не считать полным успехом.
- Временные артефакты того же run: `resolved-pub-lock-candidate`, ID `17867016285`, digest `sha256:2b4d35712b60704ea1e276100cd6b0b251fd8d48644470f5b3f41a70de9eaeee`; `generated-oss-licenses-candidate`, ID `17865778622`, digest `sha256:062b422324d02e540870112d1743fac9048fbdca5b7a1a6ca8ef65a770816ca9`. Это не APK-артефакты.
- Словари `ru_common.dart`, `ru_screens.dart`, `ru_widgets.dart`, `ru_meeting.dart`: статический анализ простых литеральных пар нашёл 1 623 записи, 1 559 уникальных ключей, 0 конфликтующих дублей с разными значениями и 0 несоответствий простых именованных placeholders. Это ограниченная проверка литералов, не Dart-парсер.
- В Android XML проверено 11 файлов, включая ресурсы и manifest. `values/strings.xml` содержит русские строки; CJK-попадания в XML — комментарии, а не значения ресурсов. Выборочно просмотренные Kotlin-пути содержат CJK главным образом в комментариях и логах; это не доказательство полного аудита всех native/runtime sinks.
- Readiness: **72% provisional**, без повышения. Полный аудит прямых Flutter UI-строк, динамических сообщений и фоновых пользовательских путей всё ещё не закрыт.
- Ограничения: не менять `main`, не сливать PR, не делать release/deploy, не устанавливать APK и не запускать физические тесты без разрешения.

## Единственная текущая точка продолжения

1. Дождаться финала CI #625: оба job, APK build, checksum и artifact; записать итог только после завершения.
2. Обновить этот журнал и реестр требований результатом CI; документационные изменения потребуют нового exact-head CI.
3. Продолжить аудит прямых CJK/английских UI-строк и динамических ошибок в Flutter screens/widgets/services, native bridge, camera/file-picker, notifications и background flows.
4. Проверить словарные ключи/значения/placeholder consistency расширенным парсером или целевыми тестами; текущая regex-проверка не является полным синтаксическим анализом Dart.
5. Исправлять каждый подтверждённый пользовательский дефект пакетом code + regression test; повторно сканировать исправленную область.
6. Получить полный зелёный CI и APK artifact/checksum на окончательном HEAD, затем пересчитать readiness по критериям, не по количеству коммитов.

---

# Статус локализации Heracles RUка — 2026-12-25

Этот блок — единственный источник текущего статуса. Ниже расположены исторические записи; их SHA и статусы не описывают текущее состояние.

- PR #1: https://github.com/turunovmk-svg/heracles-ru-translation/pull/1 — открыт, draft, не слит.
- `main`: `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`, без изменений.
- Последний проверенный PR code/test SHA перед этим обновлением: `88f8ff761e2632aa7efe5010c92e908a1cabd141`.
- CI #580 / run `51822393206` запущен на SHA `88f8ff761e2632aa7efe5010c92e908a1cabd141` и ещё выполняется. На момент обновления Flutter Analyze и локализационный этап не завершены; артефакт не опубликован.
- CI #575 / run `51822148549` на SHA `42fb5e1d36d5d0f2a2b04874c274a955a35a6646`: Dart Core & Backend Tests прошли; локализационные и core widget/regression-тесты прошли; сборка debug APK ещё выполнялась. Артефакт и checksum не подтверждены.
- Подтверждённые исправления текущего пакета:
  - `d266dd7d9d9ace64be07a1c03c7a7f136e5b00b1`: source-coverage expectation синхронизирован с фактической обработкой ошибки очистки настроек поиска.
  - `c81b4e8463ee2ad862f2234ac90d4da71c67f25b` и `0c5c4dfed75b8cdbad054c38240d462142306668`: русские фоновые уведомления и regression guard; исключены сырой текст агента/ошибки из статусных уведомлений.
  - `e1572812a7a35df046f959b280bc3f76b32e6467` и `00cc664f6681557fe4e881fcea43063dd818f9f4`: ошибки automation runner проходят через `FriendlyError.format()`.
  - `34a31cfe4827683fbed2af672c4e0985b8b94fbf` и `1a63b3858458d7cd1179272959639803dc051b62`: русский текст onboarding/tutorial отображается напрямую, без ошибочного повторного `tr()`.
  - `9b8175f8b5195a6cde1d6e5e235a9b8778e3f9af` и `a7fc3a15e85a13b0f7dd1c861e56108cc4a646c1`: безопасная обработка исключений фонового выполнения и regression guard.
  - `bd895e76d0f4442a39c2d220de15d1c1d04a6c47`: расширен статический поиск прямых CJK-строк в UI-метках/заголовках/toast.
  - `42fb5e1d36d5d0f2a2b04874c274a955a35a6646`: русские причины завершения LocalAgent с сохранением совместимости со старым китайским stopReason.
  - `88f8ff761e2632aa7efe5010c92e908a1cabd141`: regression test для русскоязычного пояснения OSS-лицензии и валидности base64.
- В CI #575 расширенный localization/source-coverage этап прошёл, включая проверку tutorial, background и automation changes. Это подтверждает только покрытые проверки, не полную русификацию всего приложения.
- Readiness: **72% provisional**. Процент не повышать: полный аудит всех пользовательских строк, нативных динамических ошибок, словарей и placeholders ещё не закрыт.
- Ограничения: не менять `main`, не сливать PR, не делать release/deploy, не устанавливать APK и не запускать физические тесты без разрешения.

## Следующее продолжение
1. Дождаться CI #580 на актуальном PR-head; проверить оба job, localization/widget tests, debug APK и checksum.
2. Если падает проверка — исправить первопричину и проверить новый exact-head SHA.
3. Продолжить аудит динамических исключений в native bridge, пользовательских ошибок камеры/установщика и фоновых результатов.
4. Завершить проверку всех словарных дубликатов/placeholders и повторить скан после исправлений.
5. После документальных обновлений получить зелёный CI на конечном HEAD и сохранить артефакт/checksum.

---

# Статус локализации Heracles RU

Обновлено: 2026-12-25

## Точка синхронизации
- Репозиторий: `turunovmk-svg/heracles-ru-translation`
- Рабочая ветка: `fix/russian-locale-actually-applied`
- PR: [#1](https://github.com/turunovmk-svg/heracles-ru-translation/pull/1), открыт, draft, не слит.
- `main`: `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`, не изменён.
- Run [#315 / 51772628701](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51772628701) на SHA `41bf9a953363f0b1d8a4c625f489bffd7f8fef40`: Flutter analyze **success**, локализационные тесты **failure** (3 теста), core/backend job **success**. Локализационные тесты выявили конфликтующие дубликаты пяти ключей между `ru_common.dart` и `ru_screens.dart`, несоответствие перевода `操作失败` и устаревшую проверку строки `r.message` в source-coverage тесте. Widget/regression tests и сборка APK были пропущены; артефактов нет.
- Следующий пакет устраняет эти три причины: согласованы канонические переводы дубликатов, исправлено ожидание для `操作失败`, обновлена проверка nullable fallback в onboarding. Результат пока не подтверждён CI.
- Следующий связный исправляющий пакет сохранён в коммите `635d20fbb4973edad75e1bb4a2f1c8dd7365c9d1`; в нём синхронизированы пять повторяющихся ключей словаря и поправлена source-coverage проверка onboarding. Результат нового CI ещё не получен.
- Run [#317 / 51772968122](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51772968122) на SHA `379a8111e842b7e15f6f0ad69c00bd8aff10bd35`: Flutter analyze **success**, localization checks **success**, core/backend job **success**. Widget/regression suite failed on one assertion in `app_update_service_test.dart`: expected the previous generic wording `Не удалось выполнить операцию.`, while the canonical dictionary now returns `Операция не выполнена`. APK build/upload did not run; no artifact.
- Исправление теста обновления приведено к каноническому словарному fallback `Операция не выполнена`; оно будет перепроверено на следующем CI.
- Изменение теста сохранено в коммите `fe87496d2c63323381ad4536c79f0e1a14efe083`; нужно проверить новый workflow на итоговом HEAD.
- Run [#319 / 51773213624](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51773213624) на точном SHA `b4f8d2884255630ff73cb9a0f263e2cf3e83a3ef`: **успех**. Успешны Dart core/backend, Flutter analyze, forced-Russian/localization checks и core widget/regression tests; debug APK собран, checksum вычислен, артефакт опубликован.
- Артефакт `heracles-ru-debug-apk`, ID `17843694726`, размер архива `113726715` байт. SHA-256 архива: `9ef7e8fc141ec0b62199083cb12a9460edfba0caea9b3fcffc5d1a6b942eb843`. SHA-256 APK из опубликованного артефакта: `14ff2bb8e7bd0396d27436d0285a76d16acc36ad3b3f77471bb2e73482cb4650`.
- После успешного CI #319 аудит выявил непереведённые пресеты провайдеров, строки проверки подключения и подсказки лимитов модели. Они исправлены в коммите `6a19c7bb7c133589e90fb0ac24e28cff15155647`; точный HEAD прошёл CI #320.
- Run [#320 / 51774229810](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51774229810) на SHA `6a19c7bb7c133589e90fb0ac24e28cff15155647`: **успех**. Dart core/backend, Flutter analyze, forced-Russian/localization checks, widget/regression tests, сборка debug APK и загрузка артефакта завершились успешно.
- Артефакт `heracles-ru-debug-apk`, ID `17844293247`, размер `113730665` байт; SHA-256 архива `2565ed08bf3db16d431daea0aed52376043db31ab2892676ef1c3b3dc77d959a`. Этот checksum относится к ZIP-артефакту GitHub Actions.
- Пакет терминала и предпросмотра реализован в коммите `dc00a9f7e519c5fdfa8a776c63b86828cb809ed7`: русифицированы пресеты и справка встроенного терминала, пустой HTML fallback, число страниц PDF и пользовательские сообщения экспорта/сохранения; добавлена source-coverage проверка. В следующем коммите `e75386f6605471e4d41319e55e1f8615e2f28bbe` исправлен шаблон тестового ожидания, а `ba65ea1e276d5938f80394cd91560e365f748d57` перенёс регрессионный тест внутрь `main()`.
- Исправление конфликта словаря `分享失败` сохранено в коммите `9249e4ec5a210ec0f97f1bf29d5714e695057ef1`: оба словаря теперь используют `Не удалось поделиться файлом`, что согласуется с file-preview regression test.
- Run [#326 / 51775704229](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51775704229) запущен для PR-head `4668c0b2c77ee24408fc820ce3241f0b014a16f2` (включает исправление словаря и эту запись статуса). На момент последней проверки обе задачи — Dart Core & Backend Tests и Flutter Analyze, Widget Tests & Debug APK — **in progress**; артефактов пока нет. Итог не подтверждён.
- Run #325 checkout использовал merge SHA `85555ebcb3a66901df645720a6a40e428a11dabb`, объединяющий PR-head `3ed8c27e3a1d54560115735fa87b2f411d81af60` с неизменённым `main`. Flutter analyze и Dart core/backend были успешны, локализационный набор провалился на 2 проверках из-за описанного конфликта.
- Readiness остаётся **72%** до полного зелёного CI и продолжения аудита. Не сливать PR, не выпускать релиз, не развёртывать и не устанавливать APK; ручные тесты на устройстве — только по отдельному разрешению.
- Не сливать PR, не выпускать релиз, не развёртывать и не устанавливать APK; ручные тесты на устройстве — только по отдельному разрешению.

## Предыдущий подтверждённый CI (до запуска #319)
- Run [#274 / 51769124463](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51769124463) на точном HEAD `b676acf7a94b8ad995555a886bd3c97243d2afc7`: **успех**.
- Flutter analyze, проверка принудительной русской локали, widget/regression tests, сборка debug APK и загрузка артефакта завершились успешно.
- Dart core/backend analyze и тесты завершились успешно.
- Артефакт `heracles-ru-debug-apk`, ID `17841329859`, SHA-256 архива: `e4ccfc5a42c1f35cdb4e4ac198641599010e2c8f1fd89d6e87f1c2f380d3fa59`. Он привязан именно к указанному SHA. Это контрольная сумма архива GitHub Actions, не установленного APK.
- Успешный CI доказывает прохождение имеющихся проверок, но не полное отсутствие китайских пользовательских строк.

## Последний пакет до этого CI
- Переведены пользовательские ошибки/ответы capability для настроек.
- Переведены видимые инструкции и статусы Goal Mode, сообщения дочерних агентов, сообщения ботов и WeChat; протоколы `GOAL_*`, парсерные префиксы и машинные ключи сохранены.
- Добавлен регрессионный тест на эти сервисы.
- Проверка CI #274 подтвердила успешный анализ, тесты и сборку артефакта.

## Что делается следующим пакетом
- Добавлены словарные переводы для оставшихся типовых результатов установщика навыков: недоступный глобальный каталог, отсутствие прочитанных файлов, отсутствие пригодных файлов и неизвестный формат.
- Исправлена последняя прямая китайская подпись загрузки файла в voice service: теперь она использует `tr()`, как и соседние пути.
- Добавлен регрессионный тест на эти исходы и на отсутствие прямого китайского сообщения о загрузке.
- После обновления через GitHub API новые workflow runs не появились на новых SHA: вероятное ограничение триггера для API-authored commits. Это не считать проверкой CI. Нужен запуск с обычным push/ручным запуском workflow на актуальном HEAD.
- Неизвестные FileSystemException в загрузчике обновлений проходят через trUserMessage(); добавлен тест, что неизвестная китайская ошибка не выходит в русское UI.
- Уведомления о пагинации длинной истории и предупреждения о старом host в session_store теперь локализуются через словарь, включая случаи, когда последние сообщения могут отсутствовать из-за лимита 1 MB; добавлены тесты динамических placeholders.
- Новый аудит voice settings выявил пользовательские sink-поля, куда напрямую выводились динамические ошибки из voice service: `bundledStreamingError`, `state.error`, `prepareError`, `result.failures.first` и `result.message`. Все пять путей теперь проходят через `trUserMessage()` в `1e7c811a54f9a5dc8eb5dc0b5289a4c0d6f820ea`; добавлена статическая регрессионная проверка в `1a55e65609a4b72c5da814d1b0b9ee3f8dd81424`.
- Следующий связанный аудит выявил прямые динамические ошибки на `skills_screen.dart`: ошибка установки, ошибки `SkillsService`, исключения переключения, `snap.error` и отдельные `snap.errors` отображались без `trUserMessage()`. Все эти UI sinks теперь используют общий безопасный переводчик в `9a8a0f25a4b3a4ee6661a1a54640a3ae40aafc00`; регрессионная проверка расширена в `3a99e7c0b1159b0ffa8a459a041edef423acd84e` и переименована в `199ba46f29b085a1f52c85e42475d7edc777be8b`.
- Масштабирование на экран настроек/памяти: динамические ошибки разрешений, файловых операций, чтения памяти, записи/удаления, обработки предложений и экспорта резервной копии теперь проходят через `trUserMessage()` в `354b7adf9feada5f1e4bced033219731c83e8cbd`. Проверка UI-sink расширена на эти пути в `777968476c560766c9202a2afa09db266a08813f`.
- Новый крупный пакет динамических ошибок в восьми экранах: Agent Files, Automation, Workspace sync в Chat, onboarding voice, Sandbox/Build Suite, Wireless ADB, Search settings и MCP. Динамические сообщения и исключения проходят через `trUserMessage()` до отображения; это важно, потому что неизвестный CJK-текст превращается в нейтральное русское «Операция не удалась», а не выводится как исходный китайский. Изменения в коммитах `2ddb3223ce534f16ef92c6f19d9a3b294a09ea67`, `f24f355c06cf081d501023f37bf851652da6c99c`, `ece955e6ecd3070904463bfd4b8b7f67b7a952f0`, `ae16c217977d8fc0187cbf8dafd7d97617d39848`, `eaa5c6738b1735aaa7f1e63231c45111568f5335`, `cfc47dc4a10b66e9e854f9ed6eeef72a41a47128`, `adabf593ce7d37cbc49661cee70a0d3039663e33` и `b5b835cd33678acab410d84f70babe74d09727d6`. Добавлена статическая проверка всех восьми экранов в `7ee7effb11949bd0f090f44c95e06a8b8959ac9d`; последующие правки проверки — `5611489e7f96909ec8617dfbf18e9bde28c0dc4f`.
- Продолжен аудит ещё четырёх пользовательских областей: JEV diagnostics/model fetch, onboarding model fetch + sandbox activation, robot access tests, и runtime agent notices/workspace open errors. Сервисные сообщения теперь локализуются до показа; успешные проверки роботов используют отдельные русские статические статусы «Подключение успешно»/«Отправлено», чтобы неизвестное китайское сообщение об успехе не маскировалось как ошибка. Коммиты: `e949c81805ee437812e619e2857578b065d9a381`, `e2d093bf9bbbf3277edfc4bb9a30ff27d3f8908f`, `0501ed49fdd8b3816a6b8615aeb16e60de493681`, `8451041ad1b9ae333e771f05de36d07061d0ec43`, `f9f615a54b2df8d2c6adec305cfb5463fac2c484`, `f0655696e0b64b57adb4835fb3ecb5e618775540`, `949c67267d0868894a9e9002e81f10c1f0535640`. Added regression guards in `98b4d959242a25aeb9a228a7c6edf676b14e0091` and `a1033c4d2c7f4e406f170f8894ef8050b1fef7f2`.
- Закрыт ещё один динамический sink: уведомления голосового ввода в групповом чате теперь проходят через `trUserMessage()` (`c29dc06e1ab985c8366e1953a13cbd8ab1cf057e`), а source-coverage тест проверяет этот путь (`c4b9f5c1a70a397b7b6d76910b6d8e80634562c2`).
- Новый пакет: upstream release notes с китайскими символами больше не попадают напрямую в русское UI: вместо них показывается русское пояснение; английские/русские release notes сохраняются. Добавлен регрессионный тест.
- Ошибка `Undefined name 'f'` в source coverage test исправлена raw-string assertion в SHA `4f1184a76fa41cb2d02f9aac147f2f4fbdfc67d9`.
- CI для новых API-коммитов автоматически не запустился. Для ручной проверки добавлен `workflow_dispatch`; пока запуск и проверка точного HEAD не завершены, пакет считается непроверенным.

## Ограничения аудита
Статический тест не является полноценным Dart-парсером. Он проверяет литеральные ключи `tr()` и часть прямых UI-sinks, но не доказывает локализацию динамических полей модели, всех сервисных результатов и текста, создаваемого агентом. Нельзя переводить API/tool identifiers, машинные значения протокола, имена файлов, пользовательские данные и внутренние диагностические коды без проверки контекста.

## Критерии готовности
1. Нет непереведённых китайских строк в пользовательских экранах, диалогах, доступности, уведомлениях, сервисных сообщениях и фоновых ошибках.
2. Подписи моделей, рекомендации, встроенные провайдеры и стандартные заголовки русифицированы; идентификаторы и пользовательские названия сохранены.
3. Динамические сообщения проходят через общий слой перевода либо имеют документированное исключение.
4. Тесты покрывают словарь, плейсхолдеры, прямые UI-sinks, агентские и фоновые сообщения.
5. Analyze, widget/regression и backend tests проходят на точном HEAD; CI публикует артефакт для того же SHA.
6. Ручная проверка основных экранов — только после отдельного разрешения.

## План оставшихся работ
1. Закрыть аудит оставшихся прямых UI-строк в браузере, истории/сессиях, интеграциях, доступности и подсказках.
2. Проверить все динамические ошибки и уведомления: неизвестные CJK-строки должны получать безопасный русский fallback, а технические коды и пользовательские данные — сохраняться.
3. Проверить дубликаты словарей, плейсхолдеры и конфликты переводов.
4. Запустить полный CI на итоговом HEAD и сохранить SHA, статусы заданий и checksum артефакта.
5. Пересчитать готовность по закрытым критериям, а не по числу коммитов. PR не сливать без разрешения.
## Оценка
Остаётся **72% предварительно** до завершения измеримого аудита. Процент не повышается, пока не определён и не закрыт остаток по полному покрытию пользовательских строк; это не утверждение, что покрытие локализации равно 72%.

## 2026-12-25 — Sandbox environment dynamic-message audit
- Fixed the raw `riskNote` UI sink in `app/lib/widgets/sandbox_env_section.dart`: known warning phrases are translated while preserving the key security boundary that enforcement is policy-level, not hard isolation; unknown residual Chinese text falls back to a Russian warning rather than being shown verbatim.
- `tierNote`, install/uninstall failure details, registry warnings and environment-service exceptions are now passed through `trUserMessage()` before display, preventing unknown Chinese diagnostics from leaking into the Russian UI.
- Updated `sandbox_env_section_test.dart` to assert semantic Russian risk text and no CJK leakage for dynamic failures. This change has not yet been validated by CI on its resulting exact HEAD.
- CI #327 on `f80aa4c5e0a60acdc273a370d8d05617c8785a94` was still in progress at the last poll: localization/analyze, widget/regression and core/backend tests passed; APK build step remained active and no artifact was published. Its status is stale and must be rechecked after this patch.
- Readiness remains **72% provisional**; no merge, release, deployment, APK installation or physical-device test performed.

## 2026-12-25 — Exact-head CI and sandbox result wording
- CI [#328](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51776400468) completed **success** on exact HEAD `d3fedf3f1ba082f63f3015753e82d18c84a6eba6`: Flutter analyze, forced-Russian/localization checks, widget/regression tests, Dart core/backend tests, debug APK build/checksum and artifact upload all passed.
- Artifact `heracles-ru-debug-apk` ID `17845815555`, archive size 113,732,596 bytes, SHA-256 `e62f6ad6adcf326df05ddd03c1f6ce4e66345d811b272685700d1d326d67f0cb`; artifact expires 2027-01-01. No device installation/test performed.
- Follow-up audit found awkward Russian failure phrasing `Установка не выполнены`. Changed to natural action-specific messages `Не удалось установить` / `Не удалось удалить`; updated test and stale comments to reflect semantic Russian risk-note handling. This follow-up requires its own exact-head CI.
- PR #1 remains open/draft/unmerged; `main` remains `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`. Readiness remains 72% provisional.

## 2026-12-25 — Device capability response localization follow-up
- Localized user-facing response text in `app/lib/services/device_extra_capabilities.dart`: clipboard read/write outcomes, TTS responses, controlled-shell guidance, file/image selection guidance, offline OCR/transcription availability, skill state, MCP status, and session search results now use Russian.
- Localized `app/lib/services/device_browser_capability.dart`: unavailable-browser responses and the empty JavaScript-console status are Russian.
- Added a source-coverage regression test in `app/test/russian_source_coverage_test.dart` to assert these capability responses stay Russian and the targeted raw Chinese messages do not return.
- Current branch HEAD is `77803e88608bcfae32ffa6d03a4616fd0cfba56b`. The code commits are `1adc64015a2ea12d2745fb7a9b6953da03346603` and `c49e73f3f39111099e6069f8bd3cf6a7f036ec76`; the regression test is `77803e88608bcfae32ffa6d03a4616fd0cfba56b`.
- These commits were authored through the GitHub Contents API; no new Actions run is currently associated with the latest HEAD, so this package is **not yet CI-verified**. CI #329 (`51778707343`) on the earlier SHA `3c013976cc30dbe34b70e2ac6affc50a471ceba0` ended **cancelled**: localization/analyze, widget/regression tests and Dart core/backend jobs had passed, but APK build/checksum was cancelled and no artifact was published. Do not treat it as a green exact-head run.
- Next audit target: direct capability/tool responses in `device_capabilities.dart` and internal session-store errors. Translate only user/agent-visible messages; preserve protocol identifiers, paths, technical codes, and diagnostic values. Then obtain exact-HEAD CI evidence using the available workflow trigger path before marking this package verified.
- PR #1 remains open/draft/unmerged. `main` remains `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`. Readiness remains **72% provisional**; no merge, release, deployment, APK installation or physical-device test performed.

### CI state correction
- Polling after the capability commits showed CI #329 was cancelled at `2026-12-25T11:37:47Z`; it did not finish APK build/upload. The latest branch SHA at this checkpoint is `69a71187f47ad878ad8d6d2d960a0d6fdf93ee29` and has no associated Actions run. Need a new exact-head run before claiming this package validated.

## 2026-12-25 — Device capability localization batch
- Continued the direct tool/capability audit in `app/lib/services/device_capabilities.dart`. Localized 32 user-facing strings covering accessibility observation, device bridge diagnostics, workspace path guidance, binary file operations, edit safety errors, command cancellation, sandbox readiness, search results, and URL validation. Technical identifiers, paths, exit codes, and protocol field names were preserved.
- Added a source-coverage regression test in `app/test/russian_source_coverage_test.dart` that asserts key device-capability messages use Russian and the targeted Chinese user-facing literals do not return.
- Latest code/test checkpoint before this documentation update: `d71e8c84a21f98b2f8cfccbc978eae8f5e74dbd0`. GitHub reported a pending PR workflow run `51779222957` for that checkpoint. This run must be inspected; no success is claimed yet.
- The previous CI #329 (`51778707343`) remains cancelled on an older SHA; its APK build and artifact upload did not complete. CI #328 is also older and cannot validate the new capability changes.
- `session_store.dart` remains a follow-up audit target. Its error strings often participate in internal sentinel checks (`contains('不存在')`, `contains('未知方法')` etc.); do not blindly translate those internal sentinels. Prefer translating only the final user-visible presentation boundary or adding a stable error code.
- PR #1 remains open/draft/unmerged. `main` remains `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`. Readiness remains **72% provisional**; no merge, release, deployment, APK installation or physical-device test performed.

## 2026-12-25 — Expanded device capability and workspace localization
- Added a second focused batch in `app/lib/services/device_capabilities.dart`: localized 31 additional user-facing messages for workspace listing, file-not-found/invalid-path guidance, binary read/write errors, safe file-edit responses, command output truncation, sandbox command status, skill installation availability, and web text extraction.
- Expanded `app/test/russian_source_coverage_test.dart` with Russian-output assertions and negative assertions for the corresponding Chinese UI/tool strings. One broad assertion was narrowed after confirming its Chinese token remained only in a source comment.
- Latest branch HEAD after these changes is `c8ed4f25821eb2167c78d0d611101f975b83ff2b`. Earlier workflow run `51779222957` (run #335) was observed on `d71e8c84a21f98b2f8cfccbc978eae8f5e74dbd0`; its checkout was cancelled when subsequent branch commits arrived, so it is not valid verification for the current HEAD. No green exact-head run is claimed.
- The GitHub workflow `ci.yml` supports `workflow_dispatch`, but the currently available GitHub connector exposes no workflow-dispatch action. Push/PR runs have been cancelled by later commits during this editing batch. Stop making source changes after the next coherent checkpoint and allow the latest run to finish before further work.
- Session-store localization remains deliberately pending: many `session_store.dart` messages double as internal sentinel strings, so translating them without separating stable error codes from presentation could break fallback behavior. Next, audit how `lastError` reaches UI and add a translation boundary or stable error enum before changing these strings.
- PR #1 remains open/draft/unmerged. `main` remains `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`. Readiness remains **72% provisional**; no merge, release, deployment, APK installation or physical-device test performed.

## Исправление CI на HEAD 859807a4 и следующий HEAD
- Run [#328 / 51784084633](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51784084633) был запущен на точном HEAD `859807a4da8bb3790a1d898e0c0027531d1ff7a8`. Flutter analyze остановился на ошибке в новом тесте `app/test/session_store_ensure_dirs_test.dart`: тест использовал несуществующее поле `CapabilityResult.text` и тип из неправильного импорта. Контракт из `backend/lib/src/capability/capabilities.dart` подтверждает, что `CapabilitySuccess.data` — поле с текстом результата.
- Исправление записано коммитом `aeb704fc0f7dcc197dd50a2f8d4a0fe7eb9a6f7b`: тест теперь проверяет `CapabilitySuccess.data`. Текущий PR-head — этот SHA; новый CI run для него пока не появился, поэтому исправление ещё не подтверждено CI. Старый run #328 не является доказательством для нового SHA.
- `main` остаётся на `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`; PR #1 открыт, draft, не слит. Установка APK и тестирование на физическом устройстве не выполнялись.


## 2026-12-25 — Exact-head CI #353 completed successfully
- Run [#353 / 51784712216](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51784712216) завершился **success** на точном PR-head `4b09679ef4a2f70a55981dfb54cc4b365c60c4a7`.
- Успешны оба job: `Dart Core & Backend Tests` и `Flutter Analyze, Widget Tests & Debug APK`. В Flutter job успешно завершились analyze, принудительная русская локаль/локализационные проверки, widget/regression tests, сборка debug APK, вычисление checksum и загрузка артефакта.
- Артефакт `heracles-ru-debug-apk`, ID `17848886476`, размер архива 113,733,930 байт; SHA-256 архива `11fc67c82401bb73a6e5e1371b1351da30c76c2037e950f2013d600490e8766f`. Артефакт связан с тем же SHA `4b09679ef4a2f70a55981dfb54cc4b365c60c4a7`, истекает 2027-01-01. Это checksum ZIP-артефакта, а не отдельного APK.
- Причина предыдущего падения source-coverage теста — избыточное экранирование Unicode-диапазона CJK — исправлена в `4b09679ef4a2f70a55981dfb54cc4b365c60c4a7`; точный HEAD подтвердил прохождение локализационного теста.
- Workflow concurrency исправлен в `9f88e61b30823c0312bec8db7d1856615ab98a54`: группа включает workflow, ref и SHA, поэтому новый push больше не должен отменять CI для другого commit SHA. Повторный запуск того же SHA может заменить попытку.
- PR #1 остаётся открытым/draft/не слитым. `main` не изменён: `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`. Никакой APK не устанавливался, физическое устройство не тестировалось.
- Статус готовности остаётся **72% предварительно**: один зелёный exact-head CI подтверждает текущий набор проверок, но не доказывает полное отсутствие всех непереведённых строк. Следующий шаг — обновить оставшиеся документы проекта единым согласованным пакетом и продолжить целевой аудит пользовательских строк, затем снова проверить exact-head CI.


## 2026-12-25 — Session-store and chat exception localization verified

- Exact-head CI [#359 / 51789107285](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51789107285) завершился **success** на PR-head `68618adbb9fe03c958906993d798861b664b5753`.
- Успешны оба job: `Dart Core & Backend Tests` и `Flutter Analyze, Widget Tests & Debug APK`. Flutter job завершил analyze, проверки принудительной русской локали, localization checks, widget/regression tests, debug APK build, checksum и upload.
- Артефакт `heracles-ru-debug-apk`, ID `17850471091`, размер архива 113,743,860 байт; SHA-256 архива `a7ae0de836e0f57db0020b1deda1e040634b146d179bb749aa71d1e6b3535b49`. Это checksum ZIP-архива, не отдельного APK. Артефакт не устанавливался.
- В `session_store.dart` пользовательские ошибки направляются через `trUserMessage()`, а регрессионный тест подтверждает, что неизвестный китайский текст получает нейтральный русский fallback без CJK-утечки. Внутренние sentinels не переводились вслепую.
- В `chat_screen.dart` все шесть динамических исключений, передаваемых в UI как `args: {'error': e}`, заменены на `args: {'error': trUserMessage(e.toString())}`; source-coverage test предотвращает возврат этих сырых интерполяций.
- Последний кодовый HEAD, подтверждённый полным CI: `68618adbb9fe03c958906993d798861b664b5753`. Документационный коммит после него потребует отдельного exact-head CI.
- PR #1 остаётся open/draft/unmerged; `main` остаётся `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`. Нет merge, release, deployment, установки APK или теста физического устройства.
- Readiness остаётся **72% provisional** до завершения оставшегося аудита экранов, динамических sink-путей и словарей.

- Продолжение целевого аудита выявило ещё один динамический UI-sink в JEV diagnostics: `serverMessage` отображался как «message» без обработки и мог вывести неизвестный китайский ответ сервера. Исправлено в `jev_settings_screen.dart` через `trUserMessage()`; source-coverage regression test проверяет границу и нейтральный русский fallback. Это исправление пока не проверено CI.

- 回归测试在静态检查时发现并立即修正了测试本身的两处 Dart 写法问题：字符串断言避免意外插值未定义的 `d`，CJK 正则使用正确的 raw Unicode range。当前最新测试改动仍需 exact-head CI 证明可编译、可通过。

- При проверке всех зависимых assertions найдено ещё одно устаревшее ожидание JEV widget test: оно требовало показать сырой китайский `serverMessage`. Ожидание изменено на нейтральный русский fallback; оригинальный сырой ответ по-прежнему сохраняется в raw diagnostics/copy-details для отладки. Новый тестовый коммит также ждёт exact-head CI.

- Дополнительный аудит `FriendlyError.format()` выявил аналогичную утечку неизвестных английских ошибок провайдера в русскую локаль: ранее fallback срабатывал только для CJK. Теперь все неизвестные ошибки в RU режиме получают нейтральный русский fallback; zh/en сохраняют прежнее поведение. Добавлен тест на английский сырой текст. Новый код ещё ожидает CI.

- Проверил точный текст fallback по `ru_common.dart` и сразу исправил тестовое ожидание: фактическая строка словаря — «Неизвестная ошибка; попробуйте снова». Это не меняет UI-логику, но предотвращает ложное падение регрессионного теста.

## Continuation checkpoint — 2026-12-25

- Latest code/test commit before this checkpoint: `e88c05c32535ffbe69ee104ad119ccba444067c2`.
- Additional confirmed issue: `FriendlyError.format()` returned arbitrary unknown English provider errors unchanged in Russian mode, although CJK errors already used a safe fallback. Changed Russian-mode fallback to cover all unknown raw provider messages; zh/en behavior remains unchanged.
- Added regression test for unknown English provider error and corrected its expected text to match the canonical `ru_common.dart` value: `Неизвестная ошибка; попробуйте снова`.
- JEV diagnostic UI-sink fix and its widget/source coverage assertions remain in the same branch history.
- CI #363 / run `51810395402` is still running on the earlier SHA `0b35993dac251ac2d94c4add309d50aa4501781a`; backend/core job succeeded, Flutter job passed analyze/localization/widget tests and was building the debug APK at last poll. It does **not** verify the newer commits.
- PR #1 remains open/draft/unmerged; `main` remains `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`. Readiness remains 72% provisional. No APK install, device test, release, deployment, or merge.


## Continuation checkpoint — 2026-12-25 evening

- Current code/test HEAD: `c0206510ba03e7f3959fa7f140e9dd1388a5dd3b`.
- CI run [#366 / 51810764184](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51810764184) failed on previous HEAD `a7baaedc7e6625d51f135473e95a96ae5db8edbf`. Backend/core tests passed; Flutter regression tests reported 3 failures, including two checks expecting the specific Russian workspace-creation error bubble. The cause was confirmed in `FriendlyError.format()`: the new RU fallback treated an already-localized Russian message as an unknown provider error and replaced it with a generic message.
- Fixed immediately in `b2a23831f67b7b2887f12177ad5749b709cdf4fc`: preserve already-Cyrillic Russian messages, while unknown English/CJK messages in RU mode still use the neutral Russian fallback. Added a regression test in `c0206510ba03e7f3959fa7f140e9dd1388a5dd3b` to protect both behaviors.
- The new code/test HEAD has not yet received an Actions run; no green status is claimed. The last successful full exact-head CI remains #359 on older SHA `68618adbb9fe03c958906993d798861b664b5753`, so it does not validate these recent changes.
- PR #1 remains open/draft/unmerged. `main` remains `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`. No merge, release, deployment, APK installation, or physical-device test.
- Next: inspect the full #366 log for all three failures; obtain exact-head CI for the current commit; continue the user-visible dynamic-error audit across remaining settings, browser, history, integration, and accessibility surfaces; fix confirmed leaks with regression tests. Readiness remains **72% provisional** until the audit and exact-head CI are complete.

- Follow-up to the #366 log review: the third failure was the newly added test's CJK regex, which accidentally escaped the Unicode range twice. Corrected the assertion in `5ecd7dda767005d1c8b87d094d99f0efa749a43b`; the two workspace bubble failures share the now-fixed `FriendlyError.format()` behavior. The corrected test and code have not yet been validated by a new run.


## Continuation checkpoint — 2026-12-25, audit resumed

- Latest code/test commit at the time of this checkpoint: `3e48f6eb79daadbf9f19ce3f76925ba6968677b0`. It follows `45f129157c2e07c6b15e6f535b805285978b0855` (mixed-language fallback), `3395f4982c5f7e7093c632c8b2233995ad8654c9` (regression test), and a related batch of screen-boundary fixes.
- New confirmed defect: `FriendlyError.format()` previously preserved any unknown message containing Cyrillic, which allowed mixed Russian/English exception text such as `Ошибка запроса: SocketException: Connection reset by peer` to leak into RU UI. It now treats any Latin-bearing unknown fallback as unsafe in RU mode; known HTTP/auth/network errors still use their specific translations, and fully Cyrillic localized errors remain intact. Regression test added for mixed-language exception text.
- Broader screen audit found raw exception display sinks in MCP server loading, onboarding sandbox activation/status, robot-access QR flows, search endpoint loading, memory settings/snapshots, and generic JEV test failures. These now pass through `trUserMessage()` and `FriendlyError.format()` before entering visible UI state. Added source-coverage assertions for the affected screens. A second WeChat QR catch was found after the first edit and was corrected in `3e48f6eb79daadbf9f19ce3f76925ba6968677b0`.
- A second scan across the audited screen files found no remaining direct `$e`, `e.toString()`, or `e.message` exception sinks in those files; the remaining regex matches were timestamp/filename formatting, not exception output. This is a targeted source scan, not proof of whole-app completeness.
- CI [#370 / 51811254023](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51811254023) is running on older code/test SHA `5ecd7dda767005d1c8b87d094d99f0efa749a43b`: backend/core job succeeded; Flutter job reached debug APK build/checksum at last poll. It does **not** validate the newer mixed-language fix or screen-boundary audit commits.
- The branch head is newer than run #370, so exact-head CI is still required. Do not report a green result for the latest code until a run's `head_sha` matches the final reviewed SHA and both jobs succeed.
- PR #1 remains open/draft/unmerged; `main` remains `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`. No merge, release, deployment, APK installation, or physical-device test.
- Readiness remains **72% provisional**. Next: run exact-head CI, fix any test/analyze/build failure immediately, continue auditing other screens/services and dictionary placeholders, then reconcile the ledger with actual evidence.


## Continuation checkpoint — 2026-12-25, second audit batch

- Latest code/test HEAD before this documentation update: `42b30eb3e8696bd498d979f0bb51282767c101f7`.
- The mixed-language error regression initially expected the generic fallback, but CI correctly selected the more specific translated network error for `SocketException: Connection reset`. The test expectation was corrected in `dfb54dc0e82f0b55d1d0d9ab6539e43ac3209f41` to require the specific Russian network message and verify that English exception terms are absent.
- A test-only analyzer defect was found immediately: source-coverage assertions interpolated the variable `$e` instead of matching the literal source marker. Corrected them to raw Dart strings in `00d7b642fc2eec90414efa99f70b3a72505a3348`. Earlier runs #377/#378 failed for this test-source defect; those runs predate the correction and do not validate the current head.
- Extended the dynamic-error audit beyond caught exceptions: onboarding Termux error results, robot-access result messages, and voice-model state/preparation errors now pass through `trUserMessage()` plus `FriendlyError.format()`. Source-coverage tests assert these boundaries. Latest related code commits: `96b3cce400a62b0d1d476a3ba6dba00145100eae`, `a76e57f47d46dc120e4026d0550ddcbc93c813a4`, `3e0aaffdb917a4111ddfb940e265f39fb9f38681`, and test commit `42b30eb3e8696bd498d979f0bb51282767c101f7`.
- CI #382 on SHA `dfb54dc0e82f0b55d1d0d9ab6539e43ac3209f41` was still running at last poll; it predates the newest service-result sanitization and source-coverage assertions. Exact-head CI for the current final SHA is required.
- PR #1 remains open/draft/unmerged; `main` remains `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`. No merge, release, deployment, APK installation, or physical-device test.
- Readiness remains **72% provisional**. Next: verify the newest exact-head CI, fix any remaining failures, continue the audit across service-to-widget error paths and dictionary placeholders, and only then update the readiness estimate.


## Final checkpoint for this continuation — 2026-12-25

- Latest code/test HEAD: `581366d4b8d87983bdf5efceb90381abd4211330`.
- Additional caught exception paths were fixed after the previous checkpoint: search-settings save/clear errors and settings-screen model-catalog errors now pass through the safe formatter; source-coverage assertions were extended accordingly.
- Source-coverage test assertions that contain literal `$e` now use raw Dart strings. This addresses the analyzer errors reported by earlier run #377 (SHA `6a05c40df2fabfe30992c774a4283a73674c99c7`), which predates the raw-string correction.
- The specific mixed-language regression expectation was corrected at `dfb54dc0e82f0b55d1d0d9ab6539e43ac3209f41`: the test input contains a recognized network exception, so the intended result is the specific Russian network error, not the generic fallback.
- Runs #385 / `51811835181` (code/test SHA `42b30eb3e8696bd498d979f0bb51282767c101f7`) and #387 / `51811863140` (docs SHA `3a67486d58d611266d659d81bdea43ea382325bf`) were still in progress at last poll. Neither validates latest SHA `581366d4b8d87983bdf5efceb90381abd4211330`.
- The branch has many parallel Actions runs because each commit gets its own SHA-specific workflow group. Older failures #373–#380 belong to earlier commits and include defects corrected later; they must not be used as status for the latest commit. Obtain a new exact-head run and only accept success when both jobs finish successfully on the matching SHA.
- PR #1 remains open/draft/unmerged; `main` remains `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`. No merge, release, deployment, APK installation, or physical-device test.
- Readiness remains **72% provisional**. Next action is exact-head CI; then inspect all failures, fix immediately, continue service-result audit and dictionary/placeholder review.


## Follow-up — source-coverage expectation corrected

- Latest code/test SHA: `c54f006b970435c22f5c987e3683744bbb23393e`.
- CI #387 / `51811863140` failed the localization/source-coverage step because its older test expected robot-access errors to call `trUserMessage(r.message)` directly. The implementation now wraps those errors with `FriendlyError.format()`; updated both corresponding assertions in `c54f006b970435c22f5c987e3683744bbb23393e`.
- This was a stale test expectation, not a production-code regression. The corrected test commit has not yet been confirmed by CI. Run #392 on older SHA `9cddd0f4a5821e6462bf922fc0b3bb9b4054b670` is still in progress and does not include this correction.
- Latest branch HEAD will be newer after this note; wait for its own exact-head run before claiming success.


## Latest code/test checkpoint — 2026-12-25

- Latest code/test SHA: `a20534a2783ff88e055361980ce2f3775eaf2b60`.
- Added a separate regression test for an **unknown** mixed-language message (`Ошибка провайдера: Unexpected payload marker`). The earlier SocketException test correctly exercises the specific network-error translation; it does not by itself test the generic mixed-language fallback branch.
- CI #387 failed because source-coverage expected the old direct robot-access error expression. Updated those assertions in `c54f006b970435c22f5c987e3683744bbb23393e`; earlier failures are stale-SHA evidence only.
- CI #396 / `51812143651` is running on the latest code/test SHA `a20534a2783ff88e055361980ce2f3775eaf2b60`; at last poll Flutter setup was running and the backend job was queued. No success claim yet.
- This checkpoint will be followed by a docs-only commit, so verify Actions against the resulting final branch HEAD as well. PR #1 remains open/draft/unmerged; `main` remains `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`. No merge, release, deployment, APK installation, or physical-device test.


## Актуальная контрольная точка — 2026-12-25, после проверки CI #398

- Текущий кодовый/тестовый HEAD: `e84ac693caa4680eb5ce3e2fd0745bd432d65448`. В коммите `2890c012b44a34c490230de7caec8570abafd832` изменён `app/lib/i18n/l10n.dart`: `trUserMessage()` больше не возвращает неизвестное английское сообщение как есть; для неизвестного текста только на латинице используется нейтральный русский fallback «Сообщение недоступно на русском языке». Уже русские сообщения остаются без изменений, китайские сообщения продолжают проходить существующие точные/динамические правила.
- В `app/test/russian_source_coverage_test.dart` добавлены проверки для неизвестного английского сообщения, английского исключения `SocketException: Connection reset` и сохранения чистого русского сообщения. Изменение теста — коммит `e84ac693caa4680eb5ce3e2fd0745bd432d65448`.
- CI #400 / run ID `51813219284` был запущен на точном code/test SHA `e84ac693caa4680eb5ce3e2fd0745bd432d65448`; при последней проверке он ещё выполнялся. Не объявлять изменения проверенными до получения итогового результата.
- Предыдущий CI #398 / run ID `51812220032` успешно завершил оба задания на старом HEAD `28e409afad3462edcd96f400ebe2a002acea2e57`: Dart Core & Backend Tests и Flutter Analyze, Widget Tests & Debug APK. Артефакт `heracles-ru-debug-apk`, ID `17858992203`, SHA-256 архива `bec5810693b705835642ed505a098c67c327f6a854b20e06a41d52e9e9390ea9`. Этот артефакт относится к старому SHA и не подтверждает новые изменения.
- Продолжение аудита обнаружило большой остаток китайских сообщений в `app/lib/services/device_capabilities.dart`: часть сообщений об ошибках, результатах файловых операций, поиске/веб-загрузке, shell, памяти и уведомлениях по-прежнему формируется непосредственно на китайском. Это реальная незакрытая область, а не только комментарии. Требуется перевести пользовательские/tool-result строки, сохраняя технические идентификаторы, команды, URL, пути и диагностические коды; добавить regression-проверки и повторить скан.
- Проверены выборочно `custom_mode_screen.dart`, `sandbox_screen.dart`, `skills_screen.dart`, `tutorial_screen.dart`, `voice_call_screen.dart`, несколько экранов и виджетов: большинство статических надписей обёрнуто в `tr()`; отдельные строки в комментариях/причинах тестов не являются UI. Это выборочная проверка, не доказательство полного покрытия.
- Readiness остаётся **72% provisional**. Не повышать её до закрытия полного сканирования UI/сервисов/нативных сообщений и зелёного exact-head CI.
- PR #1 остаётся open/draft/unmerged; base `main` — `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`. Не выполнять merge, release, deploy, установку APK или тесты физического устройства.


## Следующий крупный пакет — Dart device capabilities и Android bridge (2026-12-25)

- Code/test SHA после пакета: `d36eb3039701ec11b8ccb6dceb9ae716d3ee46c9`.
- В `app/lib/services/device_capabilities.dart` переведены оставшиеся пользовательские/tool-result строки для канала устройства, путей и файлов, чтения/записи/патчей, glob/grep, shell, веб-загрузки и SSRF-отказов, уведомлений и памяти. Повторный скан файла показал **0 исполняемых строк с китайскими символами**; оставшиеся совпадения — комментарии.
- В Android bridge переведены сообщения ошибок файловой системы и доступа к файлам в `DeviceFs.kt`, сообщения установки/удаления навыков в `SkillsBridge.kt`, shell-ошибки в `DeviceShell.kt`, видимый текст уведомления и выбора файла/папки в `DeviceChannel.kt`, статусы встреч в `MeetingService.kt`, уведомления фоновых задач и инструкции производителя в `AgentChatService.kt`, сообщения сборки в `AgentBuildService.kt`, ошибки истории в `AgentSummaryHistory.kt`, а также ошибки и шаблоны памяти в `MemoryStore.kt`.
- Генерируемые `AGENTS.md` / `SOUL.md` шаблоны в `DeviceFs.kt` теперь русские. Технические коды, имена методов, URL, пути и параметры протоколов сохранены.
- В `app/test/russian_source_coverage_test.dart` добавлен guard, который проверяет отсутствие китайского в исполняемых строках `device_capabilities.dart` и в выбранных нативных bridge-файлах, а также проверяет ключевые тексты уведомлений. Source test был скорректирован так, чтобы не считать китайские комментарии доказательством непереведённого UI.
- CI #400 / run ID `51813219284` завершился **success** на более раннем SHA `e84ac693caa4680eb5ce3e2fd0745bd432d65448`: Dart Core & Backend Tests, Flutter Analyze, localization/forced locale, core widget/regression tests, сборка debug APK и загрузка артефакта прошли. Артефакт `heracles-ru-debug-apk`, ID `17859129876`, SHA-256 ZIP-архива `c03c3f3afe2c85631710a79135f1efdd052e2412934b52938960308d9a1e10d3`. Он **не подтверждает** нативные и Dart изменения, внесённые после SHA `e84ac...`.
- На актуальном SHA `d36eb3039701ec11b8ccb6dceb9ae716d3ee46c9` новый workflow run не найден. CI-запуск #400 не является exact-head доказательством. После последних изменений нужно получить запуск CI на актуальном HEAD и исправить любые падения.
- PR #1 остаётся open/draft/unmerged; `main` не изменён (`fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca)). Никаких release/deploy/установки APK или физических тестов не было.
- Readiness остаётся **72% provisional**: переведённые области выросли, но полный аудит всех Flutter, Kotlin, ресурсов, уведомлений, динамических sink-путей и словарей ещё не завершён.


## Актуальная точка продолжения — 2026-12-25, динамические ошибки

- Ветка содержит коммит `dda347f09f1432f9cb72f388f4fff66cead1a880`: результат автоматизации теперь проходит через `FriendlyError.format(reason).message`.
- Коммит `687e983daa1b110cee4bfff44b39f0ab6d698026` обновил `device_capabilities.dart`: часть динамических исключений обрабатывается через `trUserMessage()`; исправлена опечатка «Глобальная памятьпамять». Повторный поиск в исполняемых строках этого Dart-файла не нашёл CJK; оставшиеся совпадения находятся в комментариях.
- Добавлен source-coverage regression guard для capability/automation error sinks в коммите `890b528b5d6ff3d2b3ad3c6a4744a98ea256a19e`. CI для этого нового code/test SHA ещё требуется проверить; тест не запускался локально.
- Run [#540 / 51821034296](https://github.com/turunovmk-svg/heracles-ru-translation/actions/runs/51821034296) был **in progress** на SHA `dda347f09f1432f9cb72f388f4fff66cead1a880`: Flutter Analyze/Widget Tests & Debug APK и Dart Core & Backend Tests выполнялись; артефактов на момент проверки ещё не было. Он не покрывает более поздний тестовый коммит.
- PR #1 остаётся open/draft/unmerged; `main` остаётся `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`. Не выполнять merge/release/deploy, не устанавливать APK и не запускать физические тесты без разрешения.
- Readiness остаётся **72% provisional**. Полный аудит всех UI, native resources, динамических sinks, словарей и placeholders не закрыт.
- Следующий шаг: проверить CI для `890b528b5d6ff3d2b3ad3c6a4744a98ea256a19e`, исправить падения, продолжить систематический аудит остальных Dart/Kotlin UI-путей и повторить поиск после изменений.


## Актуальная контрольная точка — 2026-12-25, native/dynamic error audit и OSS reproducibility

- **Последний code/test SHA перед этим docs checkpoint:** `e92589490c8bd2800f27e73839bc1f933993c852`. Этот docs-коммит создаст новый HEAD; после него нужен CI на новом точном SHA.
- **PR #1:** открыт, Draft, не слит. `main` остаётся `fe84a266b19a91a18ac9601a9ce77fdc2fcf75ca`.
- В `automation_task_sheet.dart` восстановлен импорт `FriendlyError`, который обнаружил Flutter Analyze (#586). В `DeviceChannel.kt` и `DeviceShell.kt` убран произвольный `e.message` из пользовательских нативных ошибок/вывода; оставлен русский текст и технический тип исключения. Добавлены source-coverage assertions.
- `github_connect_sheet.dart` форматирует GitHub Device Flow failure через `FriendlyError.format()`; `meeting/organization.dart` форматирует validation error, а `meeting/workspace.dart` — динамический failure участника. В `bw_approval.dart` уже локализованные строки не прогоняются повторно через `tr()`, чтобы не получать «Перевод отсутствует».
- Генератор `app/tool/generate_oss_licenses.py` исправлен: все пользовательские `origin` labels в ручных записях теперь русские. `app/lib/data/open_source_licenses.dart` регенерирован по результату CI, в нём 97 записей; проверено, что значения `origin`/`note` не содержат CJK. `app/pubspec.lock` обновлён до разрешённого Flutter lock состояния, чтобы версии/лицензии не расходились. Upstream license texts не переводились вручную; генератор читает их из package LICENSE файлов.
- В CI добавлена проверка воспроизводимости OSS inventory (`python3 tool/generate_oss_licenses.py` + `git diff --exit-code -- lib/data/open_source_licenses.dart`) и временная выгрузка lock/license candidates на 1 день для диагностики расхождений. Текущий workflow сначала выполняет `flutter pub get`, затем генерирует inventory и проверяет его.
- **CI #613 / run ID 51825153510**, SHA `e92589490c8bd2800f27e73839bc1f933993c852`: Dart Core & Backend Tests — success; Flutter analyze, localization/source-coverage и core widget/regression tests прошли, debug APK build ещё выполнялся на последней проверке. Артефакты-кандидаты: lockfile ID `17862674541`, generated license ID `17864105737`; это не APK.
- **CI #610 / run ID 51824743636**, SHA `e3e5046ff70ed3933a49cf56f5e793097cbcba80`: backend/core — success; Flutter дошёл до сборки debug APK, итог не подтверждён. `CI #609` на SHA `c24184201ba91cd0e021b4b066239c3f4f8348cc` также дошёл до сборки APK, но не является точным текущим HEAD.
- **Последний полностью зелёный CI:** #606 / run ID `51824277140`, SHA `30e68d07a9d7635dacaa70a0b46cc2135e109b65`; обе job success. APK artifact ID `17863517402`, archive digest `sha256:b083d2a6674c8a7c6e4c714dc360e3e7dd38e1b8a8273a25815bf58642fa352a`. Это старый SHA, не текущая сборка.
- Более ранний полностью зелёный CI #587 / run ID `51822968267`, SHA `12baab59ec766a23d64396040bac25876cb2f03c`; artifact ID `17862964653`, archive digest `sha256:79a652e0e5e923f65e188ebee43e237ed2a79234b1fc9ad25ba3b03563f8c10b`. Также устаревший SHA.
- История failures разобрана: #586 — отсутствующий импорт, исправлен; #593–#596 — ошибки в новых source assertions/duplicate import, исправлены; #599/#602 — сгенерированный OSS inventory расходился с package resolution, исправлено регенерацией; #607 — inventory ещё не соответствовал resolved lockfile, исправлено обновлением lockfile. #612 показал отдельный нестабильный SQLite lock в backend test `TC-033 whole-file replacement decline uses current approval only`; последующий #613 backend job прошёл.
- **Текущий APK и SHA-256 APK для HEAD `e925894...` ещё не подтверждены.** Архивный digest старых artifact не равен checksum APK внутри ZIP. Установки APK не было.
- **Readiness остаётся 72% provisional.** CI стал содержательнее и покрывает воспроизводимость лицензий, но full audit всех пользовательских строк/динамических sink-ов и exact-head green run ещё не закрыты.

### Полный упорядоченный остаток

1. Дождаться финального результата #613 и CI, запущенного на новом docs HEAD; исправить каждую первопричину failure, включая возможные повторения нестабильного backend SQLite test.
2. Получить успешный debug APK artifact для точного конечного HEAD, скачать только CI artifact, извлечь файл `app-debug.apk.sha256`, зафиксировать artifact ID, archive digest и **отдельно** SHA-256 APK. Не устанавливать APK.
3. Продолжить полный audit динамических `error/message/exception/result/failureReason` путей в оставшихся Dart screens/services, native bridges/callbacks, notifications, tool outputs, persisted/background summaries и meeting/approval flows.
4. Повторно просканировать все Dart/Kotlin/XML пользовательские sinks на CJK/английские литералы; отделить UI от комментариев, логов, протоколов, идентификаторов, upstream лицензий и legacy compatibility.
5. Проверить словари на duplicate keys, CJK в русских значениях, placeholder mismatches, missing literal `tr()` keys, смешанные языки и fallback.
6. Убедиться, что OSS generator reproducible относительно committed `pubspec.lock`, что upstream license texts сохранены, и что dependency resolution не меняет generated inventory без явного обновления.
7. После полного повторного поиска обновить обе canonical docs одним checkpoint и пересчитать readiness только по закрытым требованиям.
8. Не выполнять merge PR, release/deploy, установку APK или физические тесты без явного разрешения пользователя.

