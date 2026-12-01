# MonsterDeleter for macOS

在访达里选一个文件或文件夹，请一只戴橙色围巾的怪兽把它踢进废纸篓。应用用 Swift、AppKit 和 SwiftUI 编写，动画和音效在本机生成。

## 安装和使用

1. 从 [GitHub Releases](https://github.com/it8090/MonsterDeleter/releases/latest) 下载 `MonsterDeleter-*-universal.dmg`，打开磁盘映像，把 `MonsterDeleter.app` 拖到「应用程序」。需要 macOS 14 或更高版本。通用包包含 Apple Silicon 和 Intel 两种架构。
2. 启动应用。在访达里选中一个文件或文件夹，右键打开「服务」并选择「召唤怪兽摧毁」。也可以从菜单栏的爪印图标打开应用，再选取或拖入一个目标。
3. 核对文件名与所在文件夹后，点击「移到废纸篓」。怪兽出脚前可以点击「取消」或按 `Esc`。需要恢复文件时，在废纸篓中使用访达的「放回原处」。

如果「服务」菜单里没有入口，可以在「系统设置 → 键盘 → 键盘快捷键 → 服务」的文件和文件夹分类中查看「召唤怪兽摧毁」。

GitHub 首发包采用临时签名（ad hoc），下载后可能被 Gatekeeper 拦截。也可以在本机从源码构建运行。

## 从源码构建

需要 Xcode 16 或更高版本提供的 Swift 6 工具链。

```sh
swift test
./script/build_and_run.sh --verify
./script/build_and_run.sh --release
```

`--verify` 构建并启动 `dist/MonsterDeleter.app`。`--release` 在 `dist/release/` 生成通用 `.app`、DMG 和对应的 SHA-256 校验文件。

如需核对下载文件，将 DMG 和同名 `.sha256` 文件放在同一目录后运行 `shasum -a 256 -c MonsterDeleter-0.1.0-universal.dmg.sha256`。

## 致谢

项目灵感和原始 Windows 版本来自原作者 [531149627](https://github.com/531149627) 的 [MonsterDeleter](https://github.com/531149627/MonsterDeleter)。感谢作者提出用怪兽表演来替代普通删除动画的创意。
