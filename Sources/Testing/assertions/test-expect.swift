public enum Expect {}

// Every assertion takes an optional label and records where it was written.

public extension Expect {
    static func equal<Value: Equatable>(
        _ actual: Value,
        _ expected: Value,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        guard actual == expected else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "values were not equal",
                actual: String(describing: actual),
                expected: String(describing: expected),
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }

    static func notEqual<Value: Equatable>(
        _ actual: Value,
        _ expected: Value,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        guard actual != expected else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "values were unexpectedly equal",
                actual: String(describing: actual),
                expected: "not \(expected)",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }

    static func identical(
        _ actual: AnyObject,
        _ expected: AnyObject,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        guard actual === expected else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "references were not identical",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }

    static func `true`(
        _ actual: Bool,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        guard actual else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "condition was false",
                actual: "false",
                expected: "true",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }

    static func `false`(
        _ actual: Bool,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        guard !actual else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "condition was true",
                actual: "true",
                expected: "false",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }

    @discardableResult
    static func notNil<Value>(
        _ actual: Value?,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws -> Value {
        guard let actual else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "value was nil",
                actual: "nil",
                expected: "a value",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }

        return actual
    }

    static func isNil<Value>(
        _ actual: Value?,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        if let actual {
            throw TestFlowAssertionFailure(
                label: label,
                message: "value was not nil",
                actual: String(describing: actual),
                expected: "nil",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }
}
