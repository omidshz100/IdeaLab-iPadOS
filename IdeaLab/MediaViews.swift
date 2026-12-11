import SwiftUI
import PhotosUI
import CoreTransferable
import UniformTypeIdentifiers
import AVFoundation
import AVKit
import UIKit
import QuickLook
import Combine


// Serialize potentially blocking audio-session changes away from the UI thread.
// Uses the iPadOS 17-compatible session API on a dedicated queue.
private enum AudioSessionWorker {
    private static let queue = DispatchQueue(label: "IdeaLab.audio-session", qos: .userInitiated)
    // Accessed only on queue.
    private static var owner: UUID?

    static func activate(for token: UUID, recording: Bool) async throws {
        try await withCheckedThrowingContinuation { (continuation: CheckedContinuation<Void, Error>) in
            queue.async {
                let session = AVAudioSession.sharedInstance()
                do {
                    if recording {
                        try session.setCategory(.playAndRecord, mode: .default, options: [.defaultToSpeaker])
                    } else {
                        try session.setCategory(.playback)
                    }
                    try session.setActive(true)
                    owner = token
                    continuation.resume(returning: ())
                } catch {
                    continuation.resume(throwing: error)
                }
            }
        }
    }

    static func deactivate(for token: UUID) {
        queue.async {
            guard owner == token else { return }
            defer { owner = nil }
            do {
                try AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
            } catch {
                print("Audio session deactivation: \(error.localizedDescription)")
            }
        }
    }
}

enum MediaKind: String {
    case audio, photo, video
    var icon: String {
        switch self {
        case .audio: return "waveform"
        case .photo: return "photo"
        case .video: return "video"
        }
    }
    func title(_ fa: Bool) -> String {
        switch self {
        case .audio: return fa ? "صدای ضبط‌شده" : "Voice recording"
        case .photo: return fa ? "عکس" : "Photo"
        case .video: return fa ? "ویدیو" : "Video"
        }
    }
}

struct MediaAttachment: Identifiable {
    let url: URL
    let kind: MediaKind
    var id: String { url.lastPathComponent }
    var size: String {
        let bytes = (try? url.resourceValues(forKeys: [.fileSizeKey]).fileSize) ?? 0
        return ByteCountFormatter.string(fromByteCount: Int64(bytes), countStyle: .file)
    }
}

enum MediaFailure: LocalizedError {
    case microphone, camera, recording, unreadable
    var errorDescription: String? {
        switch self {
        case .microphone: return "Microphone permission denied. Enable access in Settings."
        case .camera: return "Camera unavailable or permission denied. Check Settings."
        case .recording: return "Unable to record or save audio."
        case .unreadable: return "Unable to import this media file."
        }
    }
    func message(_ fa: Bool) -> String {
        guard fa else { return errorDescription ?? "Media error" }
        switch self {
        case .microphone: return "مجوز میکروفون داده نشده است. در تنظیمات دستگاه دسترسی را فعال کن."
        case .camera: return "دوربین در دسترس نیست یا مجوز ندارد. تنظیمات دستگاه را بررسی کن."
        case .recording: return "ضبط یا ذخیره صدا امکان‌پذیر نبود."
        case .unreadable: return "وارد کردن این فایل امکان‌پذیر نبود."
        }
    }
}

// Media is stored separately from SwiftData, under each existing entry UUID.
// Keeping the existing schema unchanged preserves existing text-only records.
enum MediaStore {
    static func folder(_ id: UUID) throws -> URL {
        try FileManager.default.url(for: .applicationSupportDirectory, in: .userDomainMask,
                                    appropriateFor: nil, create: true)
            .appendingPathComponent("IdeaLabMedia", isDirectory: true)
            .appendingPathComponent(id.uuidString, isDirectory: true)
    }

