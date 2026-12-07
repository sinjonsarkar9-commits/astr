import SwiftUI

/// Root SwiftUI keyboard view rendered inside both UIInputViewController and the in-app Keyboard Preview.
public struct KeyboardRootView: View {
    @ObservedObject private var viewModel: KeyboardViewModel

    public init(viewModel: KeyboardViewModel) {
        self.viewModel = viewModel
    }

    public var body: some View {
        let palette = viewModel.palette

        VStack(spacing: 2) {
            AIToolbarView(viewModel: viewModel)
            AIResultPreviewBar(viewModel: viewModel)

            switch viewModel.activeMode {
            case .english:
                EnglishKeyboardView(viewModel: viewModel)
            case .banglish:
                BanglishKeyboardView(viewModel: viewModel)
            }
        }
        .background(palette.keyboardBackground)
        .preferredColorScheme(.dark)
    }
}
