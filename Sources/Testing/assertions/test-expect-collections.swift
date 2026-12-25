public extension Expect {
    static func count<Values: Collection>(
        _ actual: Values,
        _ expected: Int,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        guard actual.count == expected else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "collection count differed",
                actual: String(actual.count),
                expected: String(expected),
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }

    static func isEmpty<Values: Collection>(
        _ actual: Values,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        guard actual.isEmpty else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "collection was not empty",
                actual: "\(actual.count) elements: \(listed(actual))",
                expected: "no elements",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }

    static func notEmpty<Values: Collection>(
        _ actual: Values,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        guard !actual.isEmpty else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "collection was empty",
                actual: "no elements",
                expected: "at least one element",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }

    static func contains<Element: Equatable>(
        _ actual: [Element],
        _ expected: Element,
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        guard actual.contains(expected) else {
            throw TestFlowAssertionFailure(
                label: label,
                message: "collection did not contain the element",
                actual: listed(actual),
                expected: String(describing: expected),
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }

    static func containsOrdered<Element: Equatable>(
        _ actual: [Element],
        _ expected: [Element],
        _ label: String? = nil,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        var rest = actual[...]

        for element in expected {
            guard let index = rest.firstIndex(of: element) else {
                throw TestFlowAssertionFailure(
                    label: label,
                    message: "collection did not contain \(element) in order",
                    actual: listed(actual),
                    expected: listed(expected),
                    sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
                )
            }

            rest = rest[actual.index(after: index)...]
        }
    }
}

private extension Expect {
    static func listed<Values: Collection>(
        _ values: Values
    ) -> String {
        "[" + values.map { String(describing: $0) }.joined(separator: ", ") + "]"
    }
}