    static func list(_ id: UUID) throws -> [MediaAttachment] {
        let dir = try folder(id)
        guard FileManager.default.fileExists(atPath: dir.path) else { return [] }
        return try FileManager.default.contentsOfDirectory(at: dir, includingPropertiesForKeys: [.isRegularFileKey],
                                                           options: [.skipsHiddenFiles])
            .compactMap { url -> MediaAttachment? in
                guard (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true,
                      let prefix = url.lastPathComponent.split(separator: "-").first,
                      let kind = MediaKind(rawValue: String(prefix)) else { return nil }
                return MediaAttachment(url: url, kind: kind)
            }
            .sorted { $0.id < $1.id }
    }

    static func uniqueURL(in directory: URL, kind: MediaKind, ext: String) -> URL {
        let safe = ext.filter { $0.isASCII && ($0.isLetter || $0.isNumber) }
        let fallback = kind == .audio ? "m4a" : (kind == .photo ? "jpg" : "mov")
        return directory.appendingPathComponent(kind.rawValue + "-" + UUID().uuidString)
            .appendingPathExtension(safe.isEmpty ? fallback : safe)
    }

    static func deleteEntry(_ id: UUID) {
        do {
            let url = try folder(id)
            if FileManager.default.fileExists(atPath: url.path) { try FileManager.default.removeItem(at: url) }
        } catch { print("Media cleanup failed: \(error.localizedDescription)") }
    }
}

// FileRepresentation avoids loading entire videos into memory.
struct ImportedPhoto: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .image) { received in
            let url = MediaStore.uniqueURL(in: FileManager.default.temporaryDirectory, kind: .photo, ext: received.file.pathExtension)
            try FileManager.default.copyItem(at: received.file, to: url)
            return ImportedPhoto(url: url)
        }
    }
}

struct ImportedVideo: Transferable {
    let url: URL
    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(importedContentType: .movie) { received in
            let url = MediaStore.uniqueURL(in: FileManager.default.temporaryDirectory, kind: .video, ext: received.file.pathExtension)
            try FileManager.default.copyItem(at: received.file, to: url)
            return ImportedVideo(url: url)
        }
    }
}

final class MediaDraft: ObservableObject {
    @Published private(set) var attachments: [MediaAttachment] = []
    @Published private(set) var recordingSince: Date?
    @Published var busy = false
    @Published private(set) var loadFailed = false
    @Published var error: String?
    private var original: [MediaAttachment] = []
    private var recorder: AVAudioRecorder?
    private let audioSessionID = UUID()
    private let staging = FileManager.default.temporaryDirectory.appendingPathComponent("IdeaLabDraft-" + UUID().uuidString, isDirectory: true)

    init(entryID: UUID?) {
        if let entryID {
            do {
                original = try MediaStore.list(entryID)
                attachments = original
            } catch {
                loadFailed = true
                self.error = error.localizedDescription
            }
        }
    }

    deinit {
        recorder?.stop()
        AudioSessionWorker.deactivate(for: audioSessionID)
        try? FileManager.default.removeItem(at: staging)
    }

    var locked: Bool { busy || recordingSince != nil || loadFailed }
    var recordingIsActive: Bool { recorder?.isRecording == true }

    func report(_ err: Error, fa: Bool) {
        error = (err as? MediaFailure)?.message(fa) ?? err.localizedDescription
    }

    private func destination(_ kind: MediaKind, ext: String) throws -> URL {
        try FileManager.default.createDirectory(at: staging, withIntermediateDirectories: true)
        return MediaStore.uniqueURL(in: staging, kind: kind, ext: ext)
    }

    func addFile(_ source: URL, kind: MediaKind) throws {
        let dest = try destination(kind, ext: source.pathExtension)
        do {
            try FileManager.default.copyItem(at: source, to: dest)
            attachments.append(MediaAttachment(url: dest, kind: kind))
        } catch {
            try? FileManager.default.removeItem(at: dest)
            throw error
        }
    }

    func addPhoto(_ image: UIImage) throws {
        guard let data = image.jpegData(compressionQuality: 0.9) else { throw MediaFailure.unreadable }
        let dest = try destination(.photo, ext: "jpg")
        try data.write(to: dest, options: .atomic)
        attachments.append(MediaAttachment(url: dest, kind: .photo))
    }

    func remove(_ attachment: MediaAttachment) {
        // Original files stay intact until the entry is saved.
        if attachment.url.deletingLastPathComponent() == staging {
            try? FileManager.default.removeItem(at: attachment.url)
        }
        attachments.removeAll { $0.id == attachment.id }
    }

