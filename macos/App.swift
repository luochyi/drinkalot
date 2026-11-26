import SwiftUI
import AppKit
import Combine

let ink = Color(red: 0.09, green: 0.14, blue: 0.29)
let sky = Color(red: 0.32, green: 0.66, blue: 0.94)
let pale = Color(red: 0.82, green: 0.91, blue: 1)

final class Store: ObservableObject {
    @Published var state: WaterState
    @Published var amount = 100
    private var timer: Timer?
    init() {
        let defaults = UserDefaults.standard
        let goal = defaults.integer(forKey: "goal")
        state = WaterState(total: defaults.integer(forKey: "total"), goal: goal > 0 ? goal : 2000, day: defaults.object(forKey: "day") as? Date ?? Date())
        refresh()
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in self?.refresh() }
        NSWorkspace.shared.notificationCenter.addObserver(forName: NSWorkspace.didWakeNotification, object: nil, queue: .main) { [weak self] _ in self?.refresh() }
    }
    func save() {
        let defaults = UserDefaults.standard
        defaults.set(state.total, forKey: "total")
        defaults.set(state.goal, forKey: "goal")
        defaults.set(state.day, forKey: "day")
    }
    func refresh() { state.reconcile(now: Date()); save() }
    func drink() { state.add(amount, now: Date()); save() }
}

struct PixelDrop: View {
    var body: some View {
        if let url = Bundle.main.url(forResource: "mascot", withExtension: "png"), let image = NSImage(contentsOf: url) {
            Image(nsImage: image).resizable().interpolation(.none).scaledToFit().frame(width: 110, height: 92).accessibilityHidden(true)
        }
    }
}

struct WaterGlass: View {
    var body: some View {
        Canvas { context, size in
            let p = size.width / 12
            let lines = ["111111111111", "011000000110", "011022220110", "001022220100", "001022220100", "001022220100", "000122221000", "000111111000"]
            for (y, row) in lines.enumerated() {
                for (x, c) in row.enumerated() where c != "0" {
                    let color: Color = c == "1" ? ink : Color(red: 0.40, green: 0.77, blue: 1)
                    context.fill(Path(CGRect(x: CGFloat(x)*p, y: CGFloat(y)*p, width: p+0.1, height: p+0.1)), with: .color(color))
                }
            }
        }.frame(width: 31, height: 22).accessibilityHidden(true)
    }
}

