import Foundation
import QuartzCore

class ScrollEngine: NSObject, ObservableObject {
    @Published var offset: CGFloat = 0
    var speed: CGFloat = 40
    var maxOffset: CGFloat = .infinity

    private var displayLink: CADisplayLink?
    private var lastTime: CFTimeInterval = 0

    func start() {
        guard displayLink == nil else { return }
        lastTime = 0
        displayLink = CADisplayLink(target: self, selector: #selector(tick))
        displayLink?.add(to: .main, forMode: .common)
    }

    func pause() {
        displayLink?.invalidate()
        displayLink = nil
    }

    func reset() {
        pause()
        offset = 0
    }

    @objc private func tick(_ link: CADisplayLink) {
        if lastTime == 0 {
            lastTime = link.timestamp
            return
        }
        let dt = link.timestamp - lastTime
        lastTime = link.timestamp
        let next = offset + speed * CGFloat(dt)
        offset = min(next, max(0, maxOffset))
    }

    deinit {
        displayLink?.invalidate()
    }
}
