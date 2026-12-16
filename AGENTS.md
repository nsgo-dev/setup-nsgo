# setup-nsgo

A GitHub Action that installs the NSGo CLI and prefetches its pinned build archives. Read [ARCHITECTURE.md](ARCHITECTURE.md) before coding.

## Principles

- Change the Bash and PowerShell variant of a script together, in the same commit.
- Keep the action free of Node, Docker and package manager steps.
- Never skip, weaken or make optional a checksum check.
- Treat inputs, outputs and their meanings as public API of `@v1`; ask before removing or renaming one.
- Changes to nsgo itself belong in nsgo-dev/nsgo, and changes to the website in nsgo-dev/nsgo-website.

## Working with the user

- A request to publish a named version covers folding `changelog.d/` into `CHANGELOG.md`, the release commit and publishing the GitHub Release `vX.Y.Z`, which moves `v1`, `stable` and `nightly`. Requests to prepare a release or edit documents do not.

## Verification

Run the lint commands in [README Development](README.md#development). The action only runs on GitHub runners, so behaviour changes are verified by the Test workflow; add a case there for each new version form, input or output.

## Documentation

- Update a document only when a fact its reader needs changes.
- Avoid secondary labels and descriptions that restate a heading or value; let the layout explain.
- Write only what code and comments cannot show: purpose, boundaries and reasons, not names, fields, defaults or step-by-step behavior.
- Keep each document within its budget; check its size after editing it and trim it before handing off when it is over.
- Record completed user-visible outcomes as one-clause bullets crediting each pull request's author, such as `(#12 by @alice)`, in a kebab-case fragment under `changelog.d/`, never directly in `CHANGELOG.md`.
- At release time, fold `changelog.d/` into `CHANGELOG.md`, publish that section as the release notes, and remove it once the GitHub Release is live.
- Do not write roadmap files; track planned work in GitHub Issues.
- Repair documents you touch instead of only appending to them.
- Keep `README.md` and `docs/readme/README.zh-CN.md` equivalent; everything else, including code comments, is English.
- Keep documentation on the code branch and reconcile it during merges.
- The user docs in `docs/public/en/` and `docs/public/zh/` are what nsgo.dev publishes from `main`. Keep both languages page for page, update them with any change to `action.yml` or user-visible behaviour, and state only what the code does.
- Give each docs page front matter `title`, `description`, `group` and `order`, start its body at `##`, and link between pages with relative `.md` links.
