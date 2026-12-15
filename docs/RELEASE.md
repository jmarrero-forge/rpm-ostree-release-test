---
parent: Contributing
nav_order: 3
---

# Releasing rpm-ostree

Releases are automated by two GitHub workflows, as in bootc; a human reviews
the release PR, writes the release notes and publishes the release.

1. On the 1st of every month (or when run from the Actions tab), the
   "Create Release PR" workflow (`.github/workflows/scheduled-release.yml`)
   increments the `year_version` and `release_version` macros in
   `configure.ac` and the `Version` field in `rpm-ostree.spec`, and opens a
   "Release YYYY.N" PR labelled `release`. The first release of a year is
   `YYYY.1`; `ci/release.sh bump` does the same locally.
2. Verify the libdnf deps in `rpm-ostree.spec` are up to date by copy/pasting
   the relevant bits from the spec in the git submodule (`libdnf/libdnf.spec`),
   and push any fix to the release PR's branch.
3. Wait until the PR is reviewed *and* CI is green, then merge it.
4. The "Release" workflow (`.github/workflows/release.yml`) then pushes a
   signed `vYYYY.N` tag, creates the xz tarball
   (`make -C packaging -f Makefile.dist-packaging dist-snapshot`), attests its
   build provenance, and creates a draft GitHub release with the tarball
   attached. The release body is seeded with `git shortlog $last_tag..`,
   without the commits from `dependabot`. Re-running the workflow is safe: an
   existing tag is kept, and an existing draft only gets its tarball replaced.
5. Write the release notes in the draft, ideally collaborating with others.
   See previous releases for format.
6. Publish the release: publishing triggers Packit, which fetches the tarball
   from the release.
7. Packit opens a pull request in Fedora dist-git for each active branch.
   Review and merge them; Packit then builds them in Koji and files the
   Bodhi updates for the branched releases.

The workflows need these repository secrets: `APP_ID` and `APP_PRIVATE_KEY`
for a GitHub App that can push branches and tags and create pull requests and
releases, and `GPG_PRIVATE_KEY` and `GPG_PASSPHRASE` for the key that signs
the tags.
