//
// Copyright 2025 Mikhail Kasianov
//
// Use of this source code is governed by an MIT-style
// license that can be found in the LICENSE file or at
// https://opensource.org/licenses/MIT.

import Foundation
import SwiftUI

struct ErrorView: View {
    let description: Text
    let retry: (() async -> Void)?
    private var isOffline = false

    @State private var isRetrying = false

    init(description: Text, retry: (() async -> Void)?) {
        self.description = description
        self.retry = retry
    }

    init(error: Error, retry: (() async -> Void)?) {
        self.init(description: error.localizedDescription, retry: retry)

        let failure = error as NSError
        let cause = failure.userInfo[NSUnderlyingErrorKey] as? NSError ?? failure
        isOffline = cause.domain == NSURLErrorDomain && cause.code == URLError.notConnectedToInternet.rawValue
    }

    var body: some View {
        if isOffline {
            OfflineScreen {
                if let retry {
                    retryControl(retry)
                }
            }
        } else {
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
            Text(verbatim: isOffline ? "Try again" : "Retry")
        }

        Group {
            if isOffline {
                button.buttonStyle(ErrorActionButtonStyle(role: .secondary))
            } else {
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
