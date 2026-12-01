# Vs Holy Quintet · 精简构建（debug-minimal）

本 README 说明这个**精简分支**改了什么、删了什么、为什么删、以及哪些东西删不得。

原 Codename Engine 的 README（引擎功能、授权条款等）原样保留在 **[README_UPSTREAM.md](README_UPSTREAM.md)**，需要查引擎用法看那份。

---

## 0. 一句话

在 Codename Engine 的基础上，只删**游戏里根本跑不到的东西**：

- 游戏内编辑器、开发者模式、调试面板
- 自动更新系统
- 3D / Nape 物理死链
- 原版四套界面（改用模组自带的 HQ 界面）
- 彩蛋界面、死菜单、死代码、零引用素材

模组运行必需的东西一个不动（清单见第 5 节）。目标是**低内存、小体积、可直接上传编译**。

## 1. 基线

| 项 | 值 |
| --- | --- |
| 仓库 | `zeelingAQ/idk`（你的 fork / 上传库） |
| 原版来源 | `QQQEB159/idk`，最新提交 `94b1ae2`（11-29 09:05） |
| 基线提交 | `e97ffd6` |
| 分支 | `debug-minimal` |
| 内容 | 纯引擎源码 + `embeds_mods`（构建时嵌入为 `mods/holyquintet`）；本包不带 `mods/` 目录内容 |

## 2. 相对原版模组的账目（242 个文件）

对照对象是你 fork 的那份原版：**`QQQEB159/idk`**，最新提交 `94b1ae2`「fixes」（11-29 09:05）。那份原版只有 `en_US`、`es_US` 两套语言。

从 `94b1ae2` 到当前，一共 **242 个文件变动**：**新增 11、删除 191、修改 40**；代码 **+2906 / −22693 行**。

### 2.1 多出来的 11 个文件

这些是本项目**多出来**的内容，原版 `94b1ae2` 里都没有：

| 文件 | 体积 | 内容 | 加入时间 |
| --- | --- | --- | --- |
| `embeds_assets/data/langs/zh-CN/translations.json` | 28K | **简体中文语言包** | 11-29 20:27 |
| `embeds_assets/data/langs/ja/translations.json` | 32K | **日文语言包** | 12-01 02:18 |
| `assets/images/ui/settings/chinese.png` | 4K | 中文旗 | 11-30 00:28 |
| `assets/images/ui/settings/ja.png` | 4K | 日文旗 | 12-01 02:18 |
| `assets/images/game/death/gameover-zh-CN.png` | 28K | 中文死亡界面图 | 11-30 00:28 |
| `assets/images/game/judgement/ratings-zh-CN.png` | 84K | 中文评级图 | 11-30 00:28 |
| `assets/images/game/results/results-zh-CN.png` | 64K | 中文结算图 | 11-30 00:28 |
| `assets/images/ui/common/window_wide.png` | 104K | 加宽的语言选择窗口（四面旗一排用） | 12-01 04:19 |
| `.github/workflows/build-windows.yml` | 12K | Windows 构建脚本 | 12-01 04:24 |
| `art/icon.ico` | 101K | 多尺寸图标（16/32/64/128/256） | 12-01 16:xx（本次） |
| `README_UPSTREAM.md` | — | 原版 README 改名备份 | 12-01 16:xx（本次） |

**语言结论：原版只有英/西两套，本包多出简体中文和日文两套**，外加中文三张界面图、中文旗、日文旗与一块加宽的语言窗口。

### 2.2 修改的 40 个文件

40 = 前序会话 15 + 本次 28 − 两边都碰过的 3（`global.hx`、`HQGameover`、`MessageWindowUI`）。

- 前序会话的 15 个：`android.yml`、`arial.ttf`、`kaisho-S.otf`、`shingo.otf`、`en_US`/`es_US` 翻译、`global.hx`、`HQCredits`、`HQGameover`、`HQGauntlet`、`HQSettings`、`HQSetup`、`CreditInfoUI`、`MessageWindowUI`、`StorageUtil`
- 本次的 28 个：见第 7 节

### 2.3 删除的 191 个

全部是本次会话删的，明细见第 6 节。

### 2.4 时间线与归属

- **11-26 ~ 12-01 04:31（前序会话）**：汉化/日文化、语言选择界面加宽重做、中文结算三图、中文旗与日文旗、移除开发者模式、`FORCE_DEV_MODE`/`FORCE_BOTPLAY`、autoPlay（qtBot）、Disclaimer 译文修正、删 `source/animate`、Windows 构建 workflow。这些改动由你在网页上传/提交，内容来自同一位助手。
- **12-01 15:33 ~ 16:34（本次会话）**：极致精简（删 191、改 28）、HQ 界面接管、hscript 抽象与 DCE 修复、补 `icon.ico`、重写本 README。

