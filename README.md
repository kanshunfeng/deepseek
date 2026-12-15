# 语音播放（voice_player）

Flutter 单工程，同时支持 Android 和 iOS。

## 功能（就这些）

- 打开 App 自动把**应用内播放音量设为 50%**，并从头播放内置音频
- 屏幕中间一个大圆形按钮：播放中显示「暂停」，点一下暂停；再点显示「播放」，继续播放
- 播完后按钮变回播放键，点一下从头重播
- 音频已内嵌进安装包，离线可用，不依赖第三方插件

## 音频文件

源文件：`../voice-changer-2026-12-15-03-26.mp3`（约 1.4 秒）

- Android：`android/app/src/main/res/raw/voice.mp3`（对应 `R.raw.voice`）
- iOS：`ios/Runner/voice.mp3`（已加入 Runner target 的 Resources，打包进 Bundle，代码里按 `voice.mp3` 加载）

想换音频：把同名文件覆盖到上面两个位置即可。

## 实现

- Dart UI：`lib/main.dart`
- 原生通道名：`voice_player/audio`
  - 方法：`play`（从头以 0.5 音量播放）、`pause`、`resume`
  - 原生回调：`onCompleted`（播完通知 UI）
- Android：`android/app/src/main/kotlin/com/example/voice_player/MainActivity.kt`，用 `MediaPlayer` + `setVolume(0.5f, 0.5f)`
- iOS：`ios/Runner/AppDelegate.swift`，用 `AVAudioPlayer` + `volume = 0.5` + `AVAudioSession.playback`（静音键打开也能出声）

## 构建

### Android（Windows 本机已验证）

```powershell
flutter build apk --release
# 产物：build\app\outputs\flutter-apk\app-release.apk
```

注意：工程在中文路径下，Flutter/Gradle 的工具链对非 ASCII 路径有兼容问题，项目里已经加了
`android.overridePathCheck=true`，但 Dart AOT 编译仍会因中文路径失败。构建时请用 ASCII 路径的目录联接：

```powershell
New-Item -ItemType Junction -Path D:\voice_player_build -Target D:\thespike皮肤修改器\voice_player
Set-Location D:\voice_player_build
flutter build apk --release
```

### iOS（需要 macOS + Xcode，Windows 上无法编译/验证）

```bash
cd voice_player
flutter pub get
flutter build ios --release
# 用 Xcode 打开 ios/Runner.xcworkspace 配置签名后 Archive，或用 flutter build ipa
```

## 测试

```powershell
flutter test                                  # 2 个 widget 测试：自动播放、暂停/继续、播完重播
# 注意：flutter analyze 在中文路径下会崩，用下面的方式代替
& 'C:\Users\Administrator\flutter\flutter\bin\cache\dart-sdk\bin\dart.exe' analyze lib test
```
