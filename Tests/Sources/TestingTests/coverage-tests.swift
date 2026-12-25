import Testing

enum CoverageTests {
    private static let rules: [TestFlowCoverage] = [
        .init(["Sources/A/"], tags: ["a"]),
        .init(["Sources/B/"], tags: ["a", "b"]),
        .init(["../Other/"], tags: ["other"]),
        .everything(["Package.swift"]),
    ]

    private static func select(
        _ paths: String...
    ) -> TestFlowChangeSelection {
        TestFlowCoverage.select(changed: paths, rules: rules)
    }

    static let suite = TestSuite("coverage") {
        Test("changed-paths-pick-their-tags") {
            try Expect.equal(select(), .nothing)
            try Expect.equal(
                select("Sources/A/x.swift", "Sources/B/y.swift"),
                .tags(["a", "b"], reasons: [
                    .init(path: "Sources/A/x.swift", tags: ["a"]),
                    .init(path: "Sources/B/y.swift", tags: ["a", "b"]),
                ])
            )
            try Expect.equal(select("../Other/z.swift"), .tags(["other"], reasons: [.init(path: "../Other/z.swift", tags: ["other"])]))
        }

        Test("what-no-rule-covers-runs-everything") {
            try Expect.equal(select("Sources/A/x.swift", "README.md"), .everything(because: "README.md"))
            try Expect.equal(select("Package.swift"), .everything(because: "Package.swift"))
            try Expect.equal(select("Sources/AB/x.swift"), .everything(because: "Sources/AB/x.swift"), "a prefix is a folder, not a name start")
            try Expect.equal(select("../elsewhere/y.swift"), .nothing, "outside the root and not named")
            try Expect.equal(TestFlowCoverage.select(changed: ["x"], rules: []), .everything(because: "the suite declares no coverage"))
        }
    }
}
