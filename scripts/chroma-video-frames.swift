// Chroma evidence: extract labelled, adaptively sampled frames from official website clips.
//
// Usage: swift scripts/chroma-video-frames.swift <archive_dir> <frames_out_dir>
//
// This tool only reads the MP4 files in <archive_dir> (never modifies them) and writes:
//   <frames_out_dir>/<clip>/frame-t<seconds>s.jpg   selected frames
//   <frames_out_dir>/manifest.json                   clip metadata, frame timestamps and transitions
//
// Sampling is adaptive: a coarse grid covers static content, while short 0.2 s steps are added
// around visually detected state changes (frame-to-frame difference) and at the start/end of each
// clip where menus open or close. Decoding uses AVAssetReader sequentially so every clip is read
// from start to end instead of seeking (AVAssetImageGenerator seeking failed on several clips).
//
// The clips are official chroma.pw homepage demonstrations, not on-device recordings.

import Foundation
import AVFoundation
import AppKit
import CoreImage

func fail(_ message: String) -> Never {
    fputs(message + "\n", stderr)
    exit(2)
}

let args = CommandLine.arguments
guard args.count == 3 else { fail("usage: swift scripts/chroma-video-frames.swift <archive_dir> <frames_out_dir>") }
let archiveURL = URL(fileURLWithPath: args[1], isDirectory: true)
let outURL = URL(fileURLWithPath: args[2], isDirectory: true)
guard FileManager.default.fileExists(atPath: archiveURL.path) else { fail("archive not found: \(archiveURL.path)") }
try? FileManager.default.createDirectory(at: outURL, withIntermediateDirectories: true)

let clipURLs = try FileManager.default.contentsOfDirectory(at: archiveURL, includingPropertiesForKeys: nil)
    .filter { $0.pathExtension.lowercased() == "mp4" }
    .sorted { $0.lastPathComponent < $1.lastPathComponent }
guard !clipURLs.isEmpty else { fail("no MP4 clips in \(archiveURL.path)") }

let ciContext = CIContext(options: nil)
let sigW = 24, sigH = 24