    @MainActor
    func startRecording(fa: Bool) async {
        guard !locked else { return }
        busy = true
        defer { busy = false }
        do {
            guard await AVAudioApplication.requestRecordPermission() else { throw MediaFailure.microphone }
            let url = try destination(.audio, ext: "m4a")
            do {
                try await AudioSessionWorker.activate(for: audioSessionID, recording: true)
                try Task.checkCancellation()
                let settings: [String: Any] = [
                    AVFormatIDKey: Int(kAudioFormatMPEG4AAC),
                    AVSampleRateKey: 44_100,
                    AVNumberOfChannelsKey: 1,
                    AVEncoderBitRateKey: 96_000
                ]
                let newRecorder = try AVAudioRecorder(url: url, settings: settings)
                guard newRecorder.record() else { throw MediaFailure.recording }
                recorder = newRecorder
                recordingSince = Date()
            } catch {
                AudioSessionWorker.deactivate(for: audioSessionID)
                try? FileManager.default.removeItem(at: url)
                throw error
            }
        } catch { report(error, fa: fa) }
    }

    func stopRecording(fa: Bool) {
        guard let recorder else { return }
        let url = recorder.url
        recorder.stop()
        self.recorder = nil
        recordingSince = nil
        AudioSessionWorker.deactivate(for: audioSessionID)
        do {
            // Validate that a playable recording exists, including after interruption.
            let check = try AVAudioPlayer(contentsOf: url)
            guard check.duration > 0 else { throw MediaFailure.recording }
            attachments.append(MediaAttachment(url: url, kind: .audio))
        } catch {
            try? FileManager.default.removeItem(at: url)
            report(error, fa: fa)
        }
    }

    // Copy drafts before saving SwiftData. On a database failure, remove only these new copies.
    func prepareSave(entryID: UUID) throws -> [URL] {
        let dir = try MediaStore.folder(entryID)
        let drafts = attachments.filter { $0.url.deletingLastPathComponent() == staging }
        guard !drafts.isEmpty else { return [] }
        try FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        var copied: [URL] = []
        do {
            for file in drafts {
                let dest = dir.appendingPathComponent(file.id)
                try FileManager.default.copyItem(at: file.url, to: dest)
                copied.append(dest)
            }
            return copied
        } catch {
            for url in copied { try? FileManager.default.removeItem(at: url) }
            throw error
        }
    }

    func finishSave() {
        let retained = Set(attachments.map(\.id))
        for file in original where !retained.contains(file.id) {
            do { try FileManager.default.removeItem(at: file.url) }
            catch { print("Media cleanup failed: \(error.localizedDescription)") }
        }
        try? FileManager.default.removeItem(at: staging)
    }

    func cancel(fa: Bool) {
        if recorder != nil { stopRecording(fa: fa) }
        try? FileManager.default.removeItem(at: staging)
    }
}

struct MediaEditorSection: View {
    @ObservedObject var draft: MediaDraft
    let fa: Bool
    @Environment(\.scenePhase) private var scenePhase
    @State private var selection: [PhotosPickerItem] = []
    @State private var camera: CameraMode?
    @State private var preview: MediaAttachment?
    @State private var pendingRemoval: MediaAttachment?
    private let clock = Timer.publish(every: 0.5, on: .main, in: .common).autoconnect()

