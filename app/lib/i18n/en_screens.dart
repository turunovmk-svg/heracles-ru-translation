/// `app/lib/screens/**` 的英文词条。

///

/// **归属：前端界面线（fe-ui）**。别人不要往这里加。

///

/// 规则：

/// - key = 代码里的中文原文，**逐字一致**（含全角标点、空格、`…`）。

/// - 只放**用户可见**的文案；注释、日志、debugPrint、异常技术细节不翻。

/// - 技术名词保留原样：MCP / JSONL / append-only / BYOK / PRoot / token / diff / commit。

/// - 缺失的条目在英文模式下会退回中文（安全回退），所以可以分批补。

///

/// ## v0.5.1 第一版覆盖范围（fe-ui，2026-11-10）

///

/// `app/lib/screens/**` 里**已经包了 `tr()` 的**中文字面量全部有英译（254 条），

/// 分布在 13 个页面文件：settings 141 / chat 49 / sandbox 22 / voice 19 /

/// jev_settings 16 / robot 12 / automation 11 / mcp 8 / skills 8 /

/// jev_local 7 / search 7 / archived 6 / oss 1。

///

/// ⚠️ **没覆盖的**（英文下仍显示中文，属已知缺口）：

/// - 含运行时插值（`$var`）的句子 —— 字典 key 承载不了变量，需改 `tr(args:)` 后再补；

/// - `app/lib/widgets/**` 的文案（顶栏、输入条、抽屉、工具卡等）—— 归组件线 `en_widgets.dart`；

/// - 模型名 / 工具名 / URL / `/命令` / 异常技术细节 —— 按设计不翻。

library;



