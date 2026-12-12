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

## 3. 当前编译错误（76 条）

`haxelib run lime build html5` 已能跑到底，错误集中在 **lime / openfl fork 的 web 后端**，不是游戏源码：

| 位置 | 现象 |
| --- | --- |
| `lime/utils/Assets.hx:342`、`lime/utils/AssetLibrary.hx` 多处 | `lime.media.AudioBuffer has no field __isDisposed`（js 版 AudioBuffer 没这个字段） |
| `lime/media/AudioManager.hx:463/492` | 同上，音频管理器按 cpp 写的 |
| `openfl/display/BitmapData.hx:3531` | js 目标缺字段/API |
| `source/funkin/backend/utils/AudioAnalyzer.hx:5` | `lime.utils.ArrayBufferView.ArrayBufferIO` 在 js 下不存在 |

结论：这套 fork 的 html5 后端是半成品（cpp 优先），要先补齐库层才能谈游戏层。

## 4. 图集重打（已完成并验证）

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

## 5. 下一步（需要选路）

- A 路：继续补 lime/openfl fork 的 web 后端（76 条错误，估计 5–10 个根因）。修完才能编译空壳，之后再处理 `sys` 调用点、模组加载、视频过场。
- B 路：绕开引擎，用 JS/WebGL 写单曲播放器，吃 `Animation.json` + 谱面 + 音频，只覆盖一首歌。

两条路的资源侧都复用 `repack_atlas.py` 和后面要写的打包脚本。