[![GitHub Actions CI](https://github.com/Cuis-Smalltalk/setup-cuis/actions/workflows/ci.yml/badge.svg)](https://github.com/Cuis-Smalltalk/setup-cuis/actions/workflows/ci.yml)

# Setup Cuis for GitHub Actions

This action installs [Cuis Smalltalk](https://cuis.st) from a ref of [Cuis-Smalltalk-Dev](https://github.com/Cuis-Smalltalk/Cuis-Smalltalk-Dev) and adds the `cuis` command to the PATH. It runs on Linux X64 and ARM64, macOS ARM64 (Apple Silicon) and Windows X64 runners.

# Usage

```yaml
- uses: Cuis-Smalltalk/setup-cuis@v1
  with:
    # Branch, tag or full commit hash of Cuis-Smalltalk-Dev. Default: master
    # A commit hash must be the full one: short hashes cannot be fetched.
    # Tags starting with # must be quoted, or YAML takes them as a comment.
    ref: "#BaseForCuis7.8"
```

## Outputs

| Name        | Description                                       |
| ----------- | ------------------------------------------------- |
| `image`     | The absolute path of the Cuis image               |
| `directory` | The absolute path of the Cuis-Smalltalk-Dev clone |

The action also sets the `CUIS_DIRECTORY` environment variable to the absolute path of the clone, for the following steps.

## The `cuis` command

`cuis` starts the VM without a window, with the installed image, and passes it its arguments. It installs the updates of the ref that are newer than the image before running them, as the launchers of Cuis-Smalltalk-Dev do. It works from bash on every runner and from PowerShell and cmd on Windows.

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

A script that never reaches `Smalltalk quitPrimitive:` (for example, an error outside its `on: Error do:`) leaves the VM running, so set a `timeout-minutes` on the job.

## Where Cuis is installed

Cuis is cloned in a hidden folder named after the workflow run, such as `.cuis-12345678901`, inside `$GITHUB_WORKSPACE`, so the action goes after `actions/checkout`, which cleans the workspace. That name keeps it from colliding with a folder of your repository: use `$CUIS_DIRECTORY` or the `directory` output to reach it. `Feature require:` looks for packages in the folder that contains the clone and in all its subfolders, so it finds the packages of your repository without further setup.

The clone is left as an untracked folder in the workspace, and so is the `UserChanges` folder that Cuis writes in the working directory where `cuis` runs: keep that in mind if a later step commits, lists or archives the files of the workspace.
