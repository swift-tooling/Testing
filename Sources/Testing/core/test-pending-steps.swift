import Foundation

/// Steps made while a test runs. A step list belongs in the test's step form;
/// written in a plain body it only makes values nobody runs, and the test
/// would pass without testing anything. The runner fails such a test.
public final class TestPendingSteps: @unchecked Sendable {
    @TaskLocal public static var current: TestPendingSteps?

    private let lock = NSLock()
    private var names: [String] = []

    public init() {}

    public func made(
        _ name: String
    ) {
        lock.withLock { names.append(name) }
    }

    /// The last `count` steps became part of a test.
    public func adopted(
        _ count: Int
    ) {
        lock.withLock { names.removeLast(min(count, names.count)) }
    }

    public var unrun: [String] {
        lock.withLock { names }
    }
}