Map<String, String> get enScreens => const <String, String>{

      'GitHub 仓库': 'GitHub repository',

      '流式输出': 'Streaming output',

      '行为': 'Behavior',

      '逐字显示模型回复': 'Show the model\u2019s reply token by token',

      '长任务在后台继续跑需要的系统设置。Android 不保证永不被杀；这里只显示真实状态与引导，不假装“开了就一直跑”。':

          'The system settings long tasks need to keep running in the background. Android doesn\u2019t guarantee an app is never killed; this page shows the real state and guidance rather than pretending that turning something on keeps the app running forever.',

      '本机检测': 'On-device checks',

      '本地模型': 'Local models',

      '云端': 'Cloud',

      '本地': 'Local',

      '语音输入': 'Voice input',

      '语音模型': 'Voice models',

      '扫描问题（这些技能没有生效）':

          'Scan problems (these skills are not active)',



      // ── 设置：首页 / 通用 / 模型 / 外观 / 关于 ────────────────────────────

      '设置': 'Settings',

      '通用': 'General',

      '通用设置': 'General settings',

      '显示': 'Display',

      '外观': 'Appearance',

      '主题': 'Theme',

      '深浅': 'Light / dark',

      '界面语言': 'Language',

      '中文 / English；未翻译的条目仍显示中文':

          '中文 / English; strings not translated yet still show Chinese',

      '界面字号': 'Interface font size',

      '界面字号 · 工作步骤 · 繁忙发送 · 最大轮次':

          'Font size · Work steps · Sending while busy · Max rounds',

      '字号大小': 'Font size',

      '全局字阶按比例缩放，拖动实时预览':

          'Scales the whole type scale proportionally, with a live preview while dragging',

      '小': 'Small',

      '大': 'Large',

      '工作步骤展示': 'Work step display',

      '选择希望看到多少工具调用细节':

          'Choose how much tool-call detail you want to see',

      '繁忙时发送': 'Sending while busy',

      '使用独立发送按钮': 'Use a separate send button',

      '开启后键盘回车插入换行，发送只走右下按钮；关闭则为回车即发送':

          'When on, Enter inserts a newline and only the button sends; when off, Enter sends.',

      '最大轮次': 'Max rounds',

      '自动 = 云端 40 轮（默认）。轮次越多，单次任务能做的步骤越多，但可能跑更久；云端按轮计费，花费也更多。':

          'Auto = 40 rounds on cloud (default). More rounds mean more steps per task, but possibly longer runs; cloud rounds are billed, so it also costs more.',

      '图标风格': 'Icon style',

      '玻璃效果': 'Glass effect',

      '面板使用半透明毛玻璃质感': 'Panels use a translucent frosted-glass look',

      '始终开启': 'Always on',

      '智能体': 'Agent',

      '模型': 'Models',

      '记忆': 'Memory',

      '全局记忆': 'Global memory',

      '会话私有记忆只在该会话里生效 · 进入某个会话查看':

          'Session-only memory applies to that session alone · open a session to view it',

      '模型提议': 'Model suggestions',

      '模型提议的全局记忆，只有你确认后才会对所有会话生效':

          'Global memories suggested by the model only apply to all sessions after you confirm them',

      '晋升为全局': 'Promote to global',

      '忽略': 'Ignore',

      '暂无记忆': 'No memories yet',

      '写下要长期记住的事…': 'Write something worth remembering long-term…',

      '清空记忆': 'Clear memory',

      '清空': 'Clear',

      '删除这条记忆？': 'Delete this memory?',

      '存储软预算': 'Storage soft budget',

      '注入预算': 'Injection budget',

      '按任务检索后注入；没命中的条目压成摘要':

          'Retrieved by task and injected; items that don\u2019t match are compressed into a summary',

      '上限为契约默认值（§N12.8），B1 接入后以宿主回报为准':

          'Limits fall back to the contract defaults (§N12.8); once B1 lands, the host\u2019s reported values take precedence',

      '添加': 'Add',

      '添加模型提供商': 'Add a model provider',

      '编辑': 'Edit',

      '设为默认': 'Set as default',

      '恢复默认模型': 'Restore the default model',

      '删除这个提供商？': 'Delete this provider?',

      '同时清除已保存的 API Key': 'Also clear the saved API key',

      '尚未配置': 'Not configured',

      '未配置': 'Not configured',

      '例如：我的 DeepSeek': 'e.g. My DeepSeek',

      'API 协议': 'API protocol',

      '手填模型 ID（目录外也可直接发送）':

          'Type a model ID (IDs outside the catalog can be sent directly)',

      '模型选择器中将不显示任何模型；目录外 ID 仍可直接发送。':

          'No models will appear in the model picker; IDs outside the catalog can still be sent directly.',

      '获取可用模型': 'Fetch available models',

      '说明': 'Notes',

      '编码层自检': 'Encoding-layer self-check',

      '跑一遍编码层自检': 'Run the encoding-layer self-check',

      '诊断与自检': 'Diagnostics & self-check',

      '设备权限': 'Device permissions',

      '后台运行': 'Background running',

      '保活状态 · 电池优化 · 自启动':

          'Keep-alive status · Battery optimization · Autostart',

      '权限': 'Permissions',

      '权限说明': 'Permission notes',

      '授权引导': 'Authorization guide',

      '三种授权方式任选其一：': 'Pick any one of the three authorization methods:',

      '通过 Shizuku 一键授权': 'Authorize in one tap via Shizuku',

      '重新向 Shizuku 申请授权（收录本 App）':

          'Request Shizuku authorization again (register this app)',

      '我已执行授权，刷新状态': 'I\u2019ve authorized it — refresh status',

      '一切正常 —— 无障碍被系统关闭时会自动恢复，无需干预。':

          'All good — if accessibility gets turned off by the system it recovers automatically; no action needed.',

      '长任务在后台继续跑需要的系统设置。Android 不保证永不被杀；这里只显示真实状态与引导，不假装"开了就一直跑"。':

          'The system settings long tasks need to keep running in the background. Android doesn\u2019t guarantee an app is never killed; this page shows the real state and guidance rather than pretending that turning something on keeps the app running forever.',

      '新会话的默认权限': 'Default permission for new sessions',

      '决定工具执行前是否需要你确认':

          'Whether tool calls need your approval before running',

      '单次任务最多执行的工具轮次': 'Maximum tool rounds per task',

      '审批时选过「始终允许」的工具': 'Tools you chose "Always allow" for',

      '已始终允许的工具': 'Tools always allowed',

      '任务执行中发消息如何处理': 'How messages sent mid-run are handled',

      '语音识别': 'Voice recognition',

      '沙箱': 'Sandbox',

      '搜索服务': 'Search service',

      'endpoint 配置 · 仅免鉴权': 'Endpoint configuration · No auth only',

      '机器人接入': 'Bot access',

      '飞书 · QQ(OneBot) · 微信官方': 'Feishu · QQ (OneBot) · WeChat Official',

      '已归档对话': 'Archived chats',

      '应用': 'App',

      '关于': 'About',

      '关于 Heracles': 'About Heracles',

      '开源与反馈': 'Open source & feedback',

      '开源许可证': 'Open-source licenses',

      '问题反馈': 'Feedback',

      '© 2026 Heracles 项目 · 开源软件': '© 2026 The Heracles Project · Open source',

      '版本信息': 'Version info',

      '当前版本': 'Current version',

      '构建号': 'Build number',

      '运行平台': 'Platform',

      '开发框架': 'Framework',

      '默认': 'Default',



      // ── 设置：关于页正文 / 首启说明 ─────────────────────────────────────

      '在手机上开发': 'Develop on your phone',

      '手机上的开发智能体': 'A development agent on your phone',

      'Heracles 是一个装在手机里的开发智能体：一句话说清需求，它就在你的手机上读文件、改代码、跑命令，把 App 构建、解包、重打包成能直接安装的成品——从想法到装上手机，一台手机全搞定。':

          'Heracles is a development agent that lives on your phone: describe what you need in one sentence and it reads files, edits code and runs commands on your phone — building, unpacking and repackaging apps into something installable. From idea to installed app, all on one phone.',

      '它能做什么': 'What it can do',

      '代码、文本、文档': 'Code, text, documents',

      '本机构建与改包': 'Build & repackage on device',

      '接入你自己的模型': 'Connect your own models',

      '填入各提供商的 API 密钥即可使用其模型。':

          'Enter an API key for a provider to use its models.',

      '任务计划看得见': 'See the task plan',

      '记得住你的习惯': 'Remembers your habits',

      '危险操作先经你确认': 'Risky operations ask you first',

      '数据去向透明': 'Transparent about where data goes',

      'Key 只存在这台手机上': 'Your key stays on this phone only',

      '安全与隐私': 'Security & privacy',

      '在手机上真跑一遍：起前台服务 → 读温度/电量 → 定位工具链 → 建 Hello World → 构建 → 拆包核对。':

          'Actually run it on the phone: start the foreground service → read temperature/battery → locate the toolchain → create Hello World → build → unpack and verify.',

      '构建要 1–3 分钟，期间请不要切走应用…':

          'The build takes 1–3 minutes; please don\u2019t switch away from the app…',

      '当前执行路由：': 'Current execution route:',

      'Dart 内核': 'Dart core',

      '启动自检': 'Startup self-check',

      '+ 添加': '+ Add',



      // ── 聊天页：空态 / 顶栏 / 排队 / 建议 ────────────────────────────────

      '还没有配置模型 API Key —— 填好才能开始对话':

          'No model API key configured yet — fill one in to start chatting',

      '去设置': 'Open settings',

      '先选一个工作区': 'Choose a workspace first',

      '上下文': 'Context',

      '引擎': 'Engine',

      '回答': 'Answer',

      '状态': 'Status',

      '文件': 'Files',

      '命中': 'Hits',

      '关闭': 'Close',

      '取消': 'Cancel',

      '重试': 'Retry',

      '知道了': 'Got it',

      '打开': 'Open',

      '删除': 'Delete',

      '删除会话': 'Delete session',

      '会话名称': 'Session name',

      '重命名会话': 'Rename session',

      '加载更早消息': 'Load earlier messages',

      '正在加载更早消息…': 'Loading earlier messages…',

      '压缩上下文': 'Compact context',

      '拍照': 'Take a photo',

      '照片': 'Photos',

      '相机': 'Camera',

      '截图、图片': 'Screenshots, images',

      '选择文件夹': 'Choose folder',

      '分支名，例如 feature/login': 'Branch name, e.g. feature/login',

      '新建分支': 'New branch',

      '创建并切换': 'Create and switch',

      '模型需要你的回答': 'The model needs your answer',

      '等待您的回答': 'Waiting for your answer',

      '暂时收起': 'Collapse for now',

      '5 分钟内有效': 'Valid for 5 minutes',

      '改选子文件夹': 'Pick a different subfolder',

      '使用「默认工作区」': 'Use the default workspace',

      'App 自带的目录，不受这个限制，创建后可以直接开始干活。':

          'A folder bundled with the app; not subject to this restriction, and you can start working right after creating it.',

      '点进去选一个具体的项目文件夹（子文件夹可以正常授权）。':

          'Open it and choose a specific project folder (subfolders can be authorized normally).',

      '立即发送（插话）': 'Send now (interrupt)',

      '置顶（下一个发）': 'Move to top (send next)',

      '编辑排队消息': 'Edit queued message',

      '保存后替换这条排队内容；附件与队列位置不变。':

          'Saving replaces this queued message; attachments and queue position stay the same.',

      '点一条可编辑；跑完当前任务会自动发出':

          'Tap one to edit; it\u2019s sent automatically when the current task finishes',

      '点这一行编辑': 'Tap this row to edit',



      // ── 沙箱页 ───────────────────────────────────────────────────────────

      '执行通道': 'Execution channels',

      '挂载点': 'Mount points',

      '编译环境': 'Build toolchain',

      '环境': 'Environment',

      '管理': 'Manage',

      '激活沙箱': 'Activate sandbox',

      '正在解包 rootfs…': 'Unpacking rootfs…',

      '激活后显示。沙箱通过 @名字 访问外部目录。':

          'Shown once activated. The sandbox reaches external folders via @name.',

      '暂无挂载点。': 'No mount points yet.',

      '暂无通道信息。': 'No channel information yet.',

      'PRoot 就绪': 'PRoot ready',

      'PRoot 尚未就绪，命令暂时无法在沙箱执行。':

          'PRoot is not ready yet; commands can\u2019t run in the sandbox for now.',

      '通道只展示可用性，放不放行由权限门禁决定。':

          'Channels only show availability; whether they\u2019re allowed is up to the permission gate.',

      '重置沙箱': 'Reset sandbox',

      '重置沙箱？': 'Reset the sandbox?',

      '重置': 'Reset',

      '整块回滚，清掉环境与产物':

          'Rolls everything back, clearing the environment and its output',

      '沙箱里的环境、产物和缓存会被整块清掉，回到未激活状态。挂载点指向的外部文件不受影响。':

          'The sandbox environment, its output and caches are cleared entirely, returning to the inactive state. Files that mount points refer to are unaffected.',

      '安装位置': 'Install location',

      '卸载编译环境': 'Uninstall the build toolchain',

      '卸载编译环境？': 'Uninstall the build toolchain?',

      '卸载': 'Uninstall',

      '下载': 'Download',

      '下载编译环境？': 'Download the build toolchain?',

      '需要下载约 415 MB（JDK 17 + Gradle + android.jar）。建议在 Wi-Fi 下进行；中断后可以续传。':

          'This downloads about 415 MB (JDK 17 + Gradle + android.jar). Wi-Fi is recommended; an interrupted download can resume.',



      // ── 语音设置页 ───────────────────────────────────────────────────────

      '语音识别说明': 'About voice recognition',

      '流式识别（内置）': 'Streaming recognition (built in)',

      '重新安装': 'Reinstall',

      '确认卸载': 'Confirm uninstall',

      '卸载语音输入？': 'Uninstall voice input?',

      '删除语音模型？': 'Delete the voice models?',

      '会删除内置流式模型（约 24 MB）与 SenseVoice（若已下载），语音输入随即不可用；可随时在本页「重新安装」。':

          'This deletes the built-in streaming model (~24 MB) and SenseVoice (if downloaded), after which voice input stops working; you can reinstall any time from this page.',

      '删除 SenseVoice 后仍可用内置流式识别；需要时可重新下载。':

          'After deleting SenseVoice the built-in streaming recognizer still works; you can download it again whenever you need it.',

      '该目录下两套模型（内置流式 + SenseVoice）在「卸载语音输入」时一并删除；卸载 App 也会一并删除。录音不上传。':

          'Both models in that directory (built-in streaming + SenseVoice) are deleted together when you uninstall voice input; uninstalling the app deletes them too. Recordings are never uploaded.',



      // ── JEV（决策引擎）设置页 ────────────────────────────────────────────

      'JEV 决策引擎': 'JEV decision engine',

      '本地配置': 'Local configuration',

      '模型目录': 'Model catalog',

      '预置基元律动：https://tokenrhythm.studio/v1/decision':

          'Built-in TokenRhythm: https://tokenrhythm.studio/v1/decision',

      '两种填法：① 完整端点 https://tokenrhythm.studio/v1/decision；② 只填到 https://tokenrhythm.studio/v1，应用自动补 /decision。':

          'Two ways to fill it in: ① the full endpoint https://tokenrhythm.studio/v1/decision; ② stop at https://tokenrhythm.studio/v1 and the app appends /decision.',

      '平台密钥，sk_ 开头': 'Platform key, starts with sk_',

      '基元律动固定 NeoHorse-Jev-4B': 'TokenRhythm pins NeoHorse-Jev-4B',

      '已按固定 ID 发送': 'Sent using the fixed ID',

      '改完点右上角「保存」；获取模型与测试连接用的是框里当前填的值，不用先保存。':

          'Tap Save in the top right when done; fetching models and testing the connection use the values currently in the fields, so you don\u2019t need to save first.',

      '引擎来源（云端 / 本地）在决策页输入框左下角点按切换；这里编辑云端接口，本地模型与本机检测在下方「本地配置」里。':

          'The engine source (cloud / local) is switched from the pill at the bottom-left of the decision page input; here you edit the cloud endpoint, while local models and on-device checks live under "Local configuration" below.',

      '理由生成暂不支持（后续版本提供）：决策只给结论与概率。':

          'Reasoning generation isn\u2019t supported yet (coming in a later version): decisions only return the conclusion and probability.',

      '原始响应体：': 'Raw response body:',

      '原始响应体：（无）': 'Raw response body: (none)',

      '复制详情': 'Copy details',



      // ── 本地引擎页 ───────────────────────────────────────────────────────

      '重新检测': 'Re-detect',

      '检测不可用（宿主未返回本机信息）。云端决策不受影响。':

          'Detection unavailable (the host didn\u2019t return on-device info). Cloud decisions are unaffected.',

      '本地推理引擎尚未接入：模型可以先下载备好，引擎由后端接入后即可离线决策；现在想体验，先用云端。权重为 StartLux-Decision（CC BY-NC 4.0，非商业使用），经 Hugging Face 下载（镜像优先）；另含引擎所需的tokenizer 与决策配置文件。':

          'The local inference engine isn\u2019t wired up yet: you can download models ahead of time, and once the backend connects the engine you can make decisions offline; to try it now, use the cloud. Weights are StartLux-Decision (CC BY-NC 4.0, non-commercial use), downloaded via Hugging Face (mirror first); it also includes the tokenizer and decision config files the engine needs.',



      // ── 搜索服务设置页 ───────────────────────────────────────────────────

      '搜索 endpoint': 'Search endpoint',

      'endpoint（免鉴权搜索服务）': 'endpoint (search service without auth)',

      '清除': 'Remove',

      '配置读取失败（环境问题），本页暂不能编辑。错误信息已脱敏。':

          'Failed to read the configuration (an environment issue), so this page can\u2019t be edited right now. The error message has been redacted.',

      'web_search 未配置时的提示是「尚未配置搜索服务：请在设置里填写搜索 endpoint 后重试」——配置好这里之后，该提示自然消失。':

          'When web_search is unconfigured it reports "Search service not configured: fill in the search endpoint in Settings and retry" — once this is set up, that message goes away on its own.',

      '读取失败': 'Read failed',



      // ── 技能页 ───────────────────────────────────────────────────────────

      '技能': 'Skills',

      '技能列表读取失败': 'Failed to read the skill list',

      '技能通道不可用': 'Skill channel unavailable',

      '安装 / 卸载（下一批）': 'Install / uninstall (next batch)',

      '当前版本还不能从 App 里安装/卸载技能包：内置技能随版本发行，用户技能靠把目录放进 `.heracles/skills/`。通道落地后这里会给出安装入口。':

          'This version can\u2019t install or remove skill packs from the app: built-in skills ship with the release, and user skills come from a directory placed under `.heracles/skills/`. An install entry point will appear here once the channel lands.',

      '还没有用户技能。把技能放在工作区的 `.heracles/skills/<名字>/SKILL.md`，重启任务后出现在这里。':

          'No user skills yet. Put skills in `.heracles/skills/<name>/SKILL.md` inside the workspace and they\u2019ll show up here after you restart the task.',

      '技能只影响"模型看到什么说明"，不绕过工具审批门禁：技能里要求的命令/写文件仍走同一套 Allow / NeedsApproval / Deny 判定。':

          'Skills only affect the instructions the model sees; they don\u2019t bypass the tool approval gate: commands and file writes a skill asks for still go through the same Allow / NeedsApproval / Deny decision.',



      // ── MCP 页 ───────────────────────────────────────────────────────────

      'MCP 服务器': 'MCP servers',

      '名称': 'Name',

      'HTTP-заголовки': 'HTTP headers',

      '环境变量': 'Environment variables',

      '参数': 'Arguments',

      '添加 MCP 服务器': 'Add MCP server',

      '编辑 MCP 服务器': 'Edit MCP server',

      '还没有 MCP 服务器': 'No MCP servers yet',

      '例如 demo-mcp': 'e.g. demo-mcp',

      '可执行命令': 'Executable command',

      '空格分隔': 'Space-separated',

      '保存失败': 'Save failed',

      '删除失败': 'Delete failed',

      '删除 MCP 服务器？': 'Delete MCP server?',

      '启用': 'Enabled',

      '传输方式': 'Transport',

      '校验规则（后端 validateMcpServer）':

          'Validation rules (backend validateMcpServer)',

      '当前版本没有 MCP 通道：不能增删改服务器、也读不到连接状态。下面只是表单骨架，提交会明确告诉你"未保存"。':

          'This version has no MCP channel: servers can\u2019t be added, edited or removed, and connection status can\u2019t be read. The form below is only a skeleton; submitting tells you plainly that nothing was saved.',



      // ── 自动化页 ─────────────────────────────────────────────────────────

      '自动化任务': 'Automations',

      '新建自动化任务': 'New automation task',

      '标题': 'Title',

      '提示词': 'Prompt',

      '间隔（分钟）': 'Interval (minutes)',

      '按 cron 表达式': 'By cron expression',

      '当前版本只支持固定间隔；cron 未实现':

          'This version only supports fixed intervals; cron isn\u2019t implemented',

      '到点后在你下次打开/回到 App 时自动执行；App 没打开时只提醒。':

          'Runs when you next open or return to the app; while the app is closed you only get a reminder.',

      '还没有自动化任务。点右上角 + 新建一条（定时提醒）。':

          'No automations yet. Tap + in the top right to create one (a scheduled reminder).',

      '保存': 'Save',



      // ── 机器人接入页 ─────────────────────────────────────────────────────

      '必须知道的': 'What you must know',

      '模式': 'Mode',

      '地址': 'Address',

      'accessToken（掩码显示）': 'accessToken (masked)',

      '启停': 'Start/stop',

      '连接测试': 'Connection test',

      '接口未接通：本轮只有表单骨架，还不能保存或连接':

          'Interface not connected yet: this round only ships a form skeleton — saving and connecting don\u2019t work yet',

      '正向 WebSocket（ws://）｜反向 WebSocket':

          'Forward WebSocket (ws://) | Reverse WebSocket',

      '需要：后端 §N19 机器人接入通道（OneBot 收发、事件回传、离线消息队列与配置落盘）。落地后此卡自动激活，状态四态：未配置 / 连接中 / 已连接 / 失败。':

          'Requires the backend §N19 bot channel (OneBot send/receive, event callback, offline message queue and config persistence). Once it lands this card activates automatically, with four states: not configured / connecting / connected / failed.',

      '下一批（需云中继）：手机没网时收不到消息，需要一台中继来代理事件。':

          'Next batch (needs a cloud relay): without network the phone receives no messages; a relay is needed to proxy events.',

      '· 手机离线时消息排队：Bot 收到的消息不会丢，回到 App 后按序处理。\n· Bot 不能绕过审批：危险操作仍需手机确认，与聊天页同一套 Allow / NeedsApproval / Deny 判定。':

          '· Messages queue while the phone is offline: what the bot receives isn\u2019t lost and is processed in order once you return to the app.\n· Bots can\u2019t bypass approvals: risky operations still need confirmation on the phone, using the same Allow / NeedsApproval / Deny gate as the chat page.',



      // ── 归档会话页 ───────────────────────────────────────────────────────

      '没有已归档的对话': 'No archived chats',

      '取消归档': 'Unarchive',

      '回档': 'Restore',

      '开源许可': 'Open-source licenses',

      '生图模型': 'Image generation model',

      '复用当前提供商密钥': 'Reuse active provider key',

      '复用当前密钥': 'Reusing active key',

      '模型名': 'Model name',

      '未启用': 'Disabled',

      '未填模型名': 'Model name missing',

      '视频生成模型': 'Video generation model',

      '云端语音音色': 'Cloud TTS voice',

      '默认系统离线音色': 'Default offline system voice',

      '音色': 'Voice',

      '(未命名)': '(未命名)',

      '(自动新建)': '(自动新建)',

      'API Key 无效或已过期': 'API Key 无效或已过期',

      'Agent 档案': 'Agent 档案',

      'Git 与 SSH': 'Git 与 SSH',

      'Git 提交管理': 'Git 提交管理',

      'God 规则与场景': 'God 规则与场景',

      'JSON 格式无效': 'JSON 格式无效',

      'Key 仅本机保存': 'Key 仅本机保存',

      'L0 · 我（Owner）': 'L0 · 我（Owner）',

      'L1 管理层': 'L1 管理层',

      'L2 执行层': 'L2 执行层',

      'MCP服务商': 'MCP服务商',

      'Owner · 我': 'Owner · 我',

      'PRoot Alpine + 内嵌 Termux（一键同步激活）': 'PRoot Alpine + 内嵌 Termux（一键同步激活）',

      'PRoot Alpine 与内嵌 Termux 已全部就绪': 'PRoot Alpine 与内嵌 Termux 已全部就绪',

      'PRoot 尚未就绪，命令暂时无法在沙箱执行': 'PRoot 尚未就绪，命令暂时无法在沙箱执行',

      'PRoot 已就绪': 'PRoot 已就绪',

      'Stellar 模式：Root（能力最强）': 'Stellar 模式：Root（能力最强）',

      'adb 不可用': 'adb 不可用',

      'adb 就绪': 'adb 就绪',

      'adb 缺失': 'adb 缺失',

      '✅ 连接成功（HTTP 200）': '✅ 连接成功（HTTP 200）',

      '❌ 阈值没写进去（存储失败），仍是原值。': '❌ 阈值没写进去（存储失败），仍是原值。',

      '一句话说清要达成什么': '一句话说清要达成什么',

      '一键激活 PRoot + Termux': '一键激活 PRoot + Termux',

      '上一步': '上一步',

      '上一题': '上一题',

      '上级部门': '上级部门',

      '下一位：动态调度': '下一位：动态调度',

      '下一步': '下一步',

      '下一题': '下一题',

      '下载中': '下载中',

      '下载失败，请改用浏览器下载': '下载失败，请改用浏览器下载',

      '下载失败，请检查网络或改用浏览器下载': '下载失败，请检查网络或改用浏览器下载',

      '下载超时（网络较慢或节点拥堵）': '下载超时（网络较慢或节点拥堵）',

      '不经中转': '不经中转',

      '与工作区互换位置': '与工作区互换位置',

      '个': '个',

      '临时团队': '临时团队',

      '主会话': '主会话',

      '主持人': '主持人',

      '主智能体': '主智能体',

      '主机 IP': '主机 IP',

      '二进制文件，不支持文本预览': '二进制文件，不支持文本预览',

      '代码': '代码',

      '任务名称': '任务名称',

      '会议名称': '会议名称',

      '会议工作台': '会议工作台',

      '会议意外中断，已暂停': '会议意外中断，已暂停',

      '会议时限（秒）': '会议时限（秒）',

      '会议类型': '会议类型',

      '会议纪要与决议': '会议纪要与决议',

      '会议背景': '会议背景',

      '你': '你',

      '例如 60': '例如 60',

      '例如：小李': '例如：小李',

      '例如：我的中转站 / OpenAI': '例如：我的中转站 / OpenAI',

      '例如：模型辩论赛': '例如：模型辩论赛',

      '例如：每日提交汇报': '例如：每日提交汇报',

      '侧边栏': '侧边栏',

      '保存中': '保存中',

      '保存配置': '保存配置',

      '修改目标': '修改目标',

      '停止任务': '停止任务',

      '允许一次': '允许一次',

      '允许内网自签证书': '允许内网自签证书',

      '允许发言': '允许发言',

      '允许直接与子智能体对话': '允许直接与子智能体对话',

      '先填接口地址': '先填接口地址',

      '先经确认': '先经确认',

      '全员会议': '全员会议',

      '全部开启': '全部开启',

      '全部环境都已安装': '全部环境都已安装',

      '共享任务': '共享任务',

      '关闭后将按「拒绝」处理这次请求，模型不会执行它。': '关闭后将按「拒绝」处理这次请求，模型不会执行它。',

      '其他…': '其他…',

      '内嵌 Termux 未激活（需联网下载 bootstrap）': '内嵌 Termux 未激活（需联网下载 bootstrap）',

      '内置': '内置',

      '内置 Linux 环境': '内置 Linux 环境',

      '内置 Linux 环境 · 已激活': '内置 Linux 环境 · 已激活',

      '内置 Linux 环境已就绪': '内置 Linux 环境已就绪',

      '内置样式': '内置样式',

      '内置流式 + SenseVoice（音频不出设备）': '内置流式 + SenseVoice（音频不出设备）',

      '内置流式模型已就绪': '内置流式模型已就绪',

      '内置浏览器': '内置浏览器',

      '决策': '决策',

      '决策模式入口': '决策模式入口',

      '决议任务草稿': '决议任务草稿',

      '决议需我审批': '决议需我审批',

      '准备中…': '准备中…',

      '分享': '分享',

      '分享备份文件': '分享备份文件',

      '分享失败': '分享失败',

      '分配模型': '分配模型',

      '切换 / 新建群聊': '切换 / 新建群聊',

      '切换到决策模式': '切换到决策模式',

      '切换回工作模式': '切换回工作模式',

      '创建当前快照': '创建当前快照',

      '初始观点': '初始观点',

      '删除目标': '删除目标',

      '删除该群聊': '删除该群聊',

      '删除部门，下级部门和成员移至上一级。': '删除部门，下级部门和成员移至上一级。',

      '前往无线调试': '前往无线调试',

      '剩余发言': '剩余发言',

      '包含 API Key（换机专用）': '包含 API Key（换机专用）',

      '包含功能更新与稳定性改进。': '包含功能更新与稳定性改进。',

      '千问流式语音': '千问流式语音',

      '单会话费用提醒': '单会话费用提醒',

      '单选（也可选「其他」自己填）': '单选（也可选「其他」自己填）',

      '去配置': '去配置',

      '参会成员': '参会成员',

      '发消息': '发消息',

      '发现新版本': '发现新版本',

      '发生未知错误，请重试': '发生未知错误，请重试',

      '发言中': '发言中',

      '发言风格': '发言风格',

      '发起会议': '发起会议',

      '发送将排在队尾；↑ 可插队立即发送': '发送将排在队尾；↑ 可插队立即发送',

      '取消配对通知': '取消配对通知',

      '口语化播报（额外调用模型）': '口语化播报（额外调用模型）',

      '只读': '只读',

      '可多选（也可选「其他」自己填）': '可多选（也可选「其他」自己填）',

      '可用': '可用',

      '同时清除该功能数据': '同时清除该功能数据',

      '后台任务': '后台任务',

      '后台执行': '后台执行',

      '后端未返回原因': '后端未返回原因',

      '向你提问': '向你提问',

      '回滚': '回滚',

      '团队交付': '团队交付',

      '团队成员': '团队成员',

      '团队角色模型': '团队角色模型',

      '图片像素化失败': '图片像素化失败',

      '图片无法解码': '图片无法解码',

      '在这里填写你的回答…': '在这里填写你的回答…',

      '在通知里输入配对码': '在通知里输入配对码',

      '处理中…': '处理中…',

      '备份与导出': '备份与导出',

      '复制': '复制',

      '复制 JSON': '复制 JSON',

      '复制 JSON 或分享备份文件': '复制 JSON 或分享备份文件',

      '复审': '复审',

      '外部证据待核实': '外部证据待核实',

      '多智能体团队': '多智能体团队',

      '多智能体团队协作': '多智能体团队协作',

      '失败': '失败',

      '如需关闭，请在系统「电池 → 应用 → 无限制」里改回': '如需关闭，请在系统「电池 → 应用 → 无限制」里改回',

      '始终允许': '始终允许',

      '始终免确认': '始终免确认',

      '子代理': '子代理',

      '子代理正在执行…': '子代理正在执行…',

      '子智能体并行数量上限': '子智能体并行数量上限',

      '字体': '字体',

      '安全证书校验失败，请检查网络环境': '安全证书校验失败，请检查网络环境',

      '安装 git + OpenSSH': '安装 git + OpenSSH',

      '安装中…': '安装中…',

      '安装技能': '安装技能',

      '安装环境': '安装环境',

      '实现员': '实现员',

      '审批模式': '审批模式',

      '审查员': '审查员',

      '对话与交互': '对话与交互',

      '导入声明式功能清单': '导入声明式功能清单',

      '导出 PDF': '导出 PDF',

      '导出备份': '导出备份',

      '导出备份 · 恢复备份': '导出备份 · 恢复备份',

      '导出配置备份': '导出配置备份',

      '将任务交给子智能体，等待返回结果': '将任务交给子智能体，等待返回结果',

      '将清空 MEMORY.md 中的内容，无法恢复。': '将清空 MEMORY.md 中的内容，无法恢复。',

      '将请求：POST （先填接口地址）': '将请求：POST （先填接口地址）',

      '将输入内容设为新议题': '将输入内容设为新议题',

      '展开侧边栏': '展开侧边栏',

      '展开全屏': '展开全屏',

      '展开工作台': '展开工作台',

      '工作区': '工作区',

      '工作区内自动': '工作区内自动',

      '工作区文件未发生变化，将回退对话到此消息前并把内容与附件放回输入框。': '工作区文件未发生变化，将回退对话到此消息前并把内容与附件放回输入框。',

      '工作区里没有匹配的文件': '工作区里没有匹配的文件',

      '工作台': '工作台',

      '工具': '工具',

      '已为总结预留预算': '已为总结预留预算',

      '已保存': '已保存',

      '已保存到本次会议': '已保存到本次会议',

      '已停止': '已停止',

      '已停用成员': '已停用成员',

      '已关闭': '已关闭',

      '已切换宠物': '已切换宠物',

      '已取消下载': '已取消下载',

      '已复制': '已复制',

      '已复制 SSH 公钥': '已复制 SSH 公钥',

      '已复制备份 JSON': '已复制备份 JSON',

      '已完成': '已完成',

      '已就绪': '已就绪',

      '已开启': '已开启',

      '已授权': '已授权',

      '已授权（WRITE_SECURE_SETTINGS）': '已授权（WRITE_SECURE_SETTINGS）',

      '已接收分享内容': '已接收分享内容',

      '已撤销到此消息': '已撤销到此消息',

      '已收到子智能体结果，继续完成': '已收到子智能体结果，继续完成',

      '已是最新版本': '已是最新版本',

      '已晋升为全局记忆': '已晋升为全局记忆',

      '已暂停': '已暂停',

      '已添加': '已添加',

      '已清空': '已清空',

      '已清空记录': '已清空记录',

      '已激活': '已激活',

      '已终止': '已终止',

      '已覆盖': '已覆盖',

      '已连接': '已连接',

      '已通过': '已通过',

      '已配对': '已配对',

      '已配对，未连接': '已配对，未连接',

      '已重新安装 · 流式识别可用': '已重新安装 · 流式识别可用',

      '已静音': '已静音',

      '已驳回': '已驳回',

      '常规协作': '常规协作',

      '开发者': '开发者',

      '开发者模式': '开发者模式',

      '开发者选项 → 无线调试 → 打开开关。': '开发者选项 → 无线调试 → 打开开关。',

      '开启后，智能体可以：': '开启后，智能体可以：',

      '开启后，输入框旁的权限按钮会标示为完全访问，随时可以改回。': '开启后，输入框旁的权限按钮会标示为完全访问，随时可以改回。',

      '开启完全访问？': '开启完全访问？',

      '开始会议': '开始会议',

      '开始体验 Heracles': '开始体验 Heracles',

      '开始使用': '开始使用',

      '开始日期': '开始日期',

      '引导页': '引导页',

      '引用无效或不唯一': '引用无效或不唯一',

      '引用消息已清除': '引用消息已清除',

      '当前': '当前',

      '当前对话过长，已超出模型上下文上限': '当前对话过长，已超出模型上下文上限',

      '当前没有打开的工作区': '当前没有打开的工作区',

      '当前目录为空': '当前目录为空',

      '当前还没有可续跑的会话记录': '当前还没有可续跑的会话记录',

      '当前项目的文件': '当前项目的文件',

      '待后端 B1 接入': '待后端 B1 接入',

      '待处理': '待处理',

      '待审批': '待审批',

      '快捷操作': '快捷操作',

      '快照备份': '快照备份',

      '思考中': '思考中',

      '思考过程': '思考过程',

      '总 Token 预算': '总 Token 预算',

      '总结': '总结',

      '总结预留比例（%）': '总结预留比例（%）',

      '恢复备份': '恢复备份',

      '恢复目标': '恢复目标',

      '恢复配置备份': '恢复配置备份',

      '恢复默认': '恢复默认',

      '悬浮窗': '悬浮窗',

      '成功': '成功',

      '成员': '成员',

      '我': '我',

      '我已知晓以上风险': '我已知晓以上风险',

      '我的自定义': '我的自定义',

      '手动配对': '手动配对',

      '手填模型 ID': '手填模型 ID',

      '手机': '手机',

      '手机操控': '手机操控',

      '打不开系统设置页': '打不开系统设置页',

      '打开侧边栏': '打开侧边栏',

      '打开关于手机': '打开关于手机',

      '打开开发者模式': '打开开发者模式',

      '打开无线调试': '打开无线调试',

      '执行与费用': '执行与费用',

      '执行命令': '执行命令',

      '执行失败': '执行失败',

      '执行时间': '执行时间',

      '执行星期': '执行星期',

      '执行频率': '执行频率',

      '扫描中…': '扫描中…',

      '扫描监听端口': '扫描监听端口',

      '扫描问题（未生效）': '扫描问题（未生效）',

      '技能只影响模型提示，不绕过工具审批门禁。': '技能只影响模型提示，不绕过工具审批门禁。',

      '抛出话题或 @成员…': '抛出话题或 @成员…',

      '抢着发言': '抢着发言',

      '拒绝': '拒绝',

      '拿不到技能目录：宿主没有返回全局技能路径': '拿不到技能目录：宿主没有返回全局技能路径',

      '按任务检索后注入': '按任务检索后注入',

      '按间隔': '按间隔',

      '排队': '排队',

      '接口返回了网页而非数据，请检查 Base URL 或代理': '接口返回了网页而非数据，请检查 Base URL 或代理',

      '提交': '提交',

      '插话或 @成员': '插话或 @成员',

      '插话或改规则…': '插话或改规则…',

      '搜索 MCP 服务商': '搜索 MCP 服务商',

      '搜索会议与决议': '搜索会议与决议',

      '搜索技能': '搜索技能',

      '搜索接口地址': '搜索接口地址',

      '搜索文件': '搜索文件',

      '搜索模型': '搜索模型',

      '撤销到此消息': '撤销到此消息',

      '操控权限': '操控权限',

      '操控通道': '操控通道',

      '收藏对话': '收藏对话',

      '收起': '收起',

      '收起不会提交；问题会保留在输入框上方，可随时点「回答」继续。': '收起不会提交；问题会保留在输入框上方，可随时点「回答」继续。',

      '收起侧边栏': '收起侧边栏',

      '收起工作台': '收起工作台',

      '收起手动配对': '收起手动配对',

      '收起问题': '收起问题',

      '放弃并拒绝': '放弃并拒绝',

      '放弃本次审批？': '放弃本次审批？',

      '数据去向': '数据去向',

      '断开': '断开',

      '新会话': '新会话',

      '新建 MEMORY.md': '新建 MEMORY.md',

      '新建任务': '新建任务',

      '新建组织': '新建组织',

      '新建群聊房间': '新建群聊房间',

      '新建部门': '新建部门',

      '无': '无',

      '无权访问当前模型或接口': '无权访问当前模型或接口',

      '无法启动后台服务，请保持应用在前台': '无法启动后台服务，请保持应用在前台',

      '无法打开浏览器': '无法打开浏览器',

      '无法获取全局档案目录': '无法获取全局档案目录',

      '无法读取任务详情，请重新打开会话。': '无法读取任务详情，请重新打开会话。',

      '无法读取文件内容': '无法读取文件内容',

      '无线 ADB': '无线 ADB',

      '无障碍 · 悬浮窗已就绪': '无障碍 · 悬浮窗已就绪',

      '无障碍已开启 · 悬浮窗未开启': '无障碍已开启 · 悬浮窗未开启',

      '无障碍服务': '无障碍服务',

      '无障碍未开启 · 悬浮窗已开启': '无障碍未开启 · 悬浮窗已开启',

      '无障碍自愈': '无障碍自愈',

      '是': '是',

      '显示群成员昵称': '显示群成员昵称',

      '晋升失败': '晋升失败',

      '暂不可用': '暂不可用',

      '暂停': '暂停',

      '暂停目标': '暂停目标',

      '暂无': '暂无',

      '暂无会议': '暂无会议',

      '暂无可总结的讨论': '暂无可总结的讨论',

      '暂无技能': '暂无技能',

      '暂无挂载点': '暂无挂载点',

      '暂无模型': '暂无模型',

      '暂无法解析此文档': '暂无法解析此文档',

      '暂无法解析此演示文稿': '暂无法解析此演示文稿',

      '暂无用户技能': '暂无用户技能',

      '暂时收起回答？': '暂时收起回答？',

      '替换本议题并重新思考？': '替换本议题并重新思考？',

      '最大值': '最大值',

      '最大递归深度': '最大递归深度',

      '最小值': '最小值',

      '有效期': '有效期',

      '有新内容，点击回到底部': '有新内容，点击回到底部',

      '服务器响应异常': '服务器响应异常',

      '服务器返回异常': '服务器返回异常',

      '未上报': '未上报',

      '未列出': '未列出',

      '未加入': '未加入',

      '未取得结果': '未取得结果',

      '未命名': '未命名',

      '未声明修改': '未声明修改',

      '未开启': '未开启',

      '未找到匹配技能': '未找到匹配技能',

      '未找到匹配文件': '未找到匹配文件',

      '未找到匹配服务商': '未找到匹配服务商',

      '未找到匹配模型': '未找到匹配模型',

      '未找到参考图片文件': '未找到参考图片文件',

      '未授权 · 通过无线调试或 Shizuku 授予': '未授权 · 通过无线调试或 Shizuku 授予',

      '未激活': '未激活',

      '未知': '未知',

      '未知原因': '未知原因',

      '未设置': '未设置',

      '未选择': '未选择',

      '未选择工作区': '未选择工作区',

      '未配对': '未配对',

      '未配置 API Key': '未配置 API Key',

      '未配置模型 API Key': '未配置模型 API Key',

      '本地前置检查未通过': '本地前置检查未通过',

      '本地离线': '本地离线',

      '本地端口预览': '本地端口预览',

      '本地隐私脱敏': '本地隐私脱敏',

      '本机检测 · 本地模型下载与管理': '本机检测 · 本地模型下载与管理',

      '本机检测不可用': '本机检测不可用',

      '本机没有可用的自启动设置入口': '本机没有可用的自启动设置入口',

      '本次提问已中止': '本次提问已中止',

      '本轮允许': '本轮允许',

      '权限模式': '权限模式',

      '桌面宠物': '桌面宠物',

      '检查中…': '检查中…',

      '检查更新': '检查更新',

      '检查更新失败，请稍后重试': '检查更新失败，请稍后重试',

      '模型名不存在或接口地址有误': '模型名不存在或接口地址有误',

      '模型已下载 · 引擎未接入': '模型已下载 · 引擎未接入',

      '模型提了一个问题': '模型提了一个问题',

      '模型服务暂时不可用，请稍后重试': '模型服务暂时不可用，请稍后重试',

      '模型账户余额不足或额度已用完': '模型账户余额不足或额度已用完',

      '模型输出语言': '模型输出语言',

      '次交付': '次交付',

      '次工具': '次工具',

      '正在下载': '正在下载',

      '正在准备…': '正在准备…',

      '正在执行…': '正在执行…',

      '正在核对…': '正在核对…',

      '正在激活 PRoot 与内嵌 Termux…': '正在激活 PRoot 与内嵌 Termux…',

      '正在激活…': '正在激活…',

      '正在激活沙箱 2.0（Alpine + 内嵌 Termux）…': '正在激活沙箱 2.0（Alpine + 内嵌 Termux）…',

      '正在识别…': '正在识别…',

      '正在读取工作区…': '正在读取工作区…',

      '正在读取状态…': '正在读取状态…',

      '此历史消息暂无工作区文件快照，将回退对话到此消息前并把内容与附件放回输入框。': '此历史消息暂无工作区文件快照，将回退对话到此消息前并把内容与附件放回输入框。',

      '每周': '每周',

      '每天': '每天',

      '每月': '每月',

      '每月几号': '每月几号',

      '每条议程都需要标题': '每条议程都需要标题',

      '每次确认': '每次确认',

      '每次运行都开启新会话': '每次运行都开启新会话',

      '每项讨论轮次': '每项讨论轮次',

      '汇报后允许风险质疑': '汇报后允许风险质疑',

      '汇报对象': '汇报对象',

      '沙箱 2.0': '沙箱 2.0',

      '沙箱 2.0 · Alpine Linux + 内嵌 Termux（termux/termux-packages）': '沙箱 2.0 · Alpine Linux + 内嵌 Termux（termux/termux-packages）',

      '沙箱 2.0 已就绪': '沙箱 2.0 已就绪',

      '沙箱 2.0（含内嵌 Termux）已激活': '沙箱 2.0（含内嵌 Termux）已激活',

      '沙箱命令固定以普通 App 身份运行。': '沙箱命令固定以普通 App 身份运行。',

      '沙箱已激活': '沙箱已激活',

      '沙箱已重置': '沙箱已重置',

      '沙箱执行失败': '沙箱执行失败',

      '没有匹配的命令': '没有匹配的命令',

      '没有匹配项': '没有匹配项',

      '没有输出': '没有输出',

      '没有选择文件': '没有选择文件',

      '没能发出配对通知': '没能发出配对通知',

      '没能打开系统授权界面': '没能打开系统授权界面',

      '测试中…': '测试中…',

      '测试连接': '测试连接',

      '浏览器': '浏览器',

      '深度辩论': '深度辩论',

      '添加下级部门': '添加下级部门',

      '添加提供商': '添加提供商',

      '添加第三方模型提供商': '添加第三方模型提供商',

      '添加群成员': '添加群成员',

      '添加角色': '添加角色',

      '添加记忆': '添加记忆',

      '添加附件': '添加附件',

      '添加附件 / 技能 / 工具': '添加附件 / 技能 / 工具',

      '清空全局记忆？': '清空全局记忆？',

      '清空失败': '清空失败',

      '清空对话，保留决议与观点': '清空对话，保留决议与观点',

      '清空聊天记录': '清空聊天记录',

      '清除环境与产物': '清除环境与产物',

      '激活后显示': '激活后显示',

      '激活失败：内置环境不可用时需要联网重试': '激活失败：内置环境不可用时需要联网重试',

      '火山引擎 BigModel 流式识别': '火山引擎 BigModel 流式识别',

      '点击查看子智能体会话': '点击查看子智能体会话',

      '版本 —': '版本 —',

      '现在更新': '现在更新',

      '生成并复制 SSH 公钥': '生成并复制 SSH 公钥',

      '用浏览器下载': '用浏览器下载',

      '用量明细': '用量明细',

      '目标': '目标',

      '直属部门': '直属部门',

      '直接向': '直接向',

      '直连模型': '直连模型',

      '相册': '相册',

      '确认': '确认',

      '确认决议': '确认决议',

      '确认始终允许': '确认始终允许',

      '确认撤销': '确认撤销',

      '确认操作': '确认操作',

      '确认方式': '确认方式',

      '确认选择': '确认选择',

      '移出组织，下属改向原上级汇报。': '移出组织，下属改向原上级汇报。',

      '移除': '移除',

      '移除组织及全部部门和成员关系，保留历史会议。': '移除组织及全部部门和成员关系，保留历史会议。',

      '移除角色': '移除角色',

      '稍后': '稍后',

      '立即发送（打断当前任务）': '立即发送（打断当前任务）',

      '立即安装': '立即安装',

      '立即恢复': '立即恢复',

      '立场、风格或扮演角色': '立场、风格或扮演角色',

      '立场已修改': '立场已修改',

      '第': '第',

      '第 3 步 · 连接模型': '第 3 步 · 连接模型',

      '等待超时，已按「未回答」继续': '等待超时，已按「未回答」继续',

      '简洁模式': '简洁模式',

      '管理层会议': '管理层会议',

      '粘贴 JSON 清单': '粘贴 JSON 清单',

      '粘贴备份 JSON 内容': '粘贴备份 JSON 内容',

      '粘贴备份 JSON 恢复配置': '粘贴备份 JSON 恢复配置',

      '系统不再弹授权框，已打开设置页；请在那里开启': '系统不再弹授权框，已打开设置页；请在那里开启',

      '组织与职责': '组织与职责',

      '终止并归档': '终止并归档',

      '终止归档': '终止归档',

      '终端': '终端',

      '结束日期': '结束日期',

      '给 Heracles 发消息…': '给 Heracles 发消息…',

      '继续会议': '继续会议',

      '继续回答': '继续回答',

      '继续审批': '继续审批',

      '继续激活内嵌 Termux': '继续激活内嵌 Termux',

      '编译环境 · 已就绪': '编译环境 · 已就绪',

      '编译环境已就绪': '编译环境已就绪',

      '编辑提供商': '编辑提供商',

      '编辑组织': '编辑组织',

      '编辑自动化任务': '编辑自动化任务',

      '编辑记忆': '编辑记忆',

      '编辑部门': '编辑部门',

      '网络连接中断，请检查网络': '网络连接中断，请检查网络',

      '网络连接失败，请检查网络或接口地址': '网络连接失败，请检查网络或接口地址',

      '置信度': '置信度',

      '群聊': '群聊',

      '群聊信息': '群聊信息',

      '群聊信息与角色': '群聊信息与角色',

      '群聊名称': '群聊名称',

      '群聊房间': '群聊房间',

      '群聊模式': '群聊模式',

      '群规则': '群规则',

      '聆听中': '聆听中',

      '职位与职责': '职位与职责',

      '职责说明': '职责说明',

      '背景': '背景',

      '自动': '自动',

      '自定义样式': '自定义样式',

      '自己填写': '自己填写',

      '自检': '自检',

      '自检中…': '自检中…',

      '自由研讨': '自由研讨',

      '观点演变': '观点演变',

      '角色人设': '角色人设',

      '角色昵称': '角色昵称',

      '解析并试用': '解析并试用',

      '让赫拉克勒斯做什么…': '让赫拉克勒斯做什么…',

      '议程': '议程',

      '议程小结': '议程小结',

      '议程记录': '议程记录',

      '议程（每行一项，标题｜说明）': '议程（每行一项，标题｜说明）',

      '设备命令': '设备命令',

      '设备命令自检': '设备命令自检',

      '设定规则、辩题或比赛玩法': '设定规则、辩题或比赛玩法',

      '设置 → 关于手机 → 连点「版本号」7 次。': '设置 → 关于手机 → 连点「版本号」7 次。',

      '识别服务商': '识别服务商',

      '该权限已经开启': '该权限已经开启',

      '详情已复制': '详情已复制',

      '说话中': '说话中',

      '请先在模型设置中配置服务商': '请先在模型设置中配置服务商',

      '请先添加群成员': '请先添加群成员',

      '请先选择一个工作区再继续': '请先选择一个工作区再继续',

      '请先选择工作区': '请先选择工作区',

      '请填写': '请填写',

      '请求过于频繁，请稍后重试': '请求过于频繁，请稍后重试',

      '请输入角色昵称': '请输入角色昵称',

      '调整计划': '调整计划',

      '调研员': '调研员',

      '调起安装器失败': '调起安装器失败',

      '豆包流式语音': '豆包流式语音',

      '超出工作区范围': '超出工作区范围',

      '跟随主模型': '跟随主模型',

      '跨部门会议': '跨部门会议',

      '跳过': '跳过',

      '转为任务草稿': '转为任务草稿',

      '轮': '轮',

      '轮次': '轮次',

      '软预算：满了会淘汰最旧条目，不会拒绝新增': '软预算：满了会淘汰最旧条目，不会拒绝新增',

      '输入网址或搜索': '输入网址或搜索',

      '输入配对码': '输入配对码',

      '运行中': '运行中',

      '运行限制': '运行限制',

      '返回': '返回',

      '还没有全局记忆': '还没有全局记忆',

      '还没有自动化任务': '还没有自动化任务',

      '这个仓库还没下载到手机': '这个仓库还没下载到手机',

      '这个位置不能用作工作区。': '这个位置不能用作工作区。',

      '这是最后一道确认': '这是最后一道确认',

      '进入 Heracles': '进入 Heracles',

      '进行中': '进行中',

      '连接': '连接',

      '连接 Github': '连接 Github',

      '连接失败': '连接失败',

      '连接端口': '连接端口',

      '连接超时，请检查网络或代理设置': '连接超时，请检查网络或代理设置',

      '退出全屏': '退出全屏',

      '选择': '选择',

      '选择一个项目文件夹开始': '选择一个项目文件夹开始',

      '选择分支': '选择分支',

      '选择工作区': '选择工作区',

      '选择总结成员': '选择总结成员',

      '选择模型': '选择模型',

      '通话模式': '通话模式',

      '部门': '部门',

      '部门会议': '部门会议',

      '配对': '配对',

      '配对码': '配对码',

      '配对端口': '配对端口',

      '重置失败：后端尚未支持重置': '重置失败：后端尚未支持重置',

      '问点什么…': '问点什么…',

      '阿里云 DashScope 实时识别': '阿里云 DashScope 实时识别',

      '随机发言': '随机发言',

      '隐私与权限': '隐私与权限',

      '需要批准': '需要批准',

      '项目官网': '项目官网',

      '顺序发言': '顺序发言',

      '预览': '预览',

      '风险': '风险',

      '飞书 · QQ · 微信 ClawBot': '飞书 · QQ · 微信 ClawBot',

      '首次使用流程': '首次使用流程',

      '驳回': '驳回',

      '高风险操作': '高风险操作',

      '（文档无可提取文本）': '（文档无可提取文本）',

      '（文档无可提取文本，可能是扫描件）': '（文档无可提取文本，可能是扫描件）',

      '（无参数）': '（无参数）',

      '（无说明）': '（无说明）',

      '（无输出）': '（无输出）',

      '（无）': '（无）',

      '（模型提了一个问题，但内容为空）': '（模型提了一个问题，但内容为空）',

      '（空文件）': '（空文件）',

      '（空文档）': '（空文档）',



    };
