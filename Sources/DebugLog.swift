import Foundation

enum DebugLog {
    static let path = "/tmp/desktop-translator.log"
    static let enabled = false  // Set to true to enable logging

    private static let formatter: DateFormatter = {
        let f = DateFormatter()
        f.dateFormat = "HH:mm:ss.SSS"
        return f
    }()
    private static let queue = DispatchQueue(label: "debug.log")

    static func log(_ msg: String) {
        guard enabled else { return }
        let line = "[\(formatter.string(from: Date()))] \(msg)\n"
        queue.async {
            if let data = line.data(using: .utf8) {
                if FileManager.default.fileExists(atPath: path) {
                    if let handle = FileHandle(forWritingAtPath: path) {
                        handle.seekToEndOfFile()
                        handle.write(data)
                        try? handle.close()
                    }
                } else {
                    FileManager.default.createFile(atPath: path, contents: data)
                }
            }
        }
    }
}
