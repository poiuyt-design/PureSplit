# PureSplit (iOS 17.1 / arm64e / roothide Dopamine)

纯画面无按钮的全局分屏小窗越狱插件工程（基于 `roothide/theos` + `SpringBoard` / `FBScene` / `UIScenePresentationManager`）。

## 窗口手势设计（零可见按钮）
- **左上角点击**：关闭小窗并结束应用进程
- **顶部中间点击**：最大化还原为正常全屏打开
- **右上角长按**：拖动窗口移动位置
- **左下角点击**：切换窗口为横屏比例
- **底部中间点击**：最小化为该软件本身的圆形/圆角图标（可拖动，点击图标恢复窗口）
- **右下角长按**：等比例调整窗口大小

## 编译方式
由于需要 macOS Xcode 工具链（`arm64e` ABI）与 `roothide/theos`：
1. **推荐（无需 Mac）**：将本项目上传到 GitHub 私有/公开仓库，进入 **Actions -> Build PureSplit -> Run workflow**，即可自动下载编译好的 `iphoneos-arm64e` `.deb` 安装包，用 Sileo / Zebra 安装即可。
2. **本地 macOS 编译**：安装 `roothide/theos` 与 `iPhoneOS16.5.sdk` 后执行：
   ```bash
   make package FINALPACKAGE=1 THEOS_PACKAGE_SCHEME=roothide
   ```
