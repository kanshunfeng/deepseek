import AVFoundation
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private static let channelName = "voice_player/audio"
  /// 播放音量 50%
  private static let playbackVolume: Float = 0.5

  private var audioPlayer: AVAudioPlayer?
  private var audioChannel: FlutterMethodChannel?

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: AppDelegate.channelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )
    audioChannel = channel
    channel.setMethodCallHandler { [weak self] call, result in
      guard let self = self else {
        result(nil)
        return
      }
      switch call.method {
      case "play":
        do {
          try self.startFromBeginning()
          result(nil)
        } catch {
          result(FlutterError(code: "PLAY_FAILED", message: error.localizedDescription, details: nil))
        }
      case "pause":
        self.audioPlayer?.pause()
        result(nil)
      case "resume":
        if let player = self.audioPlayer {
          if player.play() {
            result(nil)
          } else {
            result(FlutterError(code: "RESUME_FAILED", message: "恢复播放失败", details: nil))
          }
        } else {
          do {
            try self.startFromBeginning()
            result(nil)
          } catch {
            result(FlutterError(code: "RESUME_FAILED", message: error.localizedDescription, details: nil))
          }
        }
      default:
        result(FlutterMethodNotImplemented)
      }
    }
  }

  /// 从头开始播放：配置播放音频会话，加载内置 voice.mp3，音量设为 50%。
  private func startFromBeginning() throws {
    let session = AVAudioSession.sharedInstance()
    try session.setCategory(.playback, mode: .default, options: [])
    try session.setActive(true)

    guard let url = Bundle.main.url(forResource: "voice", withExtension: "mp3") else {
      throw NSError(
        domain: "voice_player",
        code: 1,
        userInfo: [NSLocalizedDescriptionKey: "找不到内置音频 voice.mp3"]
      )
    }

    let player = try AVAudioPlayer(contentsOf: url)
    player.volume = AppDelegate.playbackVolume
    player.delegate = self
    player.prepareToPlay()
    guard player.play() else {
      throw NSError(
        domain: "voice_player",
        code: 2,
        userInfo: [NSLocalizedDescriptionKey: "无法播放音频"]
      )
    }
    audioPlayer = player
  }
}

extension AppDelegate: AVAudioPlayerDelegate {
  func audioPlayerDidFinishPlaying(_ player: AVAudioPlayer, successfully flag: Bool) {
    DispatchQueue.main.async { [weak self] in
      self?.audioChannel?.invokeMethod("onCompleted", arguments: nil)
    }
  }
}
