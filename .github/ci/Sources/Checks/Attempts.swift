import Foundation

// An attempt can finish without a runner. A successful job status alone also
// covers failures tolerated by continue-on-error, so require a real step outcome.
func verifyAttempts(_ checks: [String: Check]) throws {
    for name in ["first", "second", "third"] {
        guard let check = checks[name], check.result != "skipped" else {
            throw Failure("Missing \(name) attempt.")
        }

        let outcome = check.outputs?["outcome"] ?? ""

        switch outcome {
        case "success":
            guard check.result == "success" else {
                throw Failure("The \(name) attempt did not finish successfully (\(check.result)).")
            }

            return
        case "", "skipped", "infrastructure":
            print("The \(name) attempt returned no verdict (\(check.result)).")
        default:
            throw Failure("The \(name) attempt failed (\(outcome)). To retry, re-run the \(name) job.")
        }
    }

    throw Failure("No runner completed this check in three attempts.")
}
