// Lyla's ears: listens to the microphone and writes what it hears, with Parakeet on this Mac.
// Commands come in on stdin, one a line: start, stop (use what was said), cancel.
// Answers go out on stdout, one JSON object a line: ready, level, words (so far), done, error.
// `ears --file speech.wav` plays a file in place of the microphone, for tests.
import AVFoundation
import FluidAudio
import Foundation

let rate = 16_000
/// Speech is over when the words have not changed for this long.
let pause = 2.2
/// With nothing said for this long, the microphone turns off.
let patience = 20.0

let out = NSLock()
func say(_ kind: String, text: String = "", level: Float = 0) {
    let line: [String: Any] = ["kind": kind, "text": text, "level": Double(level)]
    guard var data = try? JSONSerialization.data(withJSONObject: line) else { return }
    data.append(10)
    out.withLock { FileHandle.standardOutput.write(data) }
}

/// What the microphone has picked up since it was turned on.
final class Tape: @unchecked Sendable {
    private let lock = NSLock()
    private var samples: [Float] = []
    func clear() { lock.withLock { samples = [] } }
    func add(_ more: [Float]) {
        lock.withLock { samples += more }
        let power = more.reduce(0) { $0 + $1 * $1 } / Float(max(more.count, 1))
        // -55 dB is a quiet room and -15 dB is a close voice.
        say("level", level: min(max((10 * log10(power + 1e-9) + 55) / 40, 0), 1))
    }
    var all: [Float] { lock.withLock { samples } }
}

struct Problem: LocalizedError {
    let errorDescription: String?
    init(_ text: String) { errorDescription = text }
}

actor Ears {
    private let file: URL?
    private let tape = Tape()
    private var asr: AsrManager?
    private var engine: AVAudioEngine?
    private var player: Task<Void, Never>?
    /// Goes up with every start, stop and cancel, so a round that was overtaken says nothing more.
    private var round = 0

    init(file: URL?) { self.file = file }

    func load() async throws {
        let asr = AsrManager(config: .default)
        try await asr.loadModels(try await AsrModels.downloadAndLoad(version: .ultra))
        self.asr = asr
    }

    func start() async {
        close()
        round += 1
        let mine = round
        do {
            try await open()
            guard mine == round else { return }
            await listen(mine)
        } catch {
            close()
            if mine == round { say("error", text: error.localizedDescription) }
        }
    }

    func stop() async {
        guard engine != nil || player != nil else { return }
        round += 1
        await finish(round)
    }

    func cancel() {
        round += 1
        close()
    }

    private func listen(_ mine: Int) async {
        var words = ""
        var changed = Date()
        while mine == round {
            try? await Task.sleep(for: .milliseconds(250))
            guard mine == round, let heard = try? await read(), mine == round else { continue }
            if heard != words {
                words = heard
                changed = Date()
                say("words", text: words)
            }
            if Date().timeIntervalSince(changed) > (words.isEmpty ? patience : pause) { return await finish(mine) }
        }
    }

    private func finish(_ mine: Int) async {
        close()
        do {
            let words = try await read()
            if mine == round { say("done", text: words) }
        } catch {
            if mine == round { say("error", text: error.localizedDescription) }
        }
    }

    private func read() async throws -> String {
        guard let asr else { throw Problem("Parakeet is still loading.") }
        var samples = tape.all
        guard samples.count > rate / 4 else { return "" }
        // Parakeet wants at least a second.
        if samples.count < rate * 3 / 2 { samples += [Float](repeating: 0, count: rate * 3 / 2 - samples.count) }
        var state = TdtDecoderState.make()
        return try await asr.transcribe(samples, decoderState: &state).text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func open() async throws {
        tape.clear()
        let tape = tape
        let converter = AudioConverter()
        if let file {
            let samples = try converter.resampleAudioFile(file) + [Float](repeating: 0, count: rate * 10)
            player = Task {
                var at = 0
                while at < samples.count, !Task.isCancelled {
                    tape.add(Array(samples[at..<min(at + rate / 20, samples.count)]))
                    at += rate / 20
                    try? await Task.sleep(for: .milliseconds(50))
                }
            }
            return
        }
        guard await AVCaptureDevice.requestAccess(for: .audio) else {
            throw Problem("I cannot hear you. Allow Lyla in System Settings, under Privacy & Security, Microphone.")
        }
        let engine = AVAudioEngine()
        let format = engine.inputNode.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else { throw Problem("I found no microphone.") }
        engine.inputNode.installTap(onBus: 0, bufferSize: AVAudioFrameCount(format.sampleRate / 20), format: format) { buffer, _ in
            if let samples = try? converter.resampleBuffer(buffer) { tape.add(samples) }
        }
        try engine.start()
        self.engine = engine
    }

    private func close() {
        engine?.inputNode.removeTap(onBus: 0)
        engine?.stop()
        engine = nil
        player?.cancel()
        player = nil
    }
}

let args = CommandLine.arguments
let ears = Ears(file: args.count == 3 && args[1] == "--file" ? URL(fileURLWithPath: args[2]) : nil)
do {
    try await ears.load()
    say("ready")
} catch {
    say("error", text: "Parakeet did not load: \(error.localizedDescription)")
    exit(1)
}
// Lyla closes the pipe when she quits, and then this ends too.
let commands = AsyncStream<String> { stream in
    Thread.detachNewThread {
        while let line = readLine() { stream.yield(line) }
        stream.finish()
    }
}
for await command in commands {
    switch command {
    case "start": Task { await ears.start() }
    case "stop": await ears.stop()
    case "cancel": await ears.cancel()
    default: break
    }
}
