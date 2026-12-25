public extension Expect {
    static func throwsError(
        _ label: String,
        _ operation: () throws -> Void,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        do {
            try operation()
        } catch {
            return
        }

        throw TestFlowAssertionFailure(
            label: label,
            message: "operation did not throw",
            actual: "completed",
            expected: "a thrown error",
            sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
        )
    }

    @discardableResult
    static func throwsError<Failure: Error>(
        _ type: Failure.Type,
        _ label: String? = nil,
        operation: () throws -> Void,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws -> Failure {
        do {
            try operation()
        } catch let error as Failure {
            return error
        } catch {
            throw TestFlowAssertionFailure(
                label: label,
                message: "operation threw another error type",
                actual: String(describing: error),
                expected: String(describing: type),
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }

        throw TestFlowAssertionFailure(
            label: label,
            message: "operation did not throw",
            actual: "completed",
            expected: String(describing: type),
            sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
        )
    }

    /// The operation throws exactly this error.
    static func throwsError<Failure: Error & Equatable>(
        _ expected: Failure,
        _ label: String? = nil,
        operation: () throws -> Void,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        do {
            try operation()
        } catch let error as Failure where error == expected {
            return
        } catch {
            throw TestFlowAssertionFailure(
                label: label,
                message: "operation threw another error",
                actual: String(describing: error),
                expected: String(describing: expected),
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }

        throw TestFlowAssertionFailure(
            label: label,
            message: "operation did not throw",
            actual: "completed",
            expected: String(describing: expected),
            sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
        )
    }

    static func doesNotThrow(
        _ label: String,
        _ operation: () throws -> Void,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) throws {
        do {
            try operation()
        } catch {
            throw TestFlowAssertionFailure(
                label: label,
                message: "operation threw",
                actual: String(describing: error),
                expected: "no error",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }

    static func throwsError(
        _ label: String,
        _ operation: () async throws -> Void,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) async throws {
        do {
            try await operation()
        } catch {
            return
        }

        throw TestFlowAssertionFailure(
            label: label,
            message: "operation did not throw",
            actual: "completed",
            expected: "a thrown error",
            sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
        )
    }

    @discardableResult
    static func throwsError<Failure: Error>(
        _ type: Failure.Type,
        _ label: String? = nil,
        operation: () async throws -> Void,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) async throws -> Failure {
        do {
            try await operation()
        } catch let error as Failure {
            return error
        } catch {
            throw TestFlowAssertionFailure(
                label: label,
                message: "operation threw another error type",
                actual: String(describing: error),
                expected: String(describing: type),
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }

        throw TestFlowAssertionFailure(
            label: label,
            message: "operation did not throw",
            actual: "completed",
            expected: String(describing: type),
            sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
        )
    }

    /// The operation throws exactly this error.
    static func throwsError<Failure: Error & Equatable>(
        _ expected: Failure,
        _ label: String? = nil,
        operation: () async throws -> Void,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) async throws {
        do {
            try await operation()
        } catch let error as Failure where error == expected {
            return
        } catch {
            throw TestFlowAssertionFailure(
                label: label,
                message: "operation threw another error",
                actual: String(describing: error),
                expected: String(describing: expected),
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }

        throw TestFlowAssertionFailure(
            label: label,
            message: "operation did not throw",
            actual: "completed",
            expected: String(describing: expected),
            sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
        )
    }

    static func doesNotThrow(
        _ label: String,
        _ operation: () async throws -> Void,
        fileID: String = #fileID,
        filePath: String = #filePath,
        line: UInt = #line,
        column: UInt = #column
    ) async throws {
        do {
            try await operation()
        } catch {
            throw TestFlowAssertionFailure(
                label: label,
                message: "operation threw",
                actual: String(describing: error),
                expected: "no error",
                sourceLocation: .init(fileID: fileID, filePath: filePath, line: line, column: column)
            )
        }
    }
}
