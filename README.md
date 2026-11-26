# Study Flip Clock

A tiny, always-on-top study timer for macOS — **flip-clock digits on a floating slab of glass**, and nothing else. No title, no "focusing…" caption, no chrome. Just `mm:ss`.

![preview](preview.png)

## What it is

- **mm:ss only** — up to 60 minutes, no hours digit.
- **Real flip** — only the white digits rotate on the X axis; the card stays still.
- **Floating glass** — `NSVisualEffectView` samples whatever is behind it in real time, plus a specular top, an inner bottom shade, a 1px rim and a refraction line along the bottom edge. Three opacities: clear / standard / heavy.
- **Your own duration** — double-click the digits, type minutes, press return.
- **Quiet** — click to pause/resume, drag to move (it remembers), and a soft *Glass* chime when time is up.

## Usage

```
open "/Applications/学习倒计时.app"
```

- **Double-click** the numbers → duration panel (1–60 min, presets 5/10/15/25/45/60, ⏎ to start).
- **Single click** toggle · **drag** to reposition · **right-click** for presets, reset, font size, glass density, hide the slab, snap to top, quit.
- Launch flags for scripting: `--start`, `--minutes=25`.

## Build from source

```bash
./build.sh          # compiles main.swift straight into /Applications/学习倒计时.app
open "/Applications/学习倒计时.app"
```

One file, `main.swift` (AppKit + Core Animation, no dependencies). Layout constants live in `WidgetView.update()`; the glass layers (`sheenLayer`, `bottomShadeLayer`, `rimLayer`, `bottomLine`) hang off `tint.layer`, because anything attached to `self.layer` gets buried under the backdrop and tint subviews.

macOS 11+ · Apple Silicon or Intel · `LSUIElement` (no Dock icon). The build lands in `/Applications`, so it shows up in **Launchpad** and Spotlight with no copy/paste dance.

## Notes on the glass

`NSVisualEffectView` with `.behindWindow` blending does sample the desktop live, but Apple's materials take **light, not shape** — you get the wallpaper's colour bleeding through, not its text. Pick **clear** to let real shapes show (at the cost of legibility), or accept the frost. Capturing the screen yourself for a true backdrop blur would need Screen Recording permission and constant GPU work — not worth it on a 100-point timer.

## 中文说明

一个挂在桌面上的极简学习计时器：翻页钟的白色数字，浮在一块实时采样背景的毛玻璃上。只有「分:秒」，最长 60 分钟。

- 双击数字 → 设定条，输入分钟回车即开始；单击暂停/继续；拖动挪位置并记住。
- 右键 → 快捷时长、归零、字号、玻璃浓度（通透/标准/厚实）、显示底板、回到屏幕顶部、退出。
- 改它：`./build.sh` 重新编译。数字 `TimesNewRomanPS-BoldMT`，中文 `KaitiSC`；翻的是 label 的 `transform`（绕 X 轴 ±90°），底板不动。

## License

MIT — see [LICENSE](LICENSE).
