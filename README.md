# VXQuick · 外屏快捷键

[English](README.en.md) · [下载源码](https://github.com/cphym26-cjx/VXQuick/releases/latest) · [MIT](LICENSE)

观看短片 · [中文](https://github.com/cphym26-cjx/VXQuick/releases/download/v1.2.1/VXQuick-CN.mp4) / [English](https://github.com/cphym26-cjx/VXQuick/releases/download/v1.2.1/VXQuick-EN.mp4)

专为 **Apple 芯片 Mac + 优派 VX2780-2K-PRO** 编写的菜单栏工具。接入外屏时恢复 2 倍 HiDPI 和 170 Hz，读文档时可以一键换到 120 Hz。拔线后取消待执行的调整，内屏交给 macOS 管理。

| 快捷键 | 操作 |
| --- | --- |
| ⌃ ⌥ ⌘ D | 恢复 170 Hz |
| ⌃ ⌥ ⌘ R | 切换至 120 Hz 阅读模式 |
| ⌃ ⌥ ⌘ ↑ / ↓ | 外屏硬件亮度增减约 5 个百分点 |

⌃、⌥、⌘ 分别是 Control、Option、Command。也可以点菜单栏的 **2K** 操作。界面为中文。

## 安装

需要 Apple 芯片、macOS 14 或更新版本和 Swift 6 工具链。可通过 `xcode-select --install` 安装命令行工具。建议直连 DisplayPort，在显示器菜单开启 DDC/CI。

```sh
git clone https://github.com/cphym26-cjx/VXQuick.git
cd VXQuick
./build.sh
open build/外屏快捷键.app
```

构建会运行离线测试并在本机临时签名。首次启动会尝试切换外屏。长期使用可先退出，再把应用拖进「应用程序」。需要登录自动运行时，在系统设置的登录项中手动添加。卸载时退出应用，移除登录项并删除应用。已设置的显示器硬件亮度会保留。

## 为什么有两档？

两档都需要系统已提供 **1280 × 720 HiDPI**，对应 2560 × 1440 渲染。在一台实测设备上，170 Hz 输出 YCbCr 4:2:2，120 Hz 输出 RGB。工具只选择刷新率和显示模式，无法强制输出编码。线材、扩展坞和系统版本都会影响结果。唤醒、重新接入或重新启动应用时恢复 170 Hz。

## 排查与开发

- 没有目标模式时不会创建虚拟屏或使用普通 720p。先检查线材和系统可用模式。
- 镜像、旋转或多台同型号显示器会跳过模式切换。硬件亮度只支持一台外屏，依赖非公开 IOAVService 接口，系统更新后可能不可用。不要同时运行多个 DDC 控制器。
- 快捷键冲突时请使用菜单。程序不联网，不记录输入内容，仅保存本机状态。
- `./build.sh --test` 只跑模式、机型和亮度边界测试。发布前应在真机检查重连、唤醒、两档刷新率及亮度读回。参见 [测试步骤](TESTING.md)。

灵感来自 [FreeDisplay](https://github.com/huberdf/FreeDisplay) 的显示器控制功能。VXQuick 独立运行，无需安装 FreeDisplay。项目与优派及 Apple 无隶属关系。
