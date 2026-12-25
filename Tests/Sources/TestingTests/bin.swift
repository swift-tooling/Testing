import Testing

@main
enum TestingTestMain {
    static func main() async {
        await TestCLI.run(
            TestSuite("testing", title: "Testing") {
                RunnerTests.suite
                ExpectTests.suite
                ReportTests.suite
                CommandLineTests.suite
                CoverageTests.suite
            }
        )
    }
}