同一个助手、多个会话，产出都算在本项目头上——不存在“那些不是我做的”这种区分。

## 3. 优化总览

| 项目 | 原版 | 本包 | 说明 |
| --- | --- | --- | --- |
| 构建裁剪 | 全量（`-dce no` + 全类编译） | `STRIPPED_COMPILE` + DCE | exe 体积主因；`-debug` 构建时自动失效，功能全量 |
| 3D（away3d / flx3d） | 开 | 关 | 模组零 3D 引用，整条链是死的 |
| Nape 物理 | 开 | 关 | 模组零刚体 |
| Modcharting | 开 | 关 | 模组无 modchart 脚本 |
| 编辑器 | 5 套 + 17 个 UI 控件 | 全删 | 不开开发者模式就用不到 |
| 开发者模式 | 设置项 + Debug 整页 + 九键商店 | 全删 | 按需求只留"能玩"的部分 |
| FPS 显示 | 3 档（关/简/详细） | 2 档（关/简） | 详细档那三个面板类已删 |
| 标题/主菜单/选歌/剧情 | 原版四套界面 | 由 HQ 界面接管 | 四个类保留为空壳，避免 20+ 处 `new` 编译失败 |
| 自动更新 | 有 | 全删 | 它会把你更新回原版 CNE，且常驻网络逻辑 |
| 彩蛋 | Gitaroo 暂停界面 | 删 | 模组本来就把它关了，属死代码 |
| 字体 | 原字体 | 原字体（未子集化） | 子集化会缺汉字，已回退 |

## 4. 必要的删除（不删会出问题）

这一节解释"为什么这些必须删"，不是偏好问题：

1. **编辑器体系（79 个源码 + 54 张图）**
   和"不开开发者模式"直接冲突。留着不但占 exe 与内存，编辑器入口还会被误触；而且编辑器 UI 控件与设置菜单共用皮肤，属于最容易互相污染的一块，删干净反而稳定。
2. **自动更新（4 个类 + 设置页入口 + `UPDATE_CHECKING` 宏）**
   它检查的是**上游原版 CNE** 的版本，一旦触发就会把模组覆盖成原版引擎，属于"必须删"而不是"可删"。
3. **开发者模式（设置项、Debug 整页 13 项、主菜单提示、九键进商店）**
   与"只保留两档 FPS、不要开发者模式"直接冲突。`Options.devMode` 变量保留，但已没有任何入口能置 `true`。
4. **Gitaroo Man 彩蛋暂停界面**
   暂停时有概率跳到另一套完全独立的 UI，且模组脚本里本来就写了 `Flags.DEFAULT_GITAROO = false` 把它关掉——留着只是死代码加一套死素材。
5. **3D / Nape**
   模组零引用：`flx3d` 只出现在宏白名单和商店脚本的注释里，Nape 零刚体。不删就是白背一整条库。
6. **死菜单 / 死代码 / 死素材**
   `ModSwitchMenu`（无调用者）、`credits` 整包（设置页无入口）、`UpdateUtil` 系列、四个 FPS 面板类、零引用素材。

## 5. 保留但"删不得"的清单

下面这些看起来像编辑器/调试残留，其实**删了会坏**，已刻意保留：

| 保留项 | 谁在用 | 删了会怎样 |
| --- | --- | --- |
| `embeds_assets/images/editors/ui/*`（button、grayscale-button、inputbox、inputbox-small、context-bg、context-icons、menu-item、slider、normal-popup、grayscale-popup、warnings/error、warnings/warning） | 设置菜单基类 `TreeMenu extends UIState` 的皮肤 | 设置页整个起不来 |
| `editors/bgs/charter.png`、`editors/charter/note.png`、`editors/stage/selectionDot.png` | `UIState` / 设置页的滚动与小图标 | 设置页缺图报空 |
| `assets/sounds/editors/charter/metronome.ogg` | `HQSettings`（歌曲偏移预览）、`GameplayOptions` | 偏移试听没声音 |
| `shingo.otf` / `kaisho-S.otf` / `rowdy.otf` 原字体 | 全局脚本与所有 UI 文本 | 子集化会缺汉字（已回退，勿再裁） |
| `TitleState` / `MainMenuState` / `FreeplayState` / `StoryMenuState` 四个类文件 | 引擎 20+ 处 `new ...()` | 删文件会大面积编译失败（现只留空壳转 HQ） |
| `SaveWarning` / `PlaytestingWarningSubstate` / `saveWarn()` | 3 个模组 hscript（`HQGameover`、`HQGameoverMeguca`）与 `PlayState`/`PauseSubState` 仍在调用 | 歌曲结束/重开时未保存提示链断 |
| `WarningState`（开机告警屏） | `MainState` 按 `Flags.DISABLE_WARNING_SCREEN` 进入 | 首次启动流程断 |
| `GameOverSubstate` | `PlayState` 1766 处与 `Flags.DEFAULT_GAMEOVER_SCRIPT` | 死亡结算断 |
| `StatsInfo`（`#if gl_stats`） | `Framerate` 的分类表 | 编译期报缺类 |
| `Options.editorSFX` / `intensiveBlur` / `bypassEditorsResize` | `UIState` / `UIWarningSubstate` / `UIScaleMode` | 设置页编译失败 |