struct StepperRow: View {
    let value: Int
    let minus: () -> Void
    let plus: () -> Void
    var body: some View {
        HStack(spacing: 0) {
            Button(action: minus) { Text("−").frame(width: 48, height: 37) }.disabled(value <= 100)
            Text("\(value) ml").font(.system(size: 21, weight: .heavy, design: .rounded)).frame(maxWidth: .infinity)
            Button(action: plus) { Text("+").frame(width: 48, height: 37) }
        }.font(.system(size: 28, weight: .bold)).foregroundColor(ink)
            .buttonStyle(StepButton()).background(.white.opacity(0.75))
            .clipShape(RoundedRectangle(cornerRadius: 10)).overlay(RoundedRectangle(cornerRadius: 10).stroke(ink, lineWidth: 2))
    }
}
struct StepButton: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label.background(pale.opacity(configuration.isPressed ? 0.5 : 1))
    }
}
struct MainView: View {
    @ObservedObject var store: Store
    @State private var settings = false
    @State private var draftGoal = 2000
    let width: CGFloat = 290
    let height: CGFloat = 333
    let cream = Color(red: 1, green: 0.985, blue: 0.97)
    func px(_ x: CGFloat) -> CGFloat { x * width / 661 }
    func py(_ y: CGFloat) -> CGFloat { y * height / 759 }
    func sx(_ x: CGFloat) -> CGFloat { x * width / 554 }
    func sy(_ y: CGFloat) -> CGFloat { y * height / 677 }
    func art(_ name: String) -> some View {
        Image(nsImage: NSImage(contentsOf: Bundle.main.url(forResource: name, withExtension: "png")!)!)
            .resizable().interpolation(.high).frame(width: width, height: height)
    }
    var body: some View {
        ZStack(alignment: .topLeading) {
            if settings { settingsView } else { homeView }
        }.frame(width: width, height: height)
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didBecomeActiveNotification)) { _ in store.refresh() }
    }
    var homeView: some View {
        ZStack(alignment: .topLeading) {
            art("home")
            ZStack(alignment: .leading) {
                Capsule().fill(cream)
                GeometryReader { geo in
                    Capsule().fill(sky).frame(width: geo.size.width * min(1, CGFloat(store.state.total) / CGFloat(store.state.goal)))
                }
            }.frame(width: px(480), height: py(38)).position(x: px(294), y: py(333))
            cream.frame(width: px(76), height: py(45)).position(x: px(598), y: py(332))
            Text("\(Int(Double(store.state.total) / Double(store.state.goal) * 100))%")
                .font(.system(size: 13, weight: .bold)).foregroundColor(ink).position(x: px(598), y: py(332))
            cream.frame(width: px(465), height: py(65)).position(x: px(335), y: py(404))
            Text("\(store.state.total) / \(store.state.goal) ml")
                .font(.system(size: 22, weight: .heavy, design: .rounded)).foregroundColor(ink).lineLimit(1).minimumScaleFactor(0.65)
                .frame(width: px(465)).position(x: px(335), y: py(404))
            Color.white.frame(width: px(290), height: py(60)).position(x: px(335), y: py(508))
            Text("\(store.amount) ml").font(.system(size: 22, weight: .heavy, design: .rounded)).foregroundColor(ink)
                .position(x: px(335), y: py(508))
            invisibleButton("减少饮水量", x: 123, y: 507, w: 110, h: 75) { store.amount = WaterState.adjust(store.amount, by: -100) }
            invisibleButton("增加饮水量", x: 540, y: 507, w: 110, h: 75) { store.amount = WaterState.adjust(store.amount, by: 100) }
            invisibleButton("记录饮水", x: 331, y: 648, w: 490, h: 85) { store.drink() }
            invisibleButton("设置", x: 575, y: 725, w: 110, h: 60) { draftGoal = store.state.goal; settings = true }
            Button("退出") { NSApp.terminate(nil) }.buttonStyle(.plain).font(.system(size: 10)).foregroundColor(.secondary)
                .position(x: px(50), y: py(725))
        }
    }
    func invisibleButton(_ label: String, x: CGFloat, y: CGFloat, w: CGFloat, h: CGFloat, action: @escaping () -> Void) -> some View {
        Button(action: action) { Color.clear.contentShape(Rectangle()) }.buttonStyle(.plain).accessibilityLabel(label)
            .frame(width: px(w), height: py(h)).position(x: px(x), y: py(y))
    }
    var settingsView: some View {
        ZStack(alignment: .topLeading) {
            art("settings")
            Color.white.frame(width: sx(270), height: sy(80)).position(x: sx(277), y: sy(294))
            Text("\(draftGoal) ml").font(.system(size: 24, weight: .heavy, design: .rounded)).foregroundColor(ink)
                .position(x: sx(277), y: sy(294))
            Button(action: { settings = false }) { Color.clear.contentShape(Rectangle()) }.buttonStyle(.plain).accessibilityLabel("返回")
                .frame(width: sx(65), height: sy(60)).position(x: sx(65), y: sy(57))
            Button(action: { draftGoal = WaterState.adjust(draftGoal, by: -100) }) { Color.clear.contentShape(Rectangle()) }.buttonStyle(.plain).accessibilityLabel("减少每日目标")
                .frame(width: sx(88), height: sy(90)).position(x: sx(95), y: sy(294))
            Button(action: { draftGoal = WaterState.adjust(draftGoal, by: 100) }) { Color.clear.contentShape(Rectangle()) }.buttonStyle(.plain).accessibilityLabel("增加每日目标")
                .frame(width: sx(88), height: sy(90)).position(x: sx(462), y: sy(294))
            Button(action: { store.state.goal = draftGoal; store.save(); settings = false }) { Color.clear.contentShape(Rectangle()) }.buttonStyle(.plain).accessibilityLabel("保存")
                .frame(width: sx(280), height: sy(75)).position(x: sx(277), y: sy(608))
        }
    }
}

final class AppDelegate: NSObject, NSApplicationDelegate, NSPopoverDelegate {
    var status: NSStatusItem!
    let popover = NSPopover()
    let store = Store()
    var cancellable: AnyCancellable?
    func applicationDidFinishLaunching(_ notification: Notification) {
        NSApp.setActivationPolicy(.accessory)
        status = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        status.button?.target = self
        status.button?.action = #selector(togglePopover)
        status.button?.image = NSImage(systemSymbolName: "drop.fill", accessibilityDescription: "饮水记录")
        popover.contentViewController = NSHostingController(rootView: MainView(store: store))
        popover.behavior = .transient
        cancellable = store.$state.receive(on: RunLoop.main).sink { [weak self] state in
            self?.status.button?.title = " \(state.total)/\(state.goal) ml"
        }
    }
    @objc func togglePopover() {
        if popover.isShown { popover.performClose(nil) }
        else if let button = status.button {
            store.refresh()
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
            NSApp.activate(ignoringOtherApps: true)

        }
    }
}
@main struct WaterApp {
    static func main() {
        let app = NSApplication.shared
        let delegate = AppDelegate()
        app.delegate = delegate
        app.run()
        withExtendedLifetime(delegate) {}
    }
}