/// Draw a small grey thumbnail to compare consecutive frames cheaply.
func signature(_ image: CIImage) -> [UInt8]? {
    let extent = image.extent
    guard extent.width > 0, extent.height > 0 else { return nil }
    let scaled = image.transformed(by: CGAffineTransform(scaleX: CGFloat(sigW) / extent.width,
                                                         y: CGFloat(sigH) / extent.height))
    let rect = CGRect(x: 0, y: 0, width: sigW, height: sigH)
    guard let cg = ciContext.createCGImage(scaled, from: CGRect(x: scaled.extent.minX, y: scaled.extent.minY,
                                                                 width: scaled.extent.width, height: scaled.extent.height)) else { return nil }
    var rgba = [UInt8](repeating: 0, count: sigW * sigH * 4)
    guard let ctx = CGContext(data: &rgba, width: sigW, height: sigH, bitsPerComponent: 8, bytesPerRow: sigW * 4,
                              space: CGColorSpaceCreateDeviceRGB(),
                              bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
    ctx.interpolationQuality = .low
    ctx.draw(cg, in: rect)
    var grey = [UInt8](repeating: 0, count: sigW * sigH)
    for i in 0..<(sigW * sigH) {
        grey[i] = UInt8((Int(rgba[i * 4]) + Int(rgba[i * 4 + 1]) + Int(rgba[i * 4 + 2])) / 3)
    }
    return grey
}

func meanAbsDiff(_ a: [UInt8], _ b: [UInt8]) -> Double {
    guard a.count == b.count, !a.isEmpty else { return 0 }
    var total = 0
    for i in 0..<a.count { total += abs(Int(a[i]) - Int(b[i])) }
    return Double(total) / Double(a.count)
}

/// Orient with the track transform and move the origin to zero.
func displayImage(_ pixelBuffer: CVPixelBuffer, _ transform: CGAffineTransform) -> CIImage {
    var ci = CIImage(cvPixelBuffer: pixelBuffer).transformed(by: transform)
    let e = ci.extent
    ci = ci.transformed(by: CGAffineTransform(translationX: -e.minX, y: -e.minY))
    return ci
}

/// Write a JPEG in display orientation, limited to 720x1566 via NSBitmapImageRep drawing.
func jpegData(_ image: CIImage) -> Data? {
    let e = image.extent
    guard e.width > 0, e.height > 0 else { return nil }
    guard let cg = ciContext.createCGImage(image, from: e) else { return nil }
    let scale = min(1.0, 720.0 / Double(cg.width), 1566.0 / Double(cg.height))
    let w = Int((Double(cg.width) * scale).rounded())
    let h = Int((Double(cg.height) * scale).rounded())
    let rep = NSBitmapImageRep(bitmapDataPlanes: nil, pixelsWide: w, pixelsHigh: h, bitsPerSample: 8,
                               samplesPerPixel: 4, hasAlpha: true, isPlanar: false,
                               colorSpaceName: .deviceRGB, bytesPerRow: 0, bitsPerPixel: 0)!
    rep.size = NSSize(width: w, height: h)
    NSGraphicsContext.saveGraphicsState()
    NSGraphicsContext.current = NSGraphicsContext(bitmapImageRep: rep)
    NSImage(cgImage: cg, size: NSSize(width: cg.width, height: cg.height)).draw(in: NSRect(x: 0, y: 0, width: w, height: h))
    NSGraphicsContext.restoreGraphicsState()
    return rep.representation(using: .jpeg, properties: [.compressionFactor: 0.86])
}

func readerFor(_ asset: AVURLAsset, _ track: AVAssetTrack) throws -> (AVAssetReader, AVAssetReaderTrackOutput) {
    let reader = try AVAssetReader(asset: asset)
    let settings: [String: Any] = [kCVPixelBufferPixelFormatTypeKey as String: kCVPixelFormatType_32BGRA]
    let output = AVAssetReaderTrackOutput(track: track, outputSettings: settings)
    output.alwaysCopiesSampleData = false
    guard reader.canAdd(output) else { throw NSError(domain: "ChromaFrames", code: 1,
                                                     userInfo: [NSLocalizedDescriptionKey: "cannot add reader output"]) }
    reader.add(output)
    reader.startReading()
    return (reader, output)
}

struct ClipResult {
    let clip: String
    let duration: Double
    let width: Int
    let height: Int
    let fps: Double
    let audioTracks: Int
    let baseInterval: Double
    let transitions: [Double]
    let meanDiff: Double
    let frames: [[String: Any]]
    let decodeFailures: [Double]
    let readerStatus: String
    let readerError: String?
}

var results: [ClipResult] = []

for url in clipURLs {
    let name = url.lastPathComponent
    let stem = (name as NSString).deletingPathExtension
    let asset = AVURLAsset(url: url)
    let duration = CMTimeGetSeconds(asset.duration)
    guard duration.isFinite, duration > 0, let track = asset.tracks(withMediaType: .video).first else {
        fputs("skip \(name): no video track\n", stderr)
        continue
    }
    let transformedSize = track.naturalSize.applying(track.preferredTransform)
    let width = Int(abs(transformedSize.width).rounded())
    let height = Int(abs(transformedSize.height).rounded())
    let fps = Double(track.nominalFrameRate)
    let audioTracks = asset.tracks(withMediaType: .audio).count
    let transform = track.preferredTransform
    let dir = outURL.appendingPathComponent(stem, isDirectory: true)
    if FileManager.default.fileExists(atPath: dir.path) {
        try? FileManager.default.removeItem(at: dir)
    }
    try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)

    // Pass 1: read every frame sequentially; find state changes from small grey differences.
    var transitions: [Double] = []
    var sparseDiffs: [(Double, Double)] = []
    var previousSignature: [UInt8]?
    var frameTimes: [Double] = []
    var lastChange = -10.0
    var readerError: String?
    var readerStatus = "completed"
    do {
        let (reader, output) = try readerFor(asset, track)
        while reader.status == .reading {
            guard let sample = output.copyNextSampleBuffer() else { break }
            let t = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sample))
            guard t.isFinite, let pixelBuffer = CMSampleBufferGetImageBuffer(sample) else { continue }
            autoreleasepool {
                let image = displayImage(pixelBuffer, transform)
                if let sig = signature(image) {
                    if let prev = previousSignature {
                        let diff = meanAbsDiff(sig, prev)
                        frameTimes.append(t)
                        if diff >= 9.0 && t - lastChange >= 0.8 {
                            transitions.append((t * 1000).rounded() / 1000)
                            lastChange = t
                        }
                        if frameTimes.count % 3 == 0 { sparseDiffs.append((t, diff)) }
                    } else {
                        frameTimes.append(t)
                    }
                    previousSignature = sig
                }
            }
        }
        if reader.status == .failed {
            readerStatus = "failed"
            readerError = reader.error?.localizedDescription
        }
    } catch {
        readerStatus = "failed"
        readerError = error.localizedDescription
    }

    let meanDiff = sparseDiffs.isEmpty ? 0 : sparseDiffs.map { $0.1 }.reduce(0, +) / Double(sparseDiffs.count)
    // Wider steps for calm clips, closer steps for clips with many changes.
    let baseInterval: Double
    if meanDiff < 1.0 {
        baseInterval = min(2.5, max(1.5, duration / 5.0))
    } else if meanDiff < 3.0 {
        baseInterval = min(1.5, max(1.0, duration / 7.0))
    } else {
        baseInterval = min(1.0, max(0.7, duration / 9.0))
    }

    // Choose target times: coarse grid + short 0.2 s steps around state changes and clip ends.
    let lastSafe = max(0.0, duration - 0.08)
    var kmillis = Set<Int>()
    func add(_ t: Double) {
        let clamped = min(max(0.0, t), lastSafe)
        kmillis.insert(Int((clamped * 1000).rounded()))
    }
    var grid = min(0.15, lastSafe)
    while grid < lastSafe {
        add(grid)
        grid += baseInterval
    }
    add(lastSafe)
    for edge in [0.1, 0.3, 0.5] {
        add(edge)
        add(duration - edge)
    }
    for change in transitions {
        add(change)
        for offset in [-0.4, -0.2, 0.2, 0.4] { add(change + offset) }
    }
    let targets = kmillis.sorted().map { Double($0) / 1000.0 }

    // Pass 2: extract the frame at each target time into JPEG files. Each frame is written at
    // once; no pixel buffer or CIImage is kept between loop iterations (buffers are recycled).
    // The host video decoder sometimes stops early with "Cannot Decode"; a fresh reader is
    // retried for the remaining targets and any target left unread is recorded as a failure.
    var frames: [[String: Any]] = []
    var writtenTimes = Set<Int>()
    var remaining = targets
    var attempts = 0
    while !remaining.isEmpty && attempts < 4 {
        attempts += 1
        var pendingIndex = 0
        do {
            let (reader, output) = try readerFor(asset, track)
            while reader.status == .reading {
                guard let sample = output.copyNextSampleBuffer() else { break }
                let t = CMTimeGetSeconds(CMSampleBufferGetPresentationTimeStamp(sample))
                guard t.isFinite, let pixelBuffer = CMSampleBufferGetImageBuffer(sample) else { continue }
                var wroteThisFrame = false
                while pendingIndex < remaining.count && remaining[pendingIndex] <= t {
                    if !wroteThisFrame {
                        autoreleasepool {
                            let key = Int((t * 1000).rounded())
                            if writtenTimes.insert(key).inserted {
                                let image = displayImage(pixelBuffer, transform)
                                if let data = jpegData(image) {
                                    let ts = String(format: "%06.3f", t)
                                    let file = "\(stem)/frame-t\(ts)s.jpg"
                                    if (try? data.write(to: dir.appendingPathComponent("frame-t\(ts)s.jpg"))) != nil {
                                        frames.append(["timestamp_s": (t * 1000).rounded() / 1000, "file": file])
                                    }
                                }
                            }
                        }
                        wroteThisFrame = true
                    }
                    pendingIndex += 1
                }
                if pendingIndex >= remaining.count { break }
            }
            if reader.status == .failed {
                if readerError == nil { readerError = reader.error?.localizedDescription }
                readerStatus = "failed"
            }
        } catch {
            if readerError == nil { readerError = error.localizedDescription }
            readerStatus = "failed"
        }
        remaining = Array(remaining.dropFirst(pendingIndex))
        if pendingIndex > 0 && remaining.isEmpty { break }
        if readerStatus != "failed" { break }
        usleep(150_000)
    }
    let missingTargets = remaining
    frames.sort { ($0["timestamp_s"] as? Double ?? 0) < ($1["timestamp_s"] as? Double ?? 0) }

    results.append(ClipResult(clip: name, duration: duration, width: width, height: height, fps: fps,
                              audioTracks: audioTracks, baseInterval: baseInterval,
                              transitions: transitions, meanDiff: meanDiff, frames: frames,
                              decodeFailures: missingTargets.map { ($0 * 1000).rounded() / 1000 },
                              readerStatus: readerStatus, readerError: readerError))
    let coverage = frames.last.flatMap { $0["timestamp_s"] as? Double } ?? 0
    print(String(format: "%@: %d frames, %d transitions, base %.2fs, coverage %.2f/%.2fs, meanDiff %.2f",
                 name, frames.count, transitions.count, baseInterval, coverage, duration, meanDiff))
}

