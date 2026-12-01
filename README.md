# MonsterDeleter for macOS

从访达召唤大将怪兽，在实际桌面画面上瞄准文件。怪兽走到图标旁确认后踢出烟尘，最后骑着雷欧离开。macOS 版由 Swift、AppKit 和 SwiftUI 实现，使用 Windows 原项目的逐帧图和音轨。

## 安装和使用

1. 从 [GitHub Releases](https://github.com/it8090/MonsterDeleter/releases/latest) 下载 `MonsterDeleter-*-universal.dmg`，打开磁盘映像，把 `MonsterDeleter.app` 拖到「应用程序」。需要 macOS 14 或更高版本。通用包包含 Apple Silicon 和 Intel 两种架构。
2. 启动应用。在访达里选中一个文件或文件夹，右键打开「服务」并选择「召唤大将怪兽摧毁」。也可以从菜单栏的爪印图标打开应用，选取或拖入一个目标后点击「到访达瞄准」。
3. 用红色准星点击图标的位置，等怪兽走近后选择「是的」或「嘤嘤嘤就是这个」。演出使用访达已经选中的项目，准星决定特效出现的位置。
4. 踢击前可以按 `Esc` 取消。需要恢复文件时，在废纸篓中使用访达的「放回原处」。

如果「服务」菜单里没有入口，可以在「系统设置 → 键盘 → 键盘快捷键 → 服务」的文件和文件夹分类中查看「召唤大将怪兽摧毁」。

GitHub 首发包采用临时签名（ad hoc），下载后可能被 Gatekeeper 拦截。也可以在本机从源码构建运行。

## 从源码构建

需要 Xcode 16 或更高版本提供的 Swift 6 工具链。

```sh
swift test
./script/build_and_run.sh --verify
./script/build_and_run.sh --release
```

`--verify` 构建并启动 `dist/MonsterDeleter.app`。`--release` 在 `dist/release/` 生成通用 `.app`、DMG 和对应的 SHA-256 校验文件。

如需核对下载文件，将 DMG 和同名 `.sha256` 文件放在同一目录后运行 `shasum -a 256 -c MonsterDeleter-0.2.0-universal.dmg.sha256`。

## 致谢

感谢原作者 [531149627](https://github.com/531149627) 的 [MonsterDeleter Windows 版](https://github.com/531149627/MonsterDeleter)。瞄准背景、怪兽与雷欧逐帧图、爆炸动画及音乐和语音均来自原项目的 [素材目录](https://github.com/531149627/MonsterDeleter/tree/f2c43fd3c7efc6bb309d52d4f3884197fcaeaf40/assets)。相关素材权利归各自权利人所有。
