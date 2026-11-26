# 喝了吗

像素风每日饮水记录工具，支持 macOS 菜单栏和 Windows 系统托盘。设置每日目标，通过加减按钮以 100 ml 为单位选择饮水量，点击水杯记录；每天按本地日期重置当日饮水量。记录保存在本机。

## 界面截图

以下为 macOS 应用界面截图，饮水量使用示例数据。Windows 版沿用相同界面素材，尚无 Windows 实机截图。

| 饮水记录 | 每日目标设置 |
| :---: | :---: |
| ![macOS 饮水记录面板](docs/screenshots/macos-home.png) | ![macOS 每日目标设置](docs/screenshots/macos-settings.png) |

## 下载安装

- macOS Apple 芯片，macOS 13 或以上：下载 `installers/喝了吗.dmg`，打开后将应用拖入 Applications。
- Windows 10/11 64 位：下载 `installers/喝了吗-Windows.exe` 并双击运行；从任务栏右下角托盘打开，右键托盘图标退出。该版本自包含 .NET 运行时。

应用未经过 Apple 公证或 Windows 代码签名，系统可能显示安全提示。Windows 版本已交叉编译并验证核心逻辑，尚未在 Windows 实机上验证界面和托盘交互。

## 构建

macOS（需要 Xcode 命令行工具）：

```sh
bash macos/build.sh
```

应用和磁盘映像生成在 `build/macos/`。构建使用临时自签名，不包含 Apple 公证。

Windows（需要 .NET 8 SDK；也可在 macOS 交叉编译）：

```sh
dotnet publish windows/Water.csproj -c Release -r win-x64 --self-contained true -p:PublishSingleFile=true -p:IncludeNativeLibrariesForSelfExtract=true -p:EnableCompressionInSingleFile=true -p:DebugType=None -p:DebugSymbols=false -o build/windows
```

## 验证

```sh
swiftc macos/WaterState.swift macos/Tests.swift -o /tmp/helema-tests && /tmp/helema-tests
dotnet run --project tests/windows/Tests.csproj -c Release
```
