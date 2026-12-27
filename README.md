# Mochi Garden · 麻薯小院

在 Mac 桌面养一只陪你打字的猫、一盆会开花的植物和一缸小鱼。三个小伙伴可以独立开关、拖动摆放，也能和 [Mochi 鼠标猫](https://github.com/Coder-Fiora/mochi-cursor) 一起运行。

**[下载 Mac 版](https://github.com/Coder-Fiora/mochi-garden/releases/latest)** · [完整玩法和安装说明](安装与使用.txt) · [MIT 许可证](LICENSE)

![三个伙伴的加速演示](Mochi-Garden.gif)

## 快速上手

适用于 macOS 13 及以上的 Apple 芯片和 Intel Mac。下载 Releases 中的 `Mac-Universal.zip` 安装包，解压后把 `Mochi Garden.app` 拖到「应用程序」并打开。发布包使用本地临时签名，未经过 Apple 公证。

点击菜单栏的小芽打开小院。选「整理位置」拖动小伙伴，摆好后点击「完成摆放」。平时鼠标会点到浮窗下面的应用，请在小院面板的鱼缸内体验点击和拖动。

| 小伙伴 | 可以做什么 |
| --- | --- |
| 键盘喵 | 跟着打字左右敲爪，快打会冒汗，闲下来会打盹。支持四种毛色和每日敲击统计。 |
| 桌面盆栽 | 打字、活跃和浇水都能积累成长点。粉雏菊、向日葵和小草莓分别保存进度，成熟后可以收获再种。 |
| 小鱼缸 | 养 2 至 6 条鱼。靠近时鱼群会散开，投喂后会追食。支持水波、气泡和昼夜切换。 |

动图加速演示了生长过程，实际进度取决于使用和浇水。可在「更多设置」中切换显示器、查看收获和设置登录启动。

![小院控制面板](小院面板.png)

## 隐私与权限

普通模式使用系统累计按键次数的变化和闲置时长来驱动动画，无需输入监控权限。特殊按键动作默认关闭。手动启用并授权后，会在本机根据按键代码识别回车、删除、⌘C 和 ⌘V。应用不把按键转成文字，不保存按键代码，不读取剪贴板。设置和统计保存在本机。

## 开发

应用使用 Swift、AppKit、Core Graphics 和 Core Animation，运行时无需第三方库。应用标识为 `local.mochi.garden`。

在有 Apple Command Line Tools 的 Mac 上执行以下命令。已经随源码提供图标。第一行用于重新生成图标和演示动图，可以跳过。

```sh
bash artwork.sh
bash build.sh
arch -arm64 'Mochi Garden.app/Contents/MacOS/MochiGarden' --verify
arch -x86_64 'Mochi Garden.app/Contents/MacOS/MochiGarden' --verify
'Mochi Garden.app/Contents/MacOS/MochiGarden' --exercise
```

使用当前芯片支持的架构执行测试。Apple 芯片运行 Intel 测试需要 Rosetta。构建脚本执行本地临时签名，未连接公证服务。测试版与已安装版的应用标识一致，做桌面窗口测试前先退出常驻版。

## 结构与测试

- `Sources/Garden.swift` 管理当日计数、三种植物进度、位置和外观。按键累计值只保留前一次采样用于计算差值。保存时只写入本地的 Book 结构。暂停、关掉键盘喵和盆栽、屏幕休眠时停止计数。
- `Sources/Keys.swift` 管理可选的回车、删除和复制粘贴动作，默认关闭。没有权限时常规敲爪和盆栽照常可用。
- `Sources/Ink.swift`、`Cat.swift`、`Plant.swift`、`Reef.swift` 定义可缩放的画面和每种动作。`TankLayers.swift` 缓存九个摆尾姿势，用独立图层更新每条鱼。菜单和预览共用同一组状态。
- `Sources/Director.swift` 管理穿透浮窗、挂起、休眠、屏幕变化和帧率。`Studio.swift` 是控制面板，`Menus.swift` 处理菜单。关闭面板会释放窗口和预览视图。
- `--verify` 用模拟计数、闲置时长和按键代码跑单元测试、画面测试和 18,000 步鱼群模拟。`--exercise` 短暂显示真实桌面窗口，用临时数据验证开关、整理位置、浇水、投喂、暂停和恢复，在工作目录下的 `.build/garden` 输出窗口和独立图层快照。测试不申请输入监控，不写入实际进度。
- `--bench` 使用临时初始设置，只显示三个浮窗，关闭全屏暂停，配合 `--eco` 测节能模式。使用菜单退出。CPU 和内存受屏幕分辨率、操作速度、窗口遮挡和机器负载影响。
- 关闭应用后可用 `defaults delete local.mochi.garden` 移除本机偏好。这会一并删除所有植物进度和统计。

## 许可

本项目采用 [MIT 许可证](LICENSE)。