    var body: some View {
        Section {
            Text(fa ? "متن اختیاری است؛ می‌توانی توضیحات طولانی را ضبط کنی یا عکس و ویدیو اضافه کنی." : "Text is optional; record a long explanation or attach photos and videos.")
                .font(.caption).foregroundStyle(.secondary)
            if let since = draft.recordingSince {
                TimelineView(.periodic(from: since, by: 1)) { timeline in
                    Label(fa ? "در حال ضبط: \(Int(max(0, timeline.date.timeIntervalSince(since)))) ثانیه" : "Recording: \(Int(max(0, timeline.date.timeIntervalSince(since)))) s", systemImage: "record.circle")
                        .foregroundStyle(.red)
                }
                Button(role: .destructive) { draft.stopRecording(fa: fa) } label: {
                    Label(fa ? "توقف و نگهداری صدا" : "Stop and keep recording", systemImage: "stop.circle")
                }
            } else {
                Button {
                    Task { await draft.startRecording(fa: fa) }
                } label: { Label(fa ? "ضبط صدا" : "Record voice", systemImage: "mic") }
                .disabled(draft.locked)
                PhotosPicker(selection: $selection, maxSelectionCount: 10, matching: .any(of: [.images, .videos])) {
                    Label(fa ? "عکس یا ویدیو از گالری" : "Photos or videos from library", systemImage: "photo.on.rectangle")
                }.disabled(draft.locked)
                Button { openCamera(.photo) } label: {
                    Label(fa ? "گرفتن عکس با دوربین" : "Take photo with camera", systemImage: "camera")
                }.disabled(draft.locked)
                Button { openCamera(.video) } label: {
                    Label(fa ? "ضبط ویدیو با دوربین" : "Record video with camera", systemImage: "video")
                }.disabled(draft.locked)
            }
            if draft.busy {
                ProgressView(fa ? "در حال آماده‌سازی..." : "Preparing media…")
            }
            ForEach(draft.attachments) { item in
                HStack {
                    Button { preview = item } label: { MediaRow(item: item, fa: fa) }
                        .buttonStyle(.borderless)
                        .disabled(draft.locked)
                    Button(role: .destructive) { pendingRemoval = item } label: { Image(systemName: "trash") }
                        .buttonStyle(.borderless)
                        .accessibilityLabel(fa ? "حذف پیوست" : "Remove attachment")
                        .disabled(draft.locked)
                }
            }
        } header: {
            Text(fa ? "پیوست‌های صوتی و تصویری" : "Audio and visual attachments")
        } footer: {
            Text(fa ? "فایل‌ها داخل اپ ذخیره می‌شوند. ضبط را در حالت باز بودن اپ انجام بده؛ برای مصاحبه و تصویربرداری اجازه افراد را بگیر." : "Files stay inside the app. Keep the app open during recording; obtain permission before recording other people.")
        }
        .onChange(of: selection) { _, items in
            guard !items.isEmpty else { return }
            draft.busy = true
            Task { @MainActor in
                var failures = 0
                for item in items {
                    do {
                        if item.supportedContentTypes.contains(where: { $0.conforms(to: .movie) }) {
                            guard let file = try await item.loadTransferable(type: ImportedVideo.self) else { throw MediaFailure.unreadable }
                            defer { try? FileManager.default.removeItem(at: file.url) }
                            try draft.addFile(file.url, kind: .video)
                        } else {
                            guard let file = try await item.loadTransferable(type: ImportedPhoto.self) else { throw MediaFailure.unreadable }
                            defer { try? FileManager.default.removeItem(at: file.url) }
                            try draft.addFile(file.url, kind: .photo)
                        }
                    } catch { failures += 1 }
                }
                selection = []
                draft.busy = false
                if failures > 0 { draft.error = fa ? "\(failures) فایل وارد نشد. دسترسی به فایل و فضای خالی دستگاه را بررسی کن." : "\(failures) file(s) could not be imported. Check file access and available storage." }
            }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background && draft.recordingSince != nil { draft.stopRecording(fa: fa) }
        }
        .onReceive(clock) { _ in
            if draft.recordingSince != nil && !draft.recordingIsActive { draft.stopRecording(fa: fa) }
        }
        .onReceive(NotificationCenter.default.publisher(for: AVAudioSession.interruptionNotification)) { note in
            if let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt,
               raw == AVAudioSession.InterruptionType.began.rawValue, draft.recordingSince != nil {
                draft.stopRecording(fa: fa)
            }
        }
        .fullScreenCover(item: $camera) { mode in
            CameraPicker(mode: mode) { result in
                do {
                    if let capture = try result.get() {
                        switch capture {
                        case .photo(let image): try draft.addPhoto(image)
                        case .video(let url): try draft.addFile(url, kind: .video)
                        }
                    }
                } catch { draft.report(error, fa: fa) }
                camera = nil
            }
            .ignoresSafeArea()
        }
        .sheet(item: $preview) { item in MediaPreview(item: item, fa: fa) }
        .confirmationDialog(fa ? "پیوست حذف شود؟" : "Remove attachment?", isPresented: Binding(get: { pendingRemoval != nil }, set: { if !$0 { pendingRemoval = nil } }), titleVisibility: .visible) {
            Button(fa ? "حذف" : "Remove", role: .destructive) {
                if let item = pendingRemoval { draft.remove(item) }
                pendingRemoval = nil
            }
        }
        .alert(fa ? "پیوست" : "Attachment", isPresented: Binding(get: { draft.error != nil }, set: { if !$0 { draft.error = nil } })) {
            Button(fa ? "باشه" : "OK") { draft.error = nil }
        } message: { Text(draft.error ?? "") }
    }

