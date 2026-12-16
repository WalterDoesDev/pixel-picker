import Foundation

struct ProcessResult: Sendable {
    var status: Int32
    var output: String
    var errorOutput: String
    var timedOut: Bool
}

/// Lets the cancel and timeout paths stop a running process safely from any thread.
private final class RunningProcess: @unchecked Sendable {
    private let lock = NSLock()
    private let process: Process
    private var didTimeOut = false

    init(_ process: Process) {
        self.process = process
    }

    func stop(timedOut: Bool = false) {
        lock.lock()
        defer { lock.unlock() }
        if timedOut { didTimeOut = true }
        if process.isRunning { process.terminate() }
    }

    var timedOut: Bool {
        lock.lock()
        defer { lock.unlock() }
        return didTimeOut
    }
}

enum ProcessRunner {
    /// Runs a program in a new, empty folder and returns what it printed.
    /// Output goes to temporary files, so a large answer can't fill a pipe and stall.
    static func run(
        _ executable: URL,
        arguments: [String],
        environment: [String: String]? = nil,
        input: String? = nil,
        timeout: Duration
    ) async throws -> ProcessResult {
        let fileManager = FileManager.default
        let base = fileManager.temporaryDirectory
            .appending(path: "PixelPicker-\(UUID().uuidString)", directoryHint: .isDirectory)
        let ioFolder = base.appending(path: "io", directoryHint: .isDirectory)
        let emptyFolder = base.appending(path: "work", directoryHint: .isDirectory)
        try fileManager.createDirectory(at: ioFolder, withIntermediateDirectories: true)
        try fileManager.createDirectory(at: emptyFolder, withIntermediateDirectories: true)
        defer { try? fileManager.removeItem(at: base) }

        let outURL = ioFolder.appending(path: "stdout")
        let errURL = ioFolder.appending(path: "stderr")
        fileManager.createFile(atPath: outURL.path, contents: nil)
        fileManager.createFile(atPath: errURL.path, contents: nil)
        let outHandle = try FileHandle(forWritingTo: outURL)
        let errHandle = try FileHandle(forWritingTo: errURL)
        var inHandle: FileHandle?
        defer {
            try? outHandle.close()
            try? errHandle.close()
            try? inHandle?.close()
        }

        let process = Process()
        process.executableURL = executable
        process.arguments = arguments
        if let environment { process.environment = environment }
        process.currentDirectoryURL = emptyFolder
        process.standardOutput = outHandle
        process.standardError = errHandle
        if let input {
            let inURL = ioFolder.appending(path: "stdin")
            try Data(input.utf8).write(to: inURL)
            let handle = try FileHandle(forReadingFrom: inURL)
            inHandle = handle
            process.standardInput = handle
        } else {
            process.standardInput = FileHandle.nullDevice
        }

        let running = RunningProcess(process)
        let timer = Task {
            try? await Task.sleep(for: timeout)
            if !Task.isCancelled { running.stop(timedOut: true) }
        }
        defer { timer.cancel() }

        let status: Int32 = try await withTaskCancellationHandler {
            try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Int32, any Error>) in
                process.terminationHandler = { finished in
                    continuation.resume(returning: finished.terminationStatus)
                }
                do {
                    try process.run()
                } catch {
                    process.terminationHandler = nil
                    continuation.resume(throwing: error)
                }
            }
        } onCancel: {
            running.stop()
        }

        try Task.checkCancellation()

        return ProcessResult(
            status: status,
            output: (try? String(contentsOf: outURL, encoding: .utf8)) ?? "",
            errorOutput: (try? String(contentsOf: errURL, encoding: .utf8)) ?? "",
            timedOut: running.timedOut
        )
    }
}
