import AppKit

// MARK: - Exchange Rate Service

struct ExchangeRate {
    let buy: Double
    let sell: Double
    let variation: Double
}

final class ExchangeRateService {
    static let shared = ExchangeRateService()
    private init() {}

    func fetchUSDtoBRL(completion: @escaping (Result<ExchangeRate, Error>) -> Void) {
        let url = URL(string: "https://economia.awesomeapi.com.br/json/last/USD-BRL")!
        let task = URLSession.shared.dataTask(with: url) { data, _, error in
            if let error = error {
                completion(.failure(error))
                return
            }
            guard let data = data else {
                completion(.failure(NSError(domain: "NoData", code: 0)))
                return
            }
            do {
                guard let json = try JSONSerialization.jsonObject(with: data) as? [String: Any],
                      let usdBrl = json["USDBRL"] as? [String: Any],
                      let bidStr = usdBrl["bid"] as? String,
                      let askStr = usdBrl["ask"] as? String,
                      let pctStr = usdBrl["pctChange"] as? String,
                      let bid = Double(bidStr),
                      let ask = Double(askStr),
                      let pct = Double(pctStr)
                else {
                    completion(.failure(NSError(domain: "ParseError", code: 0)))
                    return
                }
                completion(.success(ExchangeRate(buy: bid, sell: ask, variation: pct)))
            } catch {
                completion(.failure(error))
            }
        }
        task.resume()
    }
}

// MARK: - Menu Bar App

final class DolarMenuBarApp: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var timer: Timer?
    private let refreshInterval: TimeInterval = 300

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.title = "$ ..."
        buildMenu()
        fetchRate()
        startTimer()
    }

    private func buildMenu() {
        let menu = NSMenu()
        addMenuItem(to: menu, title: "Refresh", action: #selector(refreshClicked), key: "r")
        menu.addItem(NSMenuItem.separator())
        addMenuItem(to: menu, title: "Quit", action: #selector(quitClicked), key: "q")
        statusItem.menu = menu
    }

    private func startTimer() {
        timer = Timer.scheduledTimer(withTimeInterval: refreshInterval, repeats: true) { [weak self] _ in
            self?.fetchRate()
        }
    }

    private func fetchRate() {
        ExchangeRateService.shared.fetchUSDtoBRL { [weak self] result in
            DispatchQueue.main.async {
                switch result {
                case .success(let rate): self?.updateDisplay(rate: rate)
                case .failure: self?.statusItem.button?.title = "$ --"
                }
            }
        }
    }

    private func updateDisplay(rate: ExchangeRate) {
        let arrow = rate.variation > 0 ? "▲" : rate.variation < 0 ? "▼" : "="
        statusItem.button?.title = String(format: "$%.2f %@", rate.buy, arrow)

        let menu = NSMenu()
        menu.addItem(NSMenuItem(title: String(format: "Buy:  R$ %.4f", rate.buy), action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: String(format: "Sell: R$ %.4f", rate.sell), action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem(title: String(format: "Change: %@%.2f%%", rate.variation >= 0 ? "+" : "", rate.variation), action: nil, keyEquivalent: ""))
        menu.addItem(NSMenuItem.separator())
        addMenuItem(to: menu, title: "Refresh", action: #selector(refreshClicked), key: "r")
        menu.addItem(NSMenuItem.separator())
        addMenuItem(to: menu, title: "Quit", action: #selector(quitClicked), key: "q")
        statusItem.menu = menu
    }

    private func addMenuItem(to menu: NSMenu, title: String, action: Selector, key: String) {
        let item = NSMenuItem(title: title, action: action, keyEquivalent: key)
        item.target = self
        menu.addItem(item)
    }

    @objc private func refreshClicked() {
        statusItem.button?.title = "$ ..."
        fetchRate()
    }

    @objc private func quitClicked() {
        NSApplication.shared.terminate(nil)
    }
}

// MARK: - Entry Point

let app = NSApplication.shared
app.setActivationPolicy(.accessory)
let delegate = DolarMenuBarApp()
app.delegate = delegate
app.run()
