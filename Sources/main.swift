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
                let rate = ExchangeRate(buy: bid, sell: ask, variation: pct)
                completion(.success(rate))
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
    private let refreshInterval: TimeInterval = 300 // 5 minutes

    func applicationDidFinishLaunching(_ notification: Notification) {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        statusItem.button?.title = "USD ..."

        buildMenu()
        fetchRate()
        startTimer()
    }

    private func buildMenu() {
        let menu = NSMenu()

        let refreshItem = NSMenuItem(title: "Atualizar agora", action: #selector(refreshClicked), keyEquivalent: "r")
        refreshItem.target = self
        menu.addItem(refreshItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Sair", action: #selector(quitClicked), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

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
                case .success(let rate):
                    self?.updateDisplay(rate: rate)
                case .failure:
                    self?.statusItem.button?.title = "USD ⚠️"
                }
            }
        }
    }

    private func updateDisplay(rate: ExchangeRate) {
        let arrow: String
        if rate.variation > 0 {
            arrow = "▲"
        } else if rate.variation < 0 {
            arrow = "▼"
        } else {
            arrow = "="
        }

        let formatted = String(format: "US$ %.2f %@ %.1f%%", rate.buy, arrow, abs(rate.variation))
        statusItem.button?.title = formatted

        // Update menu with details
        let menu = NSMenu()

        let buyItem = NSMenuItem(title: String(format: "Compra: R$ %.4f", rate.buy), action: nil, keyEquivalent: "")
        let sellItem = NSMenuItem(title: String(format: "Venda:  R$ %.4f", rate.sell), action: nil, keyEquivalent: "")
        let varItem = NSMenuItem(title: String(format: "Variacao: %@%.2f%%", rate.variation >= 0 ? "+" : "", rate.variation), action: nil, keyEquivalent: "")

        menu.addItem(buyItem)
        menu.addItem(sellItem)
        menu.addItem(varItem)
        menu.addItem(NSMenuItem.separator())

        let refreshItem = NSMenuItem(title: "Atualizar agora", action: #selector(refreshClicked), keyEquivalent: "r")
        refreshItem.target = self
        menu.addItem(refreshItem)

        menu.addItem(NSMenuItem.separator())

        let quitItem = NSMenuItem(title: "Sair", action: #selector(quitClicked), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        statusItem.menu = menu
    }

    @objc private func refreshClicked() {
        statusItem.button?.title = "USD ..."
        fetchRate()
    }

    @objc private func quitClicked() {
        NSApplication.shared.terminate(nil)
    }
}

// MARK: - Entry Point

let app = NSApplication.shared
app.setActivationPolicy(.accessory) // Hide from dock
let delegate = DolarMenuBarApp()
app.delegate = delegate
app.run()
