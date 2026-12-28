# Contributing to throttle

Thanks for helping! throttle is BinX's package for limits on web routes.

## Reporting a problem or an idea

Questions and open-ended ideas go to the [discussions board](https://github.com/orgs/binx-lang/discussions), shared by every BinX repository. For a bug or a concrete change, use the issue forms: they ask for what's needed to act on it (the routes and settings, the request, what you expected, `binx --version`). Search the issues first; it may already be there. A security problem (a way past a limit, a crash or a hang on hostile input) goes to GitHub's private [Report a vulnerability](https://github.com/binx-packages/throttle/security/advisories/new) form, never a public issue.

## Pull requests

Every change comes with a test, and `./test.sh` passes: it runs the tests and requires every line of the package to run. It looks for [limit](https://github.com/binx-packages/limit) in a folder beside this one. Format with `binx fmt`, and say what changed in the README.

Counting belongs in limit; here is only what has to do with requests and answers. A change to how a visitor's address is found needs a test with what a visitor could write in the header himself.

For anything bigger than a fix, open an issue first. One pull request per change.

Everything else (how to behave, what makes a good change) is in the [BinX contributing guide](https://github.com/binx-lang/compiler/blob/main/CONTRIBUTING.md).

## License of contributions

This repository is licensed under the [Apache License, Version 2.0](LICENSE). By sending a pull request, you agree that your contribution is licensed the same way (section 5 of the license), including its patent grant. Only send code you wrote yourself, or code whose license allows it.
