# VXQuick · 外屏快捷键

[English](README.en.md) · [下载最新版](https://github.com/cphym26-cjx/VXQuick/releases/latest) · [MIT](LICENSE)

v1.2.1 基础功能演示 · [中文](https://github.com/cphym26-cjx/VXQuick/releases/download/v1.2.1/VXQuick-CN.mp4) / [English](https://github.com/cphym26-cjx/VXQuick/releases/download/v1.2.1/VXQuick-EN.mp4)

专为 **Apple 芯片 Mac + 优派 VX2780-2K-PRO** 编写的菜单栏工具。接入外屏时恢复上次确认的缩放和刷新率，读文档时可以一键换到 120 Hz。拔线后取消待执行的调整，内屏交给 macOS 管理。

| 快捷键 | 操作 |
| --- | --- |
| ⌃ ⌥ ⌘ 1 / 2 / 3 | 200% / 约 175% / 约 150%，保留当前支持的刷新率 |
| ⌃ ⌥ ⌘ D | 恢复 170 Hz |
| ⌃ ⌥ ⌘ R | 切换至 120 Hz 阅读模式 |
| ⌃ ⌥ ⌘ ↑ / ↓ | 外屏硬件亮度增减约 5 个百分点 |

⌃、⌥、⌘ 分别是 Control、Option、Command。也可以点菜单栏的 **2K** 操作。界面为中文。

## 安装

下载页提供 Apple 芯片版 ZIP。应用仅做临时签名，未经 Apple 公证，macOS 可能阻止启动。也可以按照下方步骤从源码构建。升级前请退出旧版。

**先检查可用档位。** 打开菜单栏的「2K」查看标记。也可在安装后运行以下只读命令。方括号内是系统提供的刷新率，空列表表示该档不可用。新增的两档可能需要另行配置显示器，单独安装应用不会添加系统模式。

```sh
/Applications/外屏快捷键.app/Contents/MacOS/VXQuick --probe
```

### 从源码构建

需要 Apple 芯片、macOS 14 或更新版本和 Swift 6 工具链。可通过 `xcode-select --install` 安装命令行工具。建议直连 DisplayPort，在显示器菜单开启 DDC/CI。

```sh
git clone https://github.com/cphym26-cjx/VXQuick.git
cd VXQuick
./build.sh
open build/外屏快捷键.app
```

构建会运行离线测试并在本机临时签名。首次启动会尝试切换外屏。长期使用可先退出，再把应用拖进「应用程序」。需要登录自动运行时，在系统设置的登录项中手动添加。卸载时退出应用，移除登录项并删除应用。已设置的显示器硬件亮度会保留。

## 缩放与刷新率

默认 1280 × 720 HiDPI、170 Hz。另两档为 1456 × 819 和 1712 × 963。每档需要 macOS 已提供对应的 2× HiDPI 模式和目标刷新率。应用本身不安装系统配置。菜单标记「未加载」时，点击不会更改显示设置。在一台实测设备上，170 Hz 输出 YCbCr 4:2:2，120 Hz 输出 RGB。工具只选择刷新率和显示模式，无法强制输出编码。线材、扩展坞和系统版本都会影响结果。唤醒、重新接入或重新启动应用时恢复上次确认的组合。

## 排查与开发

- 没有目标模式时不会创建虚拟屏或使用普通 720p。先检查线材和系统可用模式。
- 镜像、旋转或多台同型号显示器会跳过模式切换。硬件亮度只支持一台外屏，依赖非公开 IOAVService 接口，系统更新后可能不可用。不要同时运行多个 DDC 控制器。
- 快捷键冲突时请使用菜单。程序不联网，不记录输入内容，仅保存本机状态。
- `./build.sh --test` 只跑模式、机型和亮度边界测试。发布前应在真机检查重连、唤醒、两档刷新率及亮度读回。参见 [测试步骤](TESTING.md)。

灵感来自 [FreeDisplay](https://github.com/huberdf/FreeDisplay) 的显示器控制功能。VXQuick 独立运行，无需安装 FreeDisplay。项目与优派及 Apple 无隶属关系。
