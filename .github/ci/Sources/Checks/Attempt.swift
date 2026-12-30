import Foundation

enum Attempt: String, CaseIterable {
    case first, second, third

    // An attempt can finish without a runner. A successful job status alone also
    // covers failures tolerated by continue-on-error, so require a real step outcome.
    static func verify(_ checks: [String: Check]) throws {
        for attempt in allCases {
            let name = attempt.rawValue

            guard let check = checks[name], check.result != .skipped else {
                throw Failure("Missing \(name) attempt.")
            }

            let outcome = check.outputs?["outcome"] ?? ""

            switch outcome {
            case CheckStatus.success.rawValue:
                guard check.result == .success else {
                    throw Failure("The \(name) attempt did not finish successfully (\(check.result.rawValue)).")
                }

                return
            case "", CheckStatus.skipped.rawValue, FailureKind.infrastructure.rawValue:
                print("The \(name) attempt returned no verdict (\(check.result.rawValue)).")
            default:
                throw Failure("The \(name) attempt failed (\(outcome)). To retry, re-run the \(name) job.")
            }
        }

        throw Failure("No runner completed this check in three attempts.")
    }
}
