import SwiftUI
import UIKit

/// Genuine Apple Custom Keyboard Extension entry point.
/// Respects all iOS keyboard extension constraints: no AccessibilityService,
/// strict secure-field blocking, graceful handling of unavailable document context or Open Access.
public final class KeyboardViewController: UIInputViewController {
    private var viewModel: KeyboardViewModel?
    private var hostingController: UIHostingController<KeyboardRootView>?
    private var proxyAdapter: DocumentProxyAdapter?

    public override func viewDidLoad() {
        super.viewDidLoad()

        // Returns nil instead of crashing (the old code called fatalError) if the proxy is
        // accessed after the controller has been released, e.g. by a late AI result.
        let adapter = DocumentProxyAdapter { [weak self] in
            self?.textDocumentProxy
        }
        self.proxyAdapter = adapter

        let vm = KeyboardViewModel(
            proxy: adapter,
            hasFullAccess: self.hasFullAccess,
            needsInputModeSwitchKey: self.needsInputModeSwitchKey
        )
        vm.onAdvanceInputMode = { [weak self] in
            self?.advanceToNextInputMode()
        }
        self.viewModel = vm

        let rootView = KeyboardRootView(viewModel: vm)
        let hosting = UIHostingController(rootView: rootView)
        // Let the keyboard height follow the SwiftUI content, so the AI preview bar
        // gets room when it appears instead of squeezing or clipping the keys.
        hosting.sizingOptions = [.intrinsicContentSize]
        hosting.view.translatesAutoresizingMaskIntoConstraints = false
        hosting.view.backgroundColor = .clear

        addChild(hosting)
        view.addSubview(hosting.view)
        NSLayoutConstraint.activate([
            hosting.view.leadingAnchor.constraint(equalTo: view.leadingAnchor),
            hosting.view.trailingAnchor.constraint(equalTo: view.trailingAnchor),
            hosting.view.topAnchor.constraint(equalTo: view.topAnchor),
            hosting.view.bottomAnchor.constraint(equalTo: view.bottomAnchor)
        ])
        hosting.didMove(toParent: self)
        self.hostingController = hosting
    }

    public override func viewWillAppear(_ animated: Bool) {
        super.viewWillAppear(animated)
        viewModel?.reloadSettings()
        viewModel?.hasFullAccess = self.hasFullAccess
        viewModel?.needsInputModeSwitchKey = self.needsInputModeSwitchKey
        viewModel?.refreshContext()
    }

    public override func viewWillDisappear(_ animated: Bool) {
        super.viewWillDisappear(animated)
        // Don't keep a network request running (or show its stale result) once the keyboard is gone.
        if viewModel?.isAIBusy == true {
            viewModel?.cancelAIResult()
        }
    }

    public override func textDidChange(_ textInput: UITextInput?) {
        super.textDidChange(textInput)
        viewModel?.refreshContext()
    }
}
