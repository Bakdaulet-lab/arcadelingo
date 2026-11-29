import Flutter
import CoreMotion
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    GeneratedPluginRegistrant.register(with: self)
    if let controller = window?.rootViewController as? FlutterViewController {
      let channel = FlutterMethodChannel(
        name: "arcadelingo/daily_word_share", binaryMessenger: controller.binaryMessenger
      )
      let tilt = FlutterEventChannel(name: "arcadelingo/phone_tilt", binaryMessenger: controller.binaryMessenger)
      tilt.setStreamHandler(PhoneTilt(controller: controller))
      channel.setMethodCallHandler { [weak controller] call, result in
        guard call.method == "shareText" else {
          result(FlutterMethodNotImplemented)
          return
        }
        guard let grid = call.arguments as? String, !grid.isEmpty,
              let controller = controller, controller.viewIfLoaded?.window != nil else {
          result(false)
          return
        }
        var presenter: UIViewController = controller
        while let presented = presenter.presentedViewController {
          presenter = presented
        }
        guard !presenter.isBeingDismissed, !presenter.isBeingPresented else {
          result(false)
          return
        }
        let sheet = UIActivityViewController(activityItems: [grid], applicationActivities: nil)
        if let popover = sheet.popoverPresentationController {
          let view = presenter.view!
          popover.sourceView = view
          popover.sourceRect = CGRect(x: view.bounds.midX, y: view.bounds.midY, width: 1, height: 1)
          popover.permittedArrowDirections = []
        }
        presenter.present(sheet, animated: true) { result(true) }
      }
    }
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }
}

private final class PhoneTilt: NSObject, FlutterStreamHandler {
  private weak var controller: UIViewController?
  private let motion = CMMotionManager()

  init(controller: UIViewController) {
    self.controller = controller
  }

  deinit {
    stopUpdates()
  }

  func onListen(withArguments arguments: Any?, eventSink events: @escaping FlutterEventSink) -> FlutterError? {
    if motion.isDeviceMotionAvailable {
      motion.deviceMotionUpdateInterval = 1.0 / 30
      motion.startDeviceMotionUpdates(to: .main) { [weak self] sample, error in
        self?.send(sample?.gravity, error: error, to: events)
      }
    } else if motion.isAccelerometerAvailable {
      motion.accelerometerUpdateInterval = 1.0 / 30
      motion.startAccelerometerUpdates(to: .main) { [weak self] sample, error in
        self?.send(sample?.acceleration, error: error, to: events)
      }
    }
    return nil
  }

  private func send(_ gravity: CMAcceleration?, error: Error?, to sink: FlutterEventSink) {
    guard let gravity = gravity else {
      if let error = error { sink(FlutterError(code: "tilt", message: error.localizedDescription, details: nil)) }
      return
    }
    let orientation: UIInterfaceOrientation
    if #available(iOS 13.0, *) {
      orientation = controller?.viewIfLoaded?.window?.windowScene?.interfaceOrientation ?? .portrait
    } else {
      orientation = UIApplication.shared.statusBarOrientation
    }
    switch orientation {
    case .landscapeLeft: sink(gravity.y)
    case .landscapeRight: sink(-gravity.y)
    case .portraitUpsideDown: sink(-gravity.x)
    default: sink(gravity.x)
    }
  }

  func onCancel(withArguments arguments: Any?) -> FlutterError? {
    stopUpdates()
    return nil
  }

  private func stopUpdates() {
    motion.stopDeviceMotionUpdates()
    motion.stopAccelerometerUpdates()
  }
}
