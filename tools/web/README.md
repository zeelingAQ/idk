# 网页端（Toy 特供版）推进记录

目标：`html5` 分支上做一首歌的可玩网页版，包体 ≤50MB（Toy 上限），手机浏览器可跑。
PC/安卓主线不动。

## 1. 工具链状态（云主机，已打通）

- Haxe 4.3.7 + lime 8.3.1(self fork) + openfl 9.5.2(self fork) + flixel 6.2.1(self fork)，均在 `/home/user/tools/haxelib`。
- 原来 `lime` 命令行一启动就崩：`Primitive not found : lime@lime_bytes_write_file`。
  原因是仓库里的 `lime.ndll` 与 Haxe 源码不同步，而 `lime-rel/ndll` 又需要 GLIBC 2.38（本机 2.35）。
  处理：用 `-D disable_cffi` 重编 `tools.n` 与 `run.n`，让 lime 命令行走纯 Haxe 文件 API。
  ```bash
  source /home/user/tools/buildenv.sh
  cd /home/user/tools/haxelib/lime/git/tools && haxe tools.hxml -D disable_cffi
  cd .. && haxe -cp tools -cp src -main RunScript -neko run.n -D disable_cffi
  ```
- 补装缺失依赖：`haxelib install jsoni18n 1.1.0`、`haxelib git HaxeGJClient https://github.com/GamerPablito/HaxeGJClient`。

## 2. 分支上已做的改动

- `project.xml`：`MODCHARTING_FEATURES` / `COMPILE_ALL_CLASSES` / `THREE_D_SUPPORT` / `NAPE_ENABLED` 追加 `|| html5`。
- 21 个文件的 `import sys.*` 加 `#if sys` 守卫；`Character.hx` 删掉未使用的 `sys.FileSystem`。
- `ThreadUtil.hx`：把 `funkin...Logs` 的导入提到 `typedef Thread` 之前（非 sys 目标会报 “import after declaration”）。

## 3. 编译状态：已通过

`haxelib run lime build html5` → **exit 0，0 错误**，产物 `export/release/html5/bin`（327MB，`index.html` 3KB）。
库栈必须用仓库内 `.haxelib`（lime 8.1.2 / openfl 9.2.2 / flixel 5.3.0），不能用全局新版。

第二批修复（未提交清单见 git status）：`AudioAnalyzer` 的 js 分支用 `js.lib.DataView` 读样本；
补 `lime/_internal/backend/html5/HTML5AudioSource`（`loopTime`）和 `HTML5Application`（复制进 source 覆盖 haxelib 版）；
`TouchPad` / `UIImageExplorer` / `UIFileExplorer` / `CoolUtil` / `ModsFolder` / `MainState` / `TranslationUtil` /
`SongCreationScreen` / `CharacterEditor` / `Main` 里所有文件系统与命令行调用加 `#if sys`。

## 4. 运行时状态：能启动，卡在「图片异步」

在无头 Chromium（`--headless=new --use-angle=swiftshader`）里实测：

- 预加载器跑完（约 35s / 4500 个请求）→ `MainState.create` → `TitleState.create` 全部走通，无异常。
- 文本资源原本全挂：html5 下 lime 的 TEXT 资源「只存在于异步侧」，同步 `Assets.getText` 一律返回 null，
  第一处崩在 `IniUtil.parseStringToMap`（`Cannot read properties of null (reading 'indexOf')`）。
  已修：`source/openfl/utils/Assets.hx` 的 `getText` 加 web 回落 `openfl.utils.WebText`（同步 XHR + 缓存），
  `IniUtil` 顺便做 null 兜底。修完语言表正常加载（`Found languages: en/English`）。
- 图片资源同样只存在于异步侧：`LimeAssets.getImage(id)` 同步返回 null，于是 `logo` / `gf` 这类精灵
  `graphic=null`、`frames=null`，画到它们时 `_frame` 还是 null，`_frame.type` 抛错，主线程随即卡死。

结论：**拦路虎不是 atlas，是 openfl 在 html5 上的同步资源层**。浏览器里图片解码无法同步完成
（`Image` 只能异步 decode），所以引擎里「随手 `Assets.getBitmapData(path)`」的写法在 web 上必然拿到 null。

## 5. 下一步（唯一可行路线）

1. 写一个 web 预加载器替掉 `flixel.system.FlxPreloader`：启动时用 `lime.utils.Assets.loadImage()` **异步**把
   本次要用的图片全部灌进 lime 缓存；之后所有同步 `getImage` 才有效。
2. 预加载集合必须按「单曲」裁剪（全量 883 张 PNG 解码 4GB，手机必炸）：角色 / 舞台 / UI / 字母表 / 血条 / 音符。
3. 空帧兜底（`_frame == null` 时直接 return）避免一个缺图把整个绘制线程打死。
4. 之后才是 atlas 切口（`repack_atlas.py`）、音频重压、字体 woff2 子集、50MB 打包。

## 6. 图集重打（已完成并验证）

`tools/web/repack_atlas.py`：把 Animate Atlas 拆成多张 ≤2048 的页，`Animation.json` 不动（按精灵名引用）。

```bash
python3 tools/web/repack_atlas.py assets/images/characters/kyoko-base -o /tmp/out --max 2048 --scale 0.5 --validate
```

实测（`--validate` 逐精灵像素比对，全部一致）：

| 角色 | 原始贴图 | 1.0x | 0.5x |
| --- | --- | --- | --- |
| kyoko-base | 8192×4566 / 143MB 解码 | 10 页 / 160MB | 3 页 / 48MB |
| gf-base | 8192×3523 / 110MB | — | 2 页 / 32MB |
| sayaka-base | 8188×2259 / 71MB | — | 2 页 / 32MB |
| homura-base | 8189×2248 / 70MB | — | 2 页 / 32MB |
| 其余 12 个角色 | 2–59MB | — | 各 1 页 / 16MB |

16 个角色全部 0.5x 重打后：22 页、磁盘 34MB、全驻留显存 92MB。
一首歌按 2–4 个角色算，磁盘约 6–12MB、显存 32–96MB。

**注意**：切页只解决「超过移动端 4096 纹理上限」，不减少总像素；真正压显存靠 `--scale` 和按歌裁精灵。

## 7. 调试工具

- `tools/web/cdp_probe.mjs <url> <秒> <截图>`：新开标签页跑页面，流式打印 console/异常并截图。
- `tools/web/cdp_shot.mjs <截图> [表达式]`：附着到当前页面截图 / 求值。
- `tools/web/cdp_pause.mjs`：主线程忙时打断并打印 JS 调用栈。
- 页面卡死时 `Runtime.evaluate` 也会超时，此时用 `FunkinGame.mark()`（同步 XHR 打 `/__mark/...`）
  写面包屑，再 `strings .web-server.log | grep __mark` 看卡在哪一行——比 trace 可靠，trace 会丢在缓冲里。
