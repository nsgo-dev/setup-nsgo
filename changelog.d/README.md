# Changelog fragments

Each change a user of the action can notice adds one kebab-case Markdown file here, such as `fetch-retry.md`, instead of editing `CHANGELOG.md`.

```markdown
### Fixed

- Retry archive downloads on Windows. (#12 by @alice)
```

- Use only `###` headings of Keep a Changelog types: `Added`, `Changed`, `Deprecated`, `Removed`, `Fixed`, `Security`.
- Write one short clause per bullet, starting with a verb, and credit each pull request's author.
- Leave out refactors, tests, CI and tooling changes.

A release folds these files into `CHANGELOG.md`, publishes that section as the GitHub Release notes and deletes the files.
