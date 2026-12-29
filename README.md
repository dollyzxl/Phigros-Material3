# Material You for Phigros++

A **Material Design 3 (Material You)** dark theme for Phigros++, with bilingual English/中文 settings and automatic compatibility with other mods. Visuals only — scoring, saves and replays are never touched.

面向 Phigros++ 的 **Material Design 3（Material You）深色主题**，内置中英双语设置并自动兼容其他 mod；只改外观，不碰判定、存档与 replay。

## Features / 功能

- Themes the built-in Phigros++ screens: mod catalog, settings, multiplayer rooms, friends, leaderboards, PhiZone, editor and dialogs.
- Any other mod that draws with the official `phigrospp.ui` kit follows the theme automatically.
- The bottom settings tab bar gets an M3 selected pill (native and Phigros++-injected tabs), added as a non-raycast decoration without touching transparent hit areas.
- An optional conservative scan (**off by default**) rounds only large plain container panels of non-UI-kit mods; transparent button hit areas, sliders and Phigros++ screens are never filled.
- Exposes `_G.MD3` plus `md3:ready` / `md3:changed` events so mod authors can adapt explicitly.
- Bilingual English / 简体中文 settings; **English is the default**. Pick a language in settings, then press **Reload mods**.

- 适配 Phigros++ 自建界面：Mods 目录、设置、多人房间、好友、排行榜、PhiZone、编辑器与弹窗。
- 所有使用官方 `phigrospp.ui` 组件的其他 mod 自动跟随主题。
- 底部设置标签栏（含原生与 Phigros++ 注入标签）会在选中项后添加 M3 胶囊；仅新增不拦截点击的装饰，不改动透明热区。
- 提供默认关闭的保守扫描，仅处理未使用 UI kit 的 mod 的大型纯色容器底板；透明按钮热区、滑块与 Phigros++ 界面不会被填色。
- 暴露 `_G.MD3` API 与 `md3:ready` / `md3:changed` 事件，方便 mod 作者主动适配。
- 设置支持 English / 简体中文，**默认英语**；在设置中切换语言后点击 **Reload mods（重载 mod）** 生效。

> Third-party Lua mod for Phigros++. Not affiliated with Pigeon Games or the Phigros++ team. No Phigros art assets are redistributed.
>
> 本项目是 Phigros++ 的第三方 Lua mod，与 Pigeon Games / Phigros++ 官方无关；不随包分发 Phigros 本体美术资源。

## Install / 安装

### In-game from GitHub (recommended) / 游戏内从 GitHub 安装（推荐）

In Phigros++ open **Settings → Mods → Install from GitHub** and enter:

在 Phigros++ 中打开 **设置 → Mods → 从 GitHub 安装**，输入：

```
dollyzxl/Phigros-Material3
```

Or open the deep link on the device:

或在设备上打开链接：

```
phigrospp://install/dollyzxl/Phigros-Material3
```

Unsigned GitHub installs show an "unreviewed mod" warning — review the source and confirm to continue. If a signed version was installed before, later updates must use the same signing key.

未签名的 GitHub 安装会提示“未审核 mod”，确认源码后可继续；若此前安装过签名版本，后续更新必须使用同一签名密钥。

### Manual via adb / 手动 adb 推送

Push the whole `material3/` folder into the device mods directory:

把整个 `material3/` 文件夹推送到设备 mods 目录：

```bash
adb push material3 /sdcard/Android/data/sh.molly.phigrosplusplus/files/phigros++/mods/
adb logcat -s phigros++   # logs / 日志
```

Phigros++ hot-reloads within about a second. On iOS/iPadOS use the Files app to place `material3/` under `phigros++/mods/`.

约 1 秒内热重载，无需重启。iOS/iPadOS 在“文件” App 中把 `material3/` 放入 `phigros++/mods/`。

## Settings / 设置

Open **Phigros++ Settings → Material You**. Labels below are English (default); Chinese appears after switching language.

打开 **Phigros++ 设置 → Material You**。下表为默认英文；切换中文后显示对应中文标签。

| English | 中文 | Description / 说明 |
| --- | --- | --- |
| Language / 语言 | 语言 | English, 简体中文, or Auto (follow game). Restart/reload to apply. / 英语、简体中文或跟随游戏；重载后生效。 |
| Enable Material You theme | 启用 Material You 主题 | Master switch; restores modified components when off. / 总开关，关闭后还原已修改组件。 |
| Color scheme | 配色方案 | M3 Baseline purple, Phigros cyan, pink, green, orange. / M3 紫、Phigros 青、粉、绿、橙。 |
| Corner radius | 圆角大小 | Off (keep slashes) / Compact 12 / Standard 20 / Rounded 28. / 关闭（保留斜切）/ 紧凑 12 / 标准 20 / 圆润 28。 |
| Card opacity | 卡片不透明度 | 50–100%; lower reveals more background art. / 越低越透出背景插画。 |
| Card outline | 卡片描边 | Thin M3 outlineVariant border (experimental). / M3 细描边（实验）。 |
| Theme bottom tab bar | 美化底部标签栏 | Adds an M3 pill behind the selected settings tab (native and injected tabs). It only adds a non-raycast decoration and never touches the transparent hit areas; off removes it. / 在当前选中的设置标签后添加 M3 胶囊（原生与注入标签均生效）；只新增不拦截点击的装饰，不改动透明热区，关闭即移除。 |
| Adapt Phigros++ & UI-kit mods | 适配 Phigros++ 界面与 UI kit mod | Wraps `phigrospp.ui` primitives; keep on. / 包装官方 UI 原语，建议开启。 |
| Scan other surfaces | 扫描其他底板（实验性） | Off by default; only large plain container panels. Hit areas/tabs/sliders are skipped. / 默认关闭，仅处理大型容器底板，跳过点击热区、标签与滑块。 |
| Scan interval | 扫描间隔 | Seconds between scans. / 扫描间隔秒数。 |
| Pause during gameplay | 打歌时停用扫描 | Fully skips the `Level` scene. / 在 Level 打歌场景完全跳过。 |
| System sans-serif font | 系统无衬线字体（实验性） | May cause missing glyphs; turn off if so. / 若缺字请关闭。 |

