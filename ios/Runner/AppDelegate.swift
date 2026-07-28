import Flutter
import ImageIO
import UIKit
import Vision

@main
@objc class AppDelegate: FlutterAppDelegate, FlutterImplicitEngineDelegate {
  private let ocrChannelName = "com.kardo.kardo_contact_scanner/ocr"

  override func application(
    _ application: UIApplication,
    didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
  ) -> Bool {
    return super.application(application, didFinishLaunchingWithOptions: launchOptions)
  }

  func didInitializeImplicitFlutterEngine(_ engineBridge: FlutterImplicitEngineBridge) {
    GeneratedPluginRegistrant.register(with: engineBridge.pluginRegistry)

    let channel = FlutterMethodChannel(
      name: ocrChannelName,
      binaryMessenger: engineBridge.applicationRegistrar.messenger()
    )

    channel.setMethodCallHandler { [weak self] call, result in
      guard let self else {
        result(
          FlutterError(
            code: "ocr_unavailable",
            message: "OCR bridge is unavailable.",
            details: nil
          )
        )
        return
      }

      guard call.method == "recognizeText" else {
        result(FlutterMethodNotImplemented)
        return
      }

      self.handleRecognizeText(call: call, result: result)
    }
  }

  private func handleRecognizeText(call: FlutterMethodCall, result: @escaping FlutterResult) {
    guard
      let arguments = call.arguments as? [String: Any],
      let imagePath = arguments["imagePath"] as? String,
      !imagePath.isEmpty
    else {
      result(
        FlutterError(
          code: "invalid_args",
          message: "Missing imagePath argument.",
          details: nil
        )
      )
      return
    }

    DispatchQueue.global(qos: .userInitiated).async {
      do {
        let payload = try self.performVisionOCR(imagePath: imagePath)
        DispatchQueue.main.async {
          result(payload)
        }
      } catch let error as OcrBridgeError {
        DispatchQueue.main.async {
          result(error.flutterError)
        }
      } catch {
        DispatchQueue.main.async {
          result(
            FlutterError(
              code: "ocr_failed",
              message: error.localizedDescription,
              details: nil
            )
          )
        }
      }
    }
  }

  private func performVisionOCR(imagePath: String) throws -> [String: Any] {
    guard let image = UIImage(contentsOfFile: imagePath), let cgImage = image.cgImage else {
      throw OcrBridgeError.imageLoadFailed
    }

    let request = VNRecognizeTextRequest()
    request.recognitionLevel = .accurate
    request.usesLanguageCorrection = false

    if #available(iOS 16.0, *) {
      request.automaticallyDetectsLanguage = true
    }

    let handler = VNImageRequestHandler(
      cgImage: cgImage,
      orientation: CGImagePropertyOrientation(image.imageOrientation),
      options: [:]
    )
    try handler.perform([request])

    let lines = (request.results ?? []).flatMap { observation -> [String] in
      guard let candidate = observation.topCandidates(1).first else {
        return []
      }

      return candidate.string
        .split(whereSeparator: \.isNewline)
        .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
        .filter { !$0.isEmpty }
    }

    return [
      "text": lines.joined(separator: "\n"),
      "lineCount": lines.count,
    ]
  }
}

private enum OcrBridgeError: Error {
  case imageLoadFailed

  var flutterError: FlutterError {
    switch self {
    case .imageLoadFailed:
      return FlutterError(
        code: "image_load_failed",
        message: "Could not load the selected image for OCR.",
        details: nil
      )
    }
  }
}

private extension CGImagePropertyOrientation {
  init(_ orientation: UIImage.Orientation) {
    switch orientation {
    case .up:
      self = .up
    case .down:
      self = .down
    case .left:
      self = .left
    case .right:
      self = .right
    case .upMirrored:
      self = .upMirrored
    case .downMirrored:
      self = .downMirrored
    case .leftMirrored:
      self = .leftMirrored
    case .rightMirrored:
      self = .rightMirrored
    @unknown default:
      self = .up
    }
  }
}
