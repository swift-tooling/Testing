import Foundation

public extension Expect {
    static func contains(
        _ actual: String,
        _ expected: String,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        guard actual.contains(expected) else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "string did not contain the text",
                actual: actual,
                expected: "containing \(expected)",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }

    static func doesNotContain(
        _ actual: String,
        _ expected: String,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        guard !actual.contains(expected) else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "string contained the text",
                actual: actual,
                expected: "not containing \(expected)",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }

    static func matches(
        _ actual: String,
        pattern: String,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        guard actual.range(of: pattern, options: .regularExpression) != nil else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "string did not match the pattern",
                actual: actual,
                expected: "matching \(pattern)",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }

    static func hasPrefix(
        _ actual: String,
        _ expected: String,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        guard actual.hasPrefix(expected) else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "string did not have the prefix",
                actual: actual,
                expected: "prefix \(expected)",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }

    @discardableResult
    static func hasPrefix(
        _ actual: String?,
        _ expected: String,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws -> String {
        let actual = try notNil(
            actual,
            label,
            fileID: fileID,
            filePath: filePath,
            line: line,
            column: column
        )

        try hasPrefix(
            actual,
            expected,
            label,
            fileID: fileID,
            filePath: filePath,
            line: line,
            column: column
        )

        return actual
    }
}
