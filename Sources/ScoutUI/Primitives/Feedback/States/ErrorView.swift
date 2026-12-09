//
// Copyright 2025 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import CloudKit
import Foundation
import SwiftUI

struct ErrorView: View {
    private enum Presentation: Equatable {
        case generic
        case offline
        case iCloudUnavailable(container: String)
    }

    let description: Text
    let retry: (() async -> Void)?
    private var presentation = Presentation.generic

    @State private var isRetrying = false

    init(description: Text, retry: (() async -> Void)?) {
        self.description = description
        self.retry = retry
    }

    init(error: Error, cloudContainer: String? = nil, retry: (() async -> Void)?) {
        self.init(description: error.localizedDescription, retry: retry)

        let failure = error as NSError
        let failures = [failure, failure.userInfo[NSUnderlyingErrorKey] as? NSError].compactMap { $0 }

        if failures.contains(where: { $0.domain == NSURLErrorDomain && $0.code == URLError.notConnectedToInternet.rawValue }) {
            presentation = .offline
        } else if let cloudContainer, failures.contains(where: { $0.domain == CKErrorDomain && $0.code == CKError.serviceUnavailable.rawValue }) {
            presentation = .iCloudUnavailable(container: cloudContainer)
        }
    }

    var body: some View {
        switch presentation {
        case .offline:
            OfflineScreen {
                if let retry {
                    retryControl(retry)
                }
            }
        case .iCloudUnavailable(let container):
            ICloudUnavailableView(container: container) {
                if let retry {
                    retryControl(retry)
                }
            }
        case .generic:
            genericError
        }
    }

    private var genericError: some View {
        VStack(spacing: .space16) {
            Spacer()

            Image(systemName: "exclamationmark.triangle")
                .font(.book(size: 48))
                .foregroundStyle(Color.textCaution)

            Text(verbatim: "An error occurred")
                .font(.scoutHeadline)

            description
                .font(.scoutBody)
                .multilineTextAlignment(.center)

            if let retry {
                retryControl(retry).padding(.space8)
            }

            Spacer()
        }
        .lineSpacing(4)
        .padding(.horizontal)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
    }

    private func retryControl(_ retry: @escaping () async -> Void) -> some View {
        ZStack {
            retryButton(retry)

            if isRetrying {
                RingIndicator(size: 22)
            }
        }
    }

    @ViewBuilder
    private func retryButton(_ retry: @escaping () async -> Void) -> some View {
        let button = Button {
            isRetrying = true
            Task {
                await retry()
                isRetrying = false
            }
        } label: {
            Text(verbatim: presentation == .offline ? "Try again" : "Retry")
        }

        Group {
            switch presentation {
            case .offline:
                button.buttonStyle(ErrorActionButtonStyle(role: .secondary))
            case .iCloudUnavailable:
                button.buttonStyle(ErrorActionButtonStyle(role: .primary))
            case .generic:
                button.buttonStyle(.prominent)
            }
        }
        .opacity(isRetrying ? 0 : 1)
        .disabled(isRetrying)
    }
}

extension ErrorView {
    init(description: String, retry: (() async -> Void)?) {
        self.init(description: Text(verbatim: description), retry: retry)
    }
}

#Preview("ErrorView") {
    ErrorView(
        description: "This is a sample error message that is intentionally made very long "
            + "to test how the ErrorView handles multiline text display. "
            + "It should properly wrap and be readable without any issues.",
        retry: {}
    )
}