Tools / 工具按钮：**Rescan current screen now（立即重新扫描）**, **Export current UI hierarchy（导出当前界面层级）** → `phigros++/md3-dump-<scene>.txt`, **Restore all changes（还原所有改动）**, **Reload mods（重载 mod，语言切换后使用）**.

切换配色、圆角、透明度会即时刷新已记录的卡片；进入新场景后列表项会完整套用。

## For mod authors / 给其他 mod 作者

If your mod draws with `phigrospp.ui` (`bar` / `rows` / `tappable` / `panel` …), it gets M3 corners and colors with **zero changes**. For finer control:

如果你的 mod 使用 `phigrospp.ui`（`bar` / `rows` / `tappable` / `panel` 等）绘制界面，**无需改动**即自动获得 M3 外观。需要更精细控制时：

```lua
local md3 = _G.MD3 or phigrospp.md3
if md3 then
  md3.apply(someImage, { role = "primaryContainer", radius = 20, alpha = 0.95 })

  local card = md3.card(parent, "my-card", { 540, 300 }, { 600, 240 },
                       "surfaceContainerHigh", 24)

  local primary = md3.color("primary") -- 0–1 RGBA

  md3.onChange(function(theme)
      -- theme.palette.primary / surface / onSurface ...
  end)
end
```

Color roles / 可用角色：`primary`, `onPrimary`, `primaryContainer`, `onPrimaryContainer`, `secondary`, `tertiary`, `error`, `surface`, `surfaceContainerLowest/Low/(default)/High/Highest`, `onSurface`, `onSurfaceVariant`, `outline`, `outlineVariant`, `inverseSurface`, and more.

If load order is not guaranteed, wait for events / 加载顺序不保证时可监听事件：

```lua
on("md3:ready", function(api)
  api.apply(image, { role = "secondaryContainer" })
end)
on("md3:changed", function(theme) end)
```

This mod only changes client-side visuals and hooks no scoring, judgement, network or replay methods.

本 mod 仅改变客户端视觉表现，不 hook 任何计分、判定、网络或 replay 方法，不影响排行榜公平性。

## Compatibility & limitations / 兼容性与局限

- Skins/hit-sound mods (Phira skins, hit bursts) have a different scope; they affect notes/audio while this affects menu panels, and scanning is off in gameplay by default. / 皮肤与打击音 mod 作用域不同；本 mod 默认不在打歌场景扫描。
- The base song/chapter select uses textured slash art and animations. Scanning only handles textureless solid panels, so coverage there is conservative; Phigros++ built-in screens are themed most completely. After game updates, use **Export current UI hierarchy** and send `md3-dump-*.txt` for new rules. / 原生选歌/章节界面多为带贴图斜切，扫描偏保守；Phigros++ 自建界面适配度最高。更新后可导出层级反馈。
- Only the M3 dark scheme is provided. Light mode would hurt contrast against Phigros' dark background art. / 暂只提供深色 M3 scheme；浅色对比不足。
- All runtime changes are restored on toggle off, reload or unload. / 关闭、重载或卸载时还原全部运行时修改。

## Build, test & release / 构建、测试与发布

There is no build step; `material3/` is the runnable folder. To package:

无需构建，`material3/` 即可运行。打包（`init.lua` 位于 zip 根或唯一顶层文件夹）：

```bash
cd material3 && zip -r ../mod.zip . -x '*.DS_Store'
```

Run the mock-bridge tests with plain Lua 5.4:

用普通 Lua 5.4 运行 mock 测试：

```bash
lua tests/mock_test.lua
```

Releases are built by GitHub Actions when a `v*` tag is pushed. To sign (required for the in-game registry/catalog; optional for direct GitHub install):

推送 `v*` tag 后由 GitHub Actions 生成 release。若要签名（进入官方目录必需；直接 GitHub 安装可选），使用官方脚本：

```bash
curl -fsSLO https://raw.githubusercontent.com/ggmolly/PhigrosPlusPlus/main/scripts/mod.mjs
node mod.mjs keygen                               # prints the secret seed once / 生成密钥对
MOD_KEY=<seed> node mod.mjs sign dollyzxl/Phigros-Material3 v1.2.0 mod.zip
```

Store the private seed only as the repository secret `MOD_KEY`; never commit it. To be listed in the in-game catalog, open a PR to `registry.txt` in [`ggmolly/PhigrosPlusPlus`](https://github.com/ggmolly/PhigrosPlusPlus) with `<github-user>:<public-key>` and `<owner>/<repo>`.

私钥 seed 只能存为仓库 Secret `MOD_KEY`，切勿提交。要进入游戏内 Mod 目录，需向官方仓库 `registry.txt` 提交 `<用户名>:<公钥>` 与 `<owner>/<repo>` 的 PR。

## License / 许可

MIT. Phigros and Phigros++ belong to their respective rights holders.

MIT 许可。Phigros 与 Phigros++ 的版权归各自权利人所有。