    private func openCamera(_ mode: CameraMode) {
        guard UIImagePickerController.isSourceTypeAvailable(.camera),
              UIImagePickerController.availableMediaTypes(for: .camera)?.contains(mode.type.identifier) == true else {
            draft.report(MediaFailure.camera, fa: fa); return
        }
        draft.busy = true
        Task { @MainActor in
            let granted = await AVCaptureDevice.requestAccess(for: .video)
            let micGranted = mode == .video ? await AVAudioApplication.requestRecordPermission() : true
            draft.busy = false
            guard granted else { draft.report(MediaFailure.camera, fa: fa); return }
            guard micGranted else { draft.report(MediaFailure.microphone, fa: fa); return }
            camera = mode
        }
    }
}

enum CameraMode: String, Identifiable {
    case photo, video
    var id: String { rawValue }
    var type: UTType { self == .photo ? .image : .movie }
}

enum CameraCapture {
    case photo(UIImage)
    case video(URL)
}

struct CameraPicker: UIViewControllerRepresentable {
    let mode: CameraMode
    let completion: (Result<CameraCapture?, Error>) -> Void

    func makeCoordinator() -> Coordinator { Coordinator(completion: completion) }
    func makeUIViewController(context: Context) -> UIImagePickerController {
        let controller = UIImagePickerController()
        controller.sourceType = .camera
        controller.mediaTypes = [mode.type.identifier]
        controller.cameraCaptureMode = mode == .photo ? .photo : .video
        if mode == .video {
            controller.videoQuality = .typeHigh
            controller.videoMaximumDuration = 3600
        }
        controller.delegate = context.coordinator
        return controller
    }
    func updateUIViewController(_ uiViewController: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let completion: (Result<CameraCapture?, Error>) -> Void
        init(completion: @escaping (Result<CameraCapture?, Error>) -> Void) { self.completion = completion }
        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) { completion(.success(nil)) }
        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            if let url = info[.mediaURL] as? URL { completion(.success(.video(url))) }
            else if let image = info[.originalImage] as? UIImage { completion(.success(.photo(image))) }
            else { completion(.failure(MediaFailure.unreadable)) }
        }
    }
}

struct MediaRow: View {
    let item: MediaAttachment
    let fa: Bool
    var body: some View {
        HStack {
            Image(systemName: item.kind.icon).foregroundStyle(.indigo)
            VStack(alignment: .leading) {
                Text(item.kind.title(fa)).foregroundStyle(.primary)
                Text(item.size).font(.caption).foregroundStyle(.secondary)
            }
            Spacer()
            Image(systemName: item.kind == .photo ? "eye" : "play.circle")
                .foregroundStyle(.secondary)
        }.contentShape(Rectangle())
    }
}

struct MediaDetailSection: View {
    let entryID: UUID
    let fa: Bool
    @State private var attachments: [MediaAttachment] = []
    @State private var preview: MediaAttachment?
    @State private var error: String?
    var body: some View {
        Section(fa ? "پیوست‌های صوتی و تصویری" : "Audio and visual attachments") {
            if let error { Text(error).foregroundStyle(.secondary) }
            else if attachments.isEmpty {
                Text(fa ? "پیوستی ثبت نشده است. برای افزودن، ویرایش را بزن." : "No attachments. Tap Edit to add media.").foregroundStyle(.secondary)
            }
            ForEach(attachments) { item in
                Button { preview = item } label: { MediaRow(item: item, fa: fa) }
                    .buttonStyle(.plain)
            }
        }
        .task(id: entryID) { reload() }
        .onReceive(NotificationCenter.default.publisher(for: .entryMediaChanged)) { note in
            if note.object as? UUID == entryID { reload() }
        }
        .sheet(item: $preview) { item in MediaPreview(item: item, fa: fa) }
    }
    private func reload() {
        do { attachments = try MediaStore.list(entryID); error = nil }
        catch { self.error = error.localizedDescription }
    }
}

