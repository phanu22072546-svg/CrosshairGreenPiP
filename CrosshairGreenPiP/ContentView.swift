import SwiftUI
import AVKit
import AVFoundation

@main
struct CrosshairGreenPiPApp: App {
    var body: some Scene {
        WindowGroup { ContentView() }
    }
}

struct ContentView: View {
    @StateObject private var pip = PiPController()
    @State private var lineWidth: Double = 8
    @State private var armLength: Double = 52
    @State private var gap: Double = 18

    var body: some View {
        VStack(spacing: 18) {
            Text("Crosshair Green PiP")
                .font(.title2.bold())
            Text("ต้นแบบเป้าสีเขียวสำหรับทดลอง Picture in Picture")
                .font(.footnote)
                .foregroundStyle(.secondary)
            ZStack {
                Color(red: 12/255, green: 16/255, blue: 20/255)
                CircleCrosshairShape(lineWidth: lineWidth, diameter: armLength, dotSize: gap / 4)
                    .stroke(Color(red: 0, green: 1, blue: 0.51),
                            style: StrokeStyle(lineWidth: lineWidth, lineCap: .square))
                    .frame(width: 180, height: 180)
            }
            .frame(height: 210)
            .clipShape(RoundedRectangle(cornerRadius: 18))
            VStack(alignment: .leading, spacing: 10) {
                setting("ความหนา", value: $lineWidth, range: 2...18)
                setting("ขนาดวงกลม", value: $armLength, range: 20...90)
                setting("ขนาดจุดกลาง", value: $gap, range: 4...36)
            }
            Button {
                pip.start()
            } label: {
                Label("เริ่มหน้าต่าง PiP", systemImage: "pip")
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .background(Color.green)
                    .foregroundStyle(.black)
                    .clipShape(RoundedRectangle(cornerRadius: 14))
            }
            .disabled(!pip.isReady)
            Text(pip.status)
                .font(.footnote)
                .foregroundStyle(.secondary)
                .multilineTextAlignment(.center)
            Text("หมายเหตุ: หน้าต่าง PiP เป็นสี่เหลี่ยมพื้นหลังทึบ ไม่ใช่เป้าโปร่งใส และอาจบังภาพเกม")
                .font(.caption)
                .foregroundStyle(.orange)
                .multilineTextAlignment(.center)
            Spacer()
        }
        .padding()
        .onAppear { pip.prepare() }
    }

    private func setting(_ title: String, value: Binding<Double>, range: ClosedRange<Double>) -> some View {
        VStack(alignment: .leading) {
            HStack {
                Text(title)
                Spacer()
                Text("\(Int(value.wrappedValue))")
                    .monospacedDigit()
                    .foregroundStyle(.secondary)
            }
            Slider(value: value, in: range, step: 1)
        }
    }
}

struct CircleCrosshairShape: Shape {
    var lineWidth: Double
    var diameter: Double
    var dotSize: Double
    func path(in rect: CGRect) -> Path {
        let side = diameter * 2
        let circle = CGRect(
            x: rect.midX - side / 2,
            y: rect.midY - side / 2,
            width: side,
            height: side
        )
        var p = Path()
        p.addEllipse(in: circle)
        p.addEllipse(in: CGRect(x: rect.midX - dotSize, y: rect.midY - dotSize, width: dotSize * 2, height: dotSize * 2))
        return p
    }
}

final class PiPController: NSObject, ObservableObject, AVPictureInPictureControllerDelegate {
    @Published var status = "กำลังเตรียม PiP…"
    @Published var isReady = false
    private var player: AVQueuePlayer?
    private var looper: AVPlayerLooper?
    private var playerLayer: AVPlayerLayer?
    private var pipController: AVPictureInPictureController?

    func prepare() {
        guard AVPictureInPictureController.isPictureInPictureSupported() else {
            status = "อุปกรณ์หรือบริบทนี้ไม่รองรับ PiP"
            return
        }
        guard let url = Bundle.main.url(forResource: "crosshair-loop", withExtension: "mp4") else {
            status = "ไม่พบไฟล์วิดีโอ crosshair-loop.mp4"
            return
        }
        do {
            try AVAudioSession.sharedInstance().setCategory(.playback, mode: .moviePlayback, options: [.mixWithOthers])
            try AVAudioSession.sharedInstance().setActive(true)
        } catch {
            status = "ตั้งค่าเสียงไม่สำเร็จ: \(error.localizedDescription)"
            return
        }

        let item = AVPlayerItem(url: url)
        let queue = AVQueuePlayer()
        queue.isMuted = true
        queue.actionAtItemEnd = .none
        player = queue
        looper = AVPlayerLooper(player: queue, templateItem: item)

        let layer = AVPlayerLayer(player: queue)
        layer.videoGravity = .resizeAspect
        playerLayer = layer
        pipController = AVPictureInPictureController(playerLayer: layer)
        pipController?.delegate = self
        isReady = true
        status = "พร้อมแล้ว กดเริ่ม PiP แล้วปัดกลับไปเปิดเกม"
    }

    func start() {
        guard let player, let pipController else { return }
        player.play()
        if pipController.isPictureInPicturePossible {
            pipController.startPictureInPicture()
            status = "กำลังเริ่ม PiP…"
        } else {
            status = "ตอนนี้ยังเริ่ม PiP ไม่ได้ ลองอีกครั้งหลังวิดีโอเริ่มเล่น"
        }
    }

    func pictureInPictureControllerDidStartPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        DispatchQueue.main.async { self.status = "PiP ทำงานแล้ว — สามารถสลับไปเกมได้" }
    }
    func pictureInPictureController(_ pictureInPictureController: AVPictureInPictureController,
                                    failedToStartPictureInPictureWithError error: Error) {
        DispatchQueue.main.async { self.status = "เริ่ม PiP ไม่สำเร็จ: \(error.localizedDescription)" }
    }
    func pictureInPictureControllerDidStopPictureInPicture(_ pictureInPictureController: AVPictureInPictureController) {
        DispatchQueue.main.async { self.status = "PiP ปิดแล้ว" }
    }
}
