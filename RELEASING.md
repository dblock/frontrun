# Releasing

These instructions are provisional until release automation is added, and they do not authorize publication.

## Prepare

1. Check that the version in `lib/frontrun/version.rb` has not been published, and that the `CHANGELOG.md` Next heading matches it.
2. Run `bundle exec rake` and `bundle exec rake build` on a clean `master`.

## Publish

Publish only with explicit authorization. Push the exact `pkg/frontrun-<version>.gem` that was validated, then verify the version on RubyGems and the matching `v<version>` tag and GitHub release.
