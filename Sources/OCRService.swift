import AppKit
import Vision

class OCRService {
    static let shared = OCRService()

    func captureAndOCR(completion: @escaping (String?) -> Void) {
        DebugLog.log("Starting screenshot capture...")

        let task = Process()
        task.executableURL = URL(fileURLWithPath: "/usr/sbin/screencapture")
        task.arguments = ["-i", "-s", "/tmp/ocr_screenshot.png"]

        let pipe = Pipe()
        task.standardError = pipe

        do {
            try task.run()
            task.waitUntilExit()

            if task.terminationStatus == 0 {
                DispatchQueue.global().async { [weak self] in
                    self?.recognizeText(from: "/tmp/ocr_screenshot.png", completion: completion)
                }
            } else {
                DebugLog.log("Screenshot cancelled by user")
                completion(nil)
            }
        } catch {
            DebugLog.log("Screenshot error: \(error)")
            completion(nil)
        }
    }

    private func recognizeText(from imagePath: String, completion: @escaping (String?) -> Void) {
        guard let image = NSImage(contentsOfFile: imagePath) else {
            DebugLog.log("Failed to load screenshot image")
            completion(nil)
            return
        }

        guard let cgImage = image.cgImage(forProposedRect: nil, context: nil, hints: nil) else {
            DebugLog.log("Failed to convert to CGImage")
            completion(nil)
            return
        }

        let request = VNRecognizeTextRequest()
        request.recognitionLanguages = ["en"]
        request.usesLanguageCorrection = true

        let handler = VNImageRequestHandler(cgImage: cgImage, options: [:])

        do {
            try handler.perform([request])

            var fullText = ""
            if let results = request.results as [VNRecognizedTextObservation]? {
                fullText = results
                    .compactMap { $0.topCandidates(1).first?.string }
                    .joined(separator: "\n")
            }

            DebugLog.log("OCR extracted \(fullText.count) characters")
            completion(fullText.isEmpty ? nil : fullText)
        } catch {
            DebugLog.log("OCR error: \(error)")
            completion(nil)
        }
    }
}
