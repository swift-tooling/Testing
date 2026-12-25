public extension Expect {
    static func greaterThan<Value: Comparable>(
        _ actual: Value,
        _ expected: Value,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        guard actual > expected else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "value was not greater than the bound",
                actual: String(describing: actual),
                expected: "> \(expected)",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }

    static func greaterThanOrEqual<Value: Comparable>(
        _ actual: Value,
        _ expected: Value,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        guard actual >= expected else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "value was below the lower bound",
                actual: String(describing: actual),
                expected: ">= \(expected)",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }

    static func lessThan<Value: Comparable>(
        _ actual: Value,
        _ expected: Value,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        guard actual < expected else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "value was not less than the bound",
                actual: String(describing: actual),
                expected: "< \(expected)",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }

    static func lessThanOrEqual<Value: Comparable>(
        _ actual: Value,
        _ expected: Value,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        guard actual <= expected else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "value was above the upper bound",
                actual: String(describing: actual),
                expected: "<= \(expected)",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }

    static func inRange<Value: Comparable>(
        _ actual: Value,
        _ expected: ClosedRange<Value>,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        guard expected.contains(actual) else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "value was outside the range",
                actual: String(describing: actual),
                expected: "\(expected.lowerBound)...\(expected.upperBound)",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }

    static func approximatelyEqual(
        _ actual: Double,
        _ expected: Double,
        tolerance: Double,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        guard abs(actual - expected) <= tolerance else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "value was outside the tolerance",
                actual: String(describing: actual),
                expected: "\(expected) ± \(tolerance)",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }
}
