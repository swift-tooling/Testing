import Testing

enum ExpectTests {
    private enum Refusal: Error, Equatable { case one, two }

    /// The failure `body` throws.
    private static func failure(
        _ body: () throws -> Void
    ) throws -> TestFlowAssertionFailure {
        try Expect.throwsError(TestFlowAssertionFailure.self, operation: body)
    }

    static let suite = TestSuite("expect") {
        Test("every-failure-knows-its-line") {
            let line = UInt(#line)
            let failures = try [
                failure { try Expect.equal(1, 2) },
                failure { try Expect.equal(1, 2, "labelled") },
                failure { try Expect.true(false, "x") },
                failure { try Expect.notNil(Int?.none, "x") },
                failure { try Expect.contains("abc", "z", "x") },
                failure { try Expect.contains([1, 2], 3, "x") },
                failure { try Expect.throwsError("x") {} },
                failure { try Expect.doesNotThrow("x") { throw Refusal.one } },
                failure { _ = try Expect.hasPrefix(String?.none, "a", "x") },
            ]
            for (index, failure) in failures.enumerated() {
                try Expect.equal(failure.sourceLocation?.line, line + 2 + UInt(index), failure.summary)
            }
        }

        Test("the-label-leads-the-message") {
            try Expect.equal(failure { try Expect.equal(1, 2, "sum") }.summary, "sum: values were not equal")
            try Expect.equal(failure { try Expect.equal(1, 2) }.summary, "values were not equal")
        }

        Test("collections-list-their-elements") {
            try Expect.equal(failure { try Expect.contains(["a", "b"], "c") }.actual, "[a, b]")
            try Expect.containsOrdered([1, 2, 3], [1, 3])
            try Expect.equal(failure { try Expect.containsOrdered([1, 2, 3], [3, 1]) }.expected, "[3, 1]")
        }

        Test("an-exact-error") {
            try Expect.throwsError(Refusal.one) { throw Refusal.one }
            try Expect.equal(failure { try Expect.throwsError(Refusal.one) { throw Refusal.two } }.actual, "two")
            try Expect.equal(Expect.throwsError(Refusal.self) { throw Refusal.two }, .two)
        }
    }
}
