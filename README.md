[![GitHub Actions CI](https://github.com/Cuis-Smalltalk/setup-cuis/actions/workflows/ci.yml/badge.svg)](https://github.com/Cuis-Smalltalk/setup-cuis/actions/workflows/ci.yml)

# Setup Cuis for GitHub Actions

This action installs [cuisenv](https://github.com/Cuis-Smalltalk/cuisenv) and the [Cuis Smalltalk](https://cuis.st) of your project, and adds the `cuis` and `cuisenv` commands to the PATH. It runs on Linux X64 and ARM64, macOS ARM64 (Apple Silicon) and Windows X64 runners.

# Usage

```yaml
- uses: Cuis-Smalltalk/setup-cuis@v1
  with:
    # Branch, tag or full commit hash of Cuis-Smalltalk-Dev. Default: the one in .cuis-version or, without that file, the latest
    # A commit hash must be the full one: short hashes cannot be fetched.
    ref: BaseForCuis7.10
    # Version of cuisenv. Default: the latest
    cuisenv-version: 0.6.0
```

It goes after `actions/checkout`, which cleans the workspace where Cuis is installed.

## The `cuis` command

`cuis` opens the Cuis of the project without a window and passes it its arguments. Like `cuisenv`, it works from bash on every runner and from PowerShell and cmd on Windows.

Its exit code is the one the script passes to `Smalltalk quitPrimitive:`, so a script that runs the tests fails the step when they fail:

```yaml
- uses: actions/checkout@v7

- uses: Cuis-Smalltalk/setup-cuis@v1

- name: Run tests
  run: cuis -s RunTests.st
```

Where `RunTests.st` is:

```smalltalk
[ | stdout result |
	stdout := StdIOWriteStream stdout.
	[
		Feature require: 'MyPackage-Tests'.
		result := (TestSuite forSystemCategoryNamed: 'MyPackage-Tests' using: SystemOrganization) run.
		stdout nextPutAll: result printString; newLine.
		result defects do: [ :test | stdout nextPutAll: test printString; newLine ].
		Smalltalk quitPrimitive: (result hasPassed ifTrue: [ 0 ] ifFalse: [ 1 ]) ]
			on: Error
			do: [ :error |
				stdout nextPutAll: error description; newLine.
				Smalltalk quitPrimitive: 1 ] ] fork
```

`cuis` runs the VM with `-vm-display-null -vm-sound-null` on Linux and with `-headless` on macOS and Windows. To use other options, set `VMOPT`, which replaces them.

A script that never reaches `Smalltalk quitPrimitive:` (for example, an error outside its `on: Error do:`) leaves the VM running, so set a `timeout-minutes` on the job.
