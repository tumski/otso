import AppKit
import SwiftUI
import Combine
import ServiceManagement

@MainActor
final class AppDelegate: NSObject, NSApplicationDelegate {
    private var statusItem: NSStatusItem!
    private var viewModel: AppViewModel!
    private var cancellables = Set<AnyCancellable>()

    func applicationDidFinishLaunching(_ notification: Notification) {
        viewModel = AppViewModel()
        setupStatusBar()
        setupStateObserver()

        Task {
            await viewModel.initialize()
        }
    }

    private func setupStatusBar() {
        statusItem = NSStatusBar.system.statusItem(withLength: NSStatusItem.variableLength)
        updateStatusBarIcon(for: .idle)
        updateMenu()
    }

    private func setupStateObserver() {
        viewModel.$state
            .receive(on: DispatchQueue.main)
            .sink { [weak self] state in
                self?.updateStatusBarIcon(for: state)
                self?.updateMenu()
            }
            .store(in: &cancellables)

        viewModel.$selectedModel
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateMenu()
            }
            .store(in: &cancellables)

        viewModel.$isModelLoaded
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateMenu()
            }
            .store(in: &cancellables)

        viewModel.$selectedLanguage
            .receive(on: DispatchQueue.main)
            .sink { [weak self] _ in
                self?.updateMenu()
            }
            .store(in: &cancellables)
    }

    private func updateStatusBarIcon(for state: AppState) {
        guard let button = statusItem.button else { return }

        let symbolName: String
        var symbolConfig = NSImage.SymbolConfiguration(pointSize: 16, weight: .regular)

        switch state {
        case .idle:
            symbolName = "mic"
        case .recording:
            symbolName = "mic.fill"
            symbolConfig = symbolConfig.applying(.init(paletteColors: [.systemRed]))
        case .processing:
            symbolName = "ellipsis.circle"
        }

        if let image = NSImage(systemSymbolName: symbolName, accessibilityDescription: "Otso") {
            let configured = image.withSymbolConfiguration(symbolConfig)
            button.image = configured
        }
    }

    private func updateMenu() {
        let menu = NSMenu()

        // Status header
        let statusItem = NSMenuItem(title: statusText, action: nil, keyEquivalent: "")
        statusItem.isEnabled = false
        menu.addItem(statusItem)

        menu.addItem(NSMenuItem.separator())

        // Record/Stop action
        let recordTitle = viewModel.state == .recording ? "Stop Recording" : "Start Recording"
        let recordItem = NSMenuItem(title: recordTitle, action: #selector(toggleRecording), keyEquivalent: "")
        recordItem.target = self
        recordItem.isEnabled = viewModel.state != .processing && viewModel.isModelLoaded
        menu.addItem(recordItem)

        // Keyboard shortcut hint
        let shortcutItem = NSMenuItem(title: "⌘⇧O to toggle", action: nil, keyEquivalent: "")
        shortcutItem.isEnabled = false
        menu.addItem(shortcutItem)

        menu.addItem(NSMenuItem.separator())

        // Model selection submenu
        let modelMenu = NSMenu()
        for model in WhisperModel.allCases {
            let modelItem = NSMenuItem(title: "\(model.displayName) (\(model.sizeDescription))", action: #selector(selectModel(_:)), keyEquivalent: "")
            modelItem.target = self
            modelItem.representedObject = model
            modelItem.state = model == viewModel.selectedModel ? .on : .off
            modelMenu.addItem(modelItem)
        }
        let modelMenuItem = NSMenuItem(title: "Model", action: nil, keyEquivalent: "")
        modelMenuItem.submenu = modelMenu
        menu.addItem(modelMenuItem)

        // Language selection submenu
        let languageMenu = NSMenu()
        for language in Language.allCases {
            let languageItem = NSMenuItem(title: language.displayName, action: #selector(selectLanguage(_:)), keyEquivalent: "")
            languageItem.target = self
            languageItem.representedObject = language
            languageItem.state = language == viewModel.selectedLanguage ? .on : .off
            languageMenu.addItem(languageItem)
        }
        let languageMenuItem = NSMenuItem(title: "Language", action: nil, keyEquivalent: "")
        languageMenuItem.submenu = languageMenu
        menu.addItem(languageMenuItem)

        menu.addItem(NSMenuItem.separator())

        // Permissions
        let permissionsMenu = NSMenu()

        let micItem = NSMenuItem(title: "Microphone Access", action: #selector(requestMicrophoneAccess), keyEquivalent: "")
        micItem.target = self
        permissionsMenu.addItem(micItem)

        let accessibilityItem = NSMenuItem(title: "Accessibility Access", action: #selector(openAccessibilitySettings), keyEquivalent: "")
        accessibilityItem.target = self
        permissionsMenu.addItem(accessibilityItem)

        let permissionsMenuItem = NSMenuItem(title: "Permissions", action: nil, keyEquivalent: "")
        permissionsMenuItem.submenu = permissionsMenu
        menu.addItem(permissionsMenuItem)

        menu.addItem(NSMenuItem.separator())

        // Launch at Login toggle
        let launchAtLoginItem = NSMenuItem(title: "Launch at Login", action: #selector(toggleLaunchAtLogin), keyEquivalent: "")
        launchAtLoginItem.target = self
        launchAtLoginItem.state = isLaunchAtLoginEnabled ? .on : .off
        menu.addItem(launchAtLoginItem)

        menu.addItem(NSMenuItem.separator())

        // Quit
        let quitItem = NSMenuItem(title: "Quit Otso", action: #selector(quitApp), keyEquivalent: "q")
        quitItem.target = self
        menu.addItem(quitItem)

        self.statusItem.menu = menu
    }

    private var statusText: String {
        switch viewModel.state {
        case .idle:
            if viewModel.isModelLoaded {
                return "Ready"
            } else {
                return "Loading model..."
            }
        case .recording:
            return "Recording..."
        case .processing:
            return "Transcribing..."
        }
    }

    @objc private func toggleRecording() {
        Task {
            await viewModel.toggleRecording()
        }
    }

    @objc private func selectModel(_ sender: NSMenuItem) {
        guard let model = sender.representedObject as? WhisperModel else { return }
        Task {
            await viewModel.selectModel(model)
        }
    }

    @objc private func selectLanguage(_ sender: NSMenuItem) {
        guard let language = sender.representedObject as? Language else { return }
        viewModel.selectLanguage(language)
        updateMenu()
    }

    @objc private func requestMicrophoneAccess() {
        Task {
            await viewModel.requestMicrophoneAccess()
        }
    }

    @objc private func openAccessibilitySettings() {
        let url = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Accessibility")!
        NSWorkspace.shared.open(url)
    }

    @objc private func toggleLaunchAtLogin() {
        do {
            if isLaunchAtLoginEnabled {
                try SMAppService.mainApp.unregister()
            } else {
                try SMAppService.mainApp.register()
            }
            updateMenu()
        } catch {
            // Show error to user
            let alert = NSAlert()
            alert.messageText = "Launch at Login"
            alert.informativeText = "Failed to update login item: \(error.localizedDescription)"
            alert.alertStyle = .warning
            alert.runModal()
        }
    }

    private var isLaunchAtLoginEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    @objc private func quitApp() {
        NSApplication.shared.terminate(nil)
    }
}
