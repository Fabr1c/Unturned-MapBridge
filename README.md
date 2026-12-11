# Map Bridge for Unturned

Map Bridge 基于 [U3-SDK 3.26.3.16](https://github.com/SmartlyDressedGames/U3-SDK/tree/c8f74c43e229e0510f246b17c0650c050ae0d203)，在 Unity 6000.6.12f1 的 Play Mode 中运行原生地图编辑器。工程从本机 Steam 安装读取 Unturned 的核心资源，并通过 U3-SDK 的保存流程写入 Unturned 地图目录。

## 在 Windows 编辑地图

1. 安装 [Unity Hub](https://unity.com/download) 和 Unity 6000.6.12f1，启动 Steam，并确保已安装 [Unturned](https://store.steampowered.com/app/304930/Unturned/)。
2. 在本仓库根目录运行以下命令，将完整地图目录复制到 SDK 的 `Builds/Shared/Maps`，并在 Steam 游戏的 `Maps` 下创建指向工作副本的目录联接。将路径替换成你的地图和游戏安装目录。

   ```powershell
   .\Mount-MapBridgeMap.ps1 -SourceMap 'G:\Maps\SourceMap' `
       -GameDirectory 'D:\SteamLibrary\steamapps\common\Unturned' `
       -MapName 'MapBridge-SourceMap'
   ```

3. 在 Unity 打开 `Assets/GameStartup.unity` 并进入 Play Mode。通过 **Workshop > Editor** 选择 `MapBridge-SourceMap`，编辑后按 Esc，在地图编辑器的暂停菜单保存。也可以在 **Window > Unturned > Editor Settings** 设置 **Auto Load Level** 和 **Auto Load Mode > Editor**。
4. 结束 Unity 的 Play Mode，然后在 Steam 原版 Unturned 的 **Workshop > Editor** 打开同名地图。两端访问同一份工作副本，每次只在一端打开地图，避免另一端把内存里的旧状态存回磁盘。

目录联接保留原始源地图。再次挂载同名工作副本会继续使用已保存的地图。制作供原版 Unturned 读取的新 AssetBundle 时，使用游戏的 Unity 2022.3.62f3 工具链。

## 许可

本项目是面向 PC 的非商业 U3-SDK 修改版，按 [U3 SDK License Agreement](LICENSE.txt) 分发，并保留 [第三方声明](THIRDPARTYNOTICES.txt)。Unturned 名称仅用于识别本项目依据的游戏，不用于商标用途。本项目与 Smartly Dressed Games 无隶属关系，亦未获其背书。

## Resources

- [Frequently Asked Questions](https://docs.smartlydressedgames.com/en/stable/u3-sdk/faq.html)
- [Source Code Demo: Adding a Heat-Seeking Missile on YouTube](https://youtu.be/CqJnkcWfmEY)
- [Unturned's Modding Documentation](https://docs.smartlydressedgames.com/en/stable/)