extension Notification.Name {
    static let entryMediaChanged = Notification.Name("IdeaLab.entryMediaChanged")
}

struct MediaPreview: View {
    let item: MediaAttachment
    let fa: Bool
    @Environment(\.dismiss) private var dismiss
    var body: some View {
        NavigationStack {
            Group {
                switch item.kind {
                case .photo: PhotoPreview(url: item.url)
                case .video: MoviePreview(url: item.url)
                case .audio: VoicePreview(url: item.url, fa: fa)
                }
            }
            .navigationTitle(item.kind.title(fa))
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button(fa ? "بستن" : "Done") { dismiss() } } }
        }
    }
}

struct PhotoPreview: UIViewControllerRepresentable {
    let url: URL
    func makeCoordinator() -> Coordinator { Coordinator(url: url) }
    func makeUIViewController(context: Context) -> QLPreviewController {
        let controller = QLPreviewController()
        controller.dataSource = context.coordinator
        return controller
    }
    func updateUIViewController(_ uiViewController: QLPreviewController, context: Context) {}
    final class Coordinator: NSObject, QLPreviewControllerDataSource {
        let url: URL
        init(url: URL) { self.url = url }
        func numberOfPreviewItems(in controller: QLPreviewController) -> Int { 1 }
        func previewController(_ controller: QLPreviewController, previewItemAt index: Int) -> QLPreviewItem { url as NSURL }
    }
}

struct MoviePreview: View {
    let url: URL
    @State private var player: AVPlayer?
    var body: some View {
        VideoPlayer(player: player)
            .onAppear { player = AVPlayer(url: url) }
            .onDisappear { player?.pause(); player = nil }
    }
}

struct VoicePreview: View {
    let url: URL
    let fa: Bool
    @State private var player: AVAudioPlayer?
    @State private var current = 0.0
    @State private var duration = 0.0
    @State private var playing = false
    @State private var scrubbing = false
    @State private var audioSessionID = UUID()
    @State private var error: String?
    private let clock = Timer.publish(every: 0.25, on: .main, in: .common).autoconnect()
    var body: some View {
        VStack(spacing: 24) {
            Image(systemName: "waveform").font(.system(size: 60)).foregroundStyle(.indigo)
            if let error { Text(error) }
            Slider(value: $current, in: 0...max(duration, 0.1), onEditingChanged: { editing in
                scrubbing = editing
                if !editing { player?.currentTime = current }
            }).disabled(player == nil)
            HStack {
                Text(format(current))
                Spacer()
                Text(format(duration))
            }.monospacedDigit()
            Button {
                guard let player else { return }
                if player.isPlaying { player.pause() }
                else {
                    if player.currentTime >= duration { player.currentTime = 0 }
                    player.play()
                }
                playing = player.isPlaying
            } label: {
                Label(playing ? (fa ? "مکث" : "Pause") : (fa ? "پخش" : "Play"), systemImage: playing ? "pause.fill" : "play.fill")
            }.buttonStyle(.borderedProminent).disabled(player == nil)
        }.padding(30)
        .task {
            let token = audioSessionID
            do {
                try Task.checkCancellation()
                try await AudioSessionWorker.activate(for: token, recording: false)
                try Task.checkCancellation()
                let audio = try AVAudioPlayer(contentsOf: url)
                audio.prepareToPlay()
                duration = audio.duration
                player = audio
            } catch {
                AudioSessionWorker.deactivate(for: token)
                if !Task.isCancelled { self.error = error.localizedDescription }
            }
        }
        .onReceive(clock) { _ in
            guard let player else { return }
            if !scrubbing { current = player.currentTime }
            playing = player.isPlaying
        }
        .onDisappear {
            player?.stop()
            player = nil
            AudioSessionWorker.deactivate(for: audioSessionID)
            audioSessionID = UUID()
        }
    }
    private func format(_ seconds: Double) -> String {
        let n = Int(max(0, seconds))
        return String(format: "%02d:%02d:%02d", n / 3600, (n / 60) % 60, n % 60)
    }
}