## 6. 删除清单（191 个文件，16.83 MB）

按类别统计（体积为未压缩原文件大小）：

| 类别 | 数量 | 体积 | 代表 |
| --- | --- | --- | --- |
| 编辑器源码 | 79 | 0.55 MB | `editors/charter`(29)、`character`(10)、`stage`(9)、`alphabet`(4)、`extra`(3)、`editors/`(6)、`ui/`(18，含 `old/`)、以及 `EditorPicker`、`EditorTreeMenu`、`UIDebugState`、`ModConfigWarning`、`SaveSubstate`、`UndoList`、`UISoftcodedWindow` |
| 其中：编辑器 UI 控件 | 18 | — | `UIAudioPlayer`、`UIRadioButton`、`UIImageExplorer`、`UIAutoCompleteTextBox`、`UIDropDown`、`UICompactColorwheel`、`UISubstateWindow`、`UIBackdrop`、`UICheckbox`、`UIScrollBar`、`UIFileExplorer`、`UITopMenu`、`UIButtonList`、`UIIconColorPicker`、`UIColorwheel`、`UIWindow`、`old/OldUISliceSpriteTri` |
| 编辑器图片 | 54 | 0.49 MB | 事件图标、编辑按钮、音频条、滚动条、上传/删除按钮等 |
| 引擎/菜单图片 | 30 | 3.82 MB | 原版标题界面（`titlescreen/*`）、原版周目卡（`storymenu/*`）、`menuBGMagenta`、`menuContrast`、`menuEditors`、`mainmenu/donate`、彩蛋用的 `pauseAlt/*` |
| 其他素材 | 9 | 11.91 MB | `bunkyu.otf`(4.66)、`aflashback-midsong.mp4`(4.51)、`anim_freeplay/spritemap1-locked.png`(2.04)、`HQ_Options.ogg`(0.78)、`noise512.png`(0.77)、`songs/test/`(0.73)、`pause-main.ogg`(0.60) |
| 自动更新 | 4 | — | `UpdateUtil`、`UpdateScreen`、`UpdateAvailableScreen`、`AsyncUpdater` |
| FPS 面板 | 4 | — | `ConductorInfo`、`FlixelInfo`、`SystemInfo`、`AssetTreeInfo` |
| 3D | 4 | — | `flx3d/*` |
| 其余引擎源码 | 5 | — | `GitarooPause`、`ModSwitchMenu`、`credits/CreditsMain`、`credits/CreditsCodename`、`DebugOptions` |
| 模组脚本 | 2 | — | `HQShop.hx`、`HQDebug.hx` |

v10 追加的开关项（不占文件数）：`Flags.DEFAULT_GITAROO`、`Flags.GITAROO_CHANCE`、`PlayState.allowGitaroo` 及模组脚本里那一行赋值。

## 7. 修改清单（28 个文件）