var clips: [[String: Any]] = []
for r in results {
    var entry: [String: Any] = [
        "clip": r.clip, "duration_s": (r.duration * 1000).rounded() / 1000,
        "width": r.width, "height": r.height, "fps": (r.fps * 100).rounded() / 100,
        "audio_tracks": r.audioTracks, "base_interval_s": (r.baseInterval * 1000).rounded() / 1000,
        "transitions_detected": r.transitions, "mean_frame_diff": (r.meanDiff * 100).rounded() / 100,
        "frames": r.frames, "decode_failures": r.decodeFailures,
        "sampling": "adaptive: coarse grid (base_interval_s) + 0.2 s steps around detected state changes and clip ends; sequential AVAssetReader decode",
        "reader_status": r.readerStatus,
    ]
    if let error = r.readerError { entry["reader_error"] = error }
    clips.append(entry)
}
let totalFrames = clips.reduce(0) { $0 + (($1["frames"] as? [[String: Any]])?.count ?? 0) }
let manifest: [String: Any] = [
    "schema": "spotium.chroma-video-frames/v2",
    "generated_by": "scripts/chroma-video-frames.swift",
    "note": "Frames extracted read-only from the official chroma.pw homepage clips in the Chroma ODS archive with AVFoundation (sequential AVAssetReader, adaptive sampling). Originals untouched. Not device recordings.",
    "total_frames": totalFrames,
    "clips": clips,
]
let data = try JSONSerialization.data(withJSONObject: manifest, options: [.prettyPrinted, .sortedKeys])
try data.write(to: outURL.appendingPathComponent("manifest.json"))
print("clips \(clips.count), total frames \(totalFrames)")
