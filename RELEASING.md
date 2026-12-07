# Releasing

Releases use [ruby-gem-release](https://github.com/dblock/ruby-gem-release/tree/v0.9.0) through the manual [Release workflow](.github/workflows/release.yml). Merges never publish, and a dispatch is a dry run unless `dry-run` is set to `false`. These instructions do not authorize publication: each release needs explicit approval from a maintainer.

## One-Time Setup

1. Create a GitHub environment named `release`, limited to the `master` branch: `gh api --method PUT repos/dblock/frontrun-rb/environments/release`.
2. On RubyGems, add a [pending trusted publisher](https://rubygems.org/profile/oidc/pending_trusted_publishers) for the `frontrun` gem with repository owner `dblock`, repository name `frontrun`, workflow filename `release.yml`, and environment `release`. Set the separate workflow repository owner to `dblock` and name to `ruby-gem-release`, because publication runs in its reusable workflow. No RubyGems API key is stored.
3. Let the Actions token push release commits and tags to `master`. Remove the `pull_request` rule from the branch ruleset, and keep its force-push and deletion rules with no bypass actors. Without a PR requirement, every writer can push to `master` directly, not only the workflow. Ordinary development still goes through PRs.

The workflow requests `contents: write` and `id-token: write`. Pushes by the Actions token do not trigger other workflows, so the release job runs `bundle exec rake` itself before publishing.

## Prepare

1. Through a PR, set the version in `lib/frontrun/version.rb` and the matching `## <version> (Next)` heading in `CHANGELOG.md`. The section needs at least one real entry besides the `- Your contribution here.` placeholder.
2. After merging, run a dry run from `master` and review its checks:

```sh
gh workflow run release.yml --ref master -f dry-run=true
```

A dry run checks the release prerequisites, including Trusted Publishing, without editing files, pushing, building, or publishing.

## Publish

Only after explicit approval, dispatch the release. The first release passes the numeric RubyGems account ID shown on the pending trusted publishers page:

```sh
gh workflow run release.yml --ref master -f dry-run=false -f rubygems-owner=<account-id>
```

Later releases omit `rubygems-owner`. The workflow runs `bundle exec rake`, dates the changelog, builds and publishes the gem to RubyGems, pushes the release commit and `v<version>` tag, and creates a GitHub Release with the gem attached. It then bumps the patch version and pushes a new `(Next)` changelog section to `master`.

Do not merge into `master` while a release runs. The local `rake release` tasks are disabled, so nobody can publish around the workflow.

## Verify and Recover

Check the version on [RubyGems](https://rubygems.org/gems/frontrun), the matching tag and GitHub Release with the gem attached, and the next development version on `master`. A gem may take a few minutes to appear on RubyGems.

Never rerun a failed or timed-out publication without checking state first, because RubyGems may have accepted the upload. Never republish a version or move its tag. The run keeps `release.gem`, `release.json`, and `release.bundle` artifacts for 30 days; follow the [upstream recovery steps](https://github.com/dblock/ruby-gem-release/blob/v0.9.0/RELEASING.md) to complete only what is missing.