| 范围 | 文件 | 改动 |
| --- | --- | --- |
| 构建 | `project.xml` | 开 `STRIPPED_COMPILE`；关 3D/Nape/modcharting/`COMPILE_ALL_CLASSES`；`CUSTOM_CLASSES`、`HSCRIPT_ABSTRACT_SUPPORT`、`addAdditionalClasses()` 改为常开；删 `UPDATE_CHECKING` |
| 构建 | `.github/workflows/build-windows.yml` | 关 AVX2；补 icon.ico 检查；构建后 AVX2 指令自检 |
| 构建 | `macros/Macros.hx` | 排除清单改回 `Compiler.include("funkin")`（配合常开） |
| 界面 | `TitleState`/`MainMenuState`/`FreeplayState`/`StoryMenuState` | 改为 HQ 界面壳（`ModState`），文件保留 |
| 界面 | `embeds_mods/data/global.hx` | 删 `redirectStates` 表与 `preStateSwitch` 替换循环（语言逻辑保留）；删 `Flags.DEFAULT_GITAROO` 一行 |
| 界面 | `embeds_mods/source/ui/MessageWindowUI.hx` | 重写 `languagechoose` 间距（`gap=boxW*0.025`、整排居中、缩放上限 1.5） |
| 系统 | `PlayState` | 删编辑器分支（`chartingMode` 变常量）、删彩蛋暂停分支、保留 `saveWarn` 链 |
| 系统 | `Framerate` | `%3` → `%2`（只剩关/简），删四个面板类的创建 |
| 系统 | `Flags` | 去 `Exit to charter`、去 Gitahoo 两项、去 update 相关 |
| 系统 | `Main` / `MainState` / `Conductor` / `Stage` / `Character` / `GameOverSubstate` / `PauseSubState` | 清理对已删类/项的引用与死分支 |
| 设置 | `Options` / `OptionsMenu` / `MiscOptions` | 删 devMode 复选框、Debug 入口、beta 更新与配置告警项 |
| 编辑器残留 | `SaveWarning` | `selectionClass` 类型由 `Class<EditorTreeMenu>` 改为 `Class<flixel.FlxState>` |
| 模组 | `HQMainMenu` / `HQGameover` / `HQGameoverMeguca` / `HQGodukaPrompt` | 清理对已删引擎类的引用与小商店逻辑 |

## 8. 修复记录

- **v9**：修 `SaveWarning` 对已删 `EditorTreeMenu` 的类型引用（编译级）；
  修 `STRIPPED_COMPILE` 误关 `CUSTOM_CLASSES` / `HSCRIPT_ABSTRACT_SUPPORT`（会让模组所有 hscript 类声明与 `FlxColor` 静态字段失效）；
  把 `Macros.addAdditionalClasses()` 改为常开（否则 DCE 会裁掉脚本里才 `new` 的类）。
- **v10**：删 Gitaroo 彩蛋界面及其开关、素材。
- **v11**：恢复 `assets/images/menus/alphabet-bold.png/xml`——它被 `embeds_assets/data/alphabet.xml` 的 `<bold spritesheet="menus/alphabet-bold">` 引用，之前按"源码零引用"误判删除，会让对话里的加粗文本加载失败。

## 9. 构建

1. 把本包整体上传到仓库（覆盖），推送到 `debug-minimal` 或 `main`；
2. 跑 `.github/workflows/build-windows.yml`；
3. `-debug` 构建时 `STRIPPED_COMPILE` 不生效，功能全量，适合和精简版对照排查；
4. 必须存在 `art/icon.ico`（workflow 会检查，缺了直接失败）。

AVX2 说明：workflow 里注释掉 hxcpp MSVC 工具链的 `MSVC_ARCH`、去掉 zlib 的 `-DX86_AVX2`，并在构建后扫描 exe，若命中 AVX2 指令即判失败——这是给不支持 AVX2 的老 CPU 用的。

## 10. 已知风险（尚未实机验证）

本包在云电脑上只做了静态核对，没有本地 Haxe/Windows 环境，所有编译验证都靠 GitHub Actions：

- 四个 HQ 界面壳用 `ModState(...)` 切状态的等价性只能靠跑一遍确认；
- `HQMainMenu` 里若还有"回主菜单"的调用，会原地重开而不是退回标题；
- `saveWarn` 链路仍在（3 个脚本调用），未改；
- 悬挂引用（**当前无加载入口，不会触发**，但以后若恢复旧界面需补素材）：
  `data/titlescreen/titlescreen.xml` → `menus/titlescreen/*`；
  `data/weeks/weeks/*.xml` → `menus/storymenu/*`；
  `data/dialogue/characters/senpai.xml` → `menus/storymenu/characters/senpai`。

## 11. 体积预期

删掉的是 16.83 MB 素材 + 79 个编辑器类 + 自动更新 + 四个 FPS 面板类；exe 侧因为 `STRIPPED_COMPILE` + DCE 会明显小于原版 98.96 MB，具体以 Actions 产物为准（本机无法编译，不给虚数）。

## 12. 授权

代码与素材的授权沿用上游：见 [LICENSE](LICENSE) 与 [README_UPSTREAM.md](README_UPSTREAM.md) 的 Usage Info。
