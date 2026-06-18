import SwiftUI

private struct TextHeightKey: PreferenceKey {
    static var defaultValue: CGFloat = 0
    static func reduce(value: inout CGFloat, nextValue: () -> CGFloat) {
        value = max(value, nextValue())
    }
}

struct PrompterView: View {
    let scriptText: String
    let fontSize: CGFloat
    let initialSpeed: Double
    let onBack: () -> Void

    enum Phase { case ready, countdown, recording, stopped }

    @StateObject private var camera = CameraManager()
    @StateObject private var scroller = ScrollEngine()
    @State private var phase: Phase = .ready
    @State private var countdownValue = 3
    @State private var currentSpeed: Double
    @State private var dragBaseSpeed: Double?
    @State private var showSpeedBadge = false
    @State private var textHeight: CGFloat = 0
    @State private var viewportHeight: CGFloat = 0

    init(scriptText: String, fontSize: CGFloat, initialSpeed: Double, onBack: @escaping () -> Void) {
        self.scriptText = scriptText
        self.fontSize = fontSize
        self.initialSpeed = initialSpeed
        self.onBack = onBack
        _currentSpeed = State(initialValue: initialSpeed)
    }

    var body: some View {
        GeometryReader { geo in
            let landscape = geo.size.width > geo.size.height
            let textAreaH = landscape ? geo.size.height : geo.size.height * 0.55

            ZStack {
                CameraPreview(session: camera.session)
                    .ignoresSafeArea()

                if camera.permissionDenied {
                    permissionBanner
                }

                Color.black.opacity(0.45)
                    .ignoresSafeArea()

                VStack(spacing: 0) {
                    textOverlay(width: geo.size.width, height: textAreaH)
                    if !landscape { Spacer() }
                }

                if phase == .recording {
                    speedGestureArea(width: geo.size.width)
                }

                if showSpeedBadge {
                    speedBadge
                }

                if phase == .countdown {
                    countdownOverlay
                }

                VStack {
                    Spacer()
                    controls
                }
            }
            .onChange(of: textAreaH) { _, h in
                viewportHeight = h
                scroller.maxOffset = max(0, textHeight - h)
            }
            .onAppear { viewportHeight = textAreaH }
        }
        .ignoresSafeArea()
        .statusBarHidden()
        .persistentSystemOverlays(.hidden)
        .onAppear {
            scroller.speed = CGFloat(initialSpeed)
            camera.configure()
        }
        .onDisappear {
            scroller.pause()
            camera.tearDown()
        }
    }

    // MARK: - Text overlay

    @ViewBuilder
    private func textOverlay(width: CGFloat, height: CGFloat) -> some View {
        Color.black.opacity(0.25)
            .frame(width: width, height: height)
            .overlay(alignment: .topLeading) {
                Text(scriptText)
                    .font(.system(size: fontSize, design: .monospaced))
                    .foregroundColor(neonPink)
                    .lineSpacing(fontSize * 0.5)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 24)
                    .fixedSize(horizontal: false, vertical: true)
                    .frame(width: width, alignment: .leading)
                    .background(
                        GeometryReader { g in
                            Color.clear.preference(key: TextHeightKey.self, value: g.size.height)
                        }
                    )
                    .offset(y: -scroller.offset)
            }
            .clipped()
            .onPreferenceChange(TextHeightKey.self) { h in
                textHeight = h
                scroller.maxOffset = max(0, h - viewportHeight)
            }
    }

    // MARK: - Countdown

    private var countdownOverlay: some View {
        ZStack {
            Color.black.opacity(0.4).ignoresSafeArea()
            Text("\(countdownValue)")
                .font(.system(size: 120, weight: .bold, design: .monospaced))
                .foregroundColor(neonPink)
        }
    }

    // MARK: - Speed gesture

    @ViewBuilder
    private func speedGestureArea(width: CGFloat) -> some View {
        HStack {
            Spacer()
            Color.clear
                .frame(width: width * 0.2)
                .contentShape(Rectangle())
                .gesture(
                    DragGesture()
                        .onChanged { v in
                            if dragBaseSpeed == nil { dragBaseSpeed = currentSpeed }
                            let delta = Double(-v.translation.height) * 0.5
                            let clamped = max(10, min(120, (dragBaseSpeed ?? currentSpeed) + delta))
                            currentSpeed = clamped
                            scroller.speed = CGFloat(clamped)
                            showSpeedBadge = true
                        }
                        .onEnded { _ in
                            dragBaseSpeed = nil
                            withAnimation(.easeOut(duration: 0.6)) { showSpeedBadge = false }
                        }
                )
        }
    }

    private var speedBadge: some View {
        VStack {
            Spacer()
            HStack {
                Spacer()
                Text(String(format: "%.0f", currentSpeed))
                    .font(.system(size: 14, weight: .bold, design: .monospaced))
                    .foregroundColor(neonPink)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(Color.black.opacity(0.7))
                    .cornerRadius(8)
                    .padding(.trailing, 20)
                    .padding(.bottom, 100)
            }
        }
    }

    private var permissionBanner: some View {
        VStack {
            Text("Camera access required")
                .font(.system(size: 16, weight: .medium, design: .monospaced))
                .foregroundColor(.white)
            Text("Open Settings to grant permission")
                .font(.system(size: 13, design: .monospaced))
                .foregroundColor(.gray)
        }
        .padding()
        .background(Color.black.opacity(0.8))
        .cornerRadius(12)
    }

    // MARK: - Controls

    private var controls: some View {
        HStack {
            Button(action: goBack) {
                Image(systemName: "chevron.left")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(.white)
                    .frame(width: 48, height: 48)
            }

            Spacer()

            Button(action: recordTapped) {
                ZStack {
                    Circle()
                        .stroke(.white, lineWidth: 3)
                        .frame(width: 72, height: 72)

                    if phase == .recording {
                        RoundedRectangle(cornerRadius: 4)
                            .fill(Color.red)
                            .frame(width: 28, height: 28)
                    } else {
                        Circle()
                            .fill(Color.red)
                            .frame(width: 62, height: 62)
                    }
                }
            }
            .disabled(phase == .countdown)

            Spacer()

            Button(action: resetTapped) {
                Image(systemName: "arrow.counterclockwise")
                    .font(.system(size: 20, weight: .bold))
                    .foregroundColor(phase == .stopped ? .white : .clear)
                    .frame(width: 48, height: 48)
            }
            .disabled(phase != .stopped)
        }
        .padding(.horizontal, 30)
        .padding(.bottom, 40)
    }

    // MARK: - Actions

    private func recordTapped() {
        switch phase {
        case .ready, .stopped:
            beginCountdown()
        case .recording:
            stopRecording()
        case .countdown:
            break
        }
    }

    private func beginCountdown() {
        phase = .countdown
        countdownValue = 3
        Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { timer in
            countdownValue -= 1
            if countdownValue <= 0 {
                timer.invalidate()
                startRecording()
            }
        }
    }

    private func startRecording() {
        phase = .recording
        camera.startRecording()
        scroller.speed = CGFloat(currentSpeed)
        scroller.start()
    }

    private func stopRecording() {
        phase = .stopped
        scroller.pause()
        camera.stopRecording()
    }

    private func resetTapped() {
        scroller.reset()
        currentSpeed = initialSpeed
        scroller.speed = CGFloat(initialSpeed)
        phase = .ready
    }

    private func goBack() {
        if phase == .recording { camera.stopRecording() }
        scroller.pause()
        onBack()
    }
}
