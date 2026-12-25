@_spi(Testing) import Testing

enum CommandLineTests {
    private static func run(
        _ arguments: String...
    ) async -> (status: Int32, text: String) {
        let output = BufferedTestTextOutput()
        let status = await TestCLI.execute(
            options: [.init("--path", value: .required("file"), help: "a file"), .init("--since", value: .optional("ref"), help: "a ref")],
            arguments: ["t"] + arguments,
            output: output
        ) { arguments in
            [TestSuite("root", title: "Root") {
                TestSuite("report") { Test("lines") { try Expect.true(true) } }
                Test("alpha", tags: ["fast"]) { try Expect.true(true) }
                Test("beta") { try Expect.equal(arguments.value("--path"), "x", "the option") }
            }]
        }
        return (status, await output.rendered())
    }

    static let suite = TestSuite("command-line") {
        Test("status") {
            try Expect.equal(await run("--path", "x").status, 0)
            try Expect.equal(await run().status, 1, "beta fails")
            try Expect.equal(await run("alpha").status, 0)
        }

        Test("a-selection-of-nothing-fails") {
            for arguments in [["--tag", "typo"], ["--match", "zzz"]] {
                let result = await run(arguments[0], arguments[1])
                try Expect.equal(result.status, 1, arguments[0])
                try Expect.contains(result.text, "no tests ran", arguments[0])
            }
        }

        Test("mistakes-are-usage-errors") {
            for (argument, message) in [
                ("--fail-fats", "Did you mean --fail-fast?"),
                ("--tag", "--tag needs a value"),
                ("--plain=1", "takes no value"),
                ("alpah", "Did you mean alpha?"),
                ("repotr", "Did you mean report?"),
            ] {
                let result = await run(argument)
                try Expect.equal(result.status, 2, argument)
                try Expect.contains(result.text, message, argument)
            }
            try Expect.equal(await run("--tag", "--verbose").status, 2, "an option is not a value")
        }

        Test("values") {
            let options = [TestOption("--since", value: .optional("ref"), help: "")]
            let bare = try TestArguments(parsing: ["--since", "alpha"], options: options)
            try Expect.equal(bare.value("--since"), "")
            try Expect.equal(bare.names, ["alpha"], "the word after an optional value stays a name")
            try Expect.equal(try TestArguments(parsing: ["--since=HEAD~2"], options: options).value("--since"), "HEAD~2")
            try Expect.equal(try TestArguments(parsing: ["-t", "a", "--tag=b"]).values("--tag"), ["a", "b"])
        }

        Test("list-and-help") {
            try Expect.equal(await run("--list", "--tag", "fast").text, "alpha\n")
            try Expect.contains(await run("--help").text, "--path <file>")
            try Expect.equal(await run("help").text, await run("--help").text)
        }

        Test("a-failure-says-how-to-run-it-again") {
            try Expect.matches(await run().text, pattern: "rerun: .+ beta\n")
        }
    }
}
