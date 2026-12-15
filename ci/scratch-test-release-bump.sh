#!/bin/bash
# SCRATCH ONLY: test `ci/release.sh bump` with faked years.
set -xeuo pipefail
cur=$(ci/release.sh version)
year=${cur%.*}
rel=${cur#*.}
check() {
    # Usage: check YEAR EXPECTED; runs on a pristine copy of the version files.
    git checkout -q -- configure.ac packaging/rpm-ostree.spec
    test "$(ci/release.sh bump "$1")" = "$2"
    grep -qxF "m4_define([year_version], [${2%.*}])" configure.ac
    grep -qxF "m4_define([release_version], [${2#*.}])" configure.ac
    grep -qxF "Version: $2" packaging/rpm-ostree.spec
    grep -qxF 'Release: 1%{?dist}' packaging/rpm-ostree.spec
    git diff --stat
}
check "${year}" "${year}.$((rel + 1))"
check "$((year + 1))" "$((year + 1)).1"
check "$((year + 3))" "$((year + 3)).1"
# The default is the current UTC year
now=$(date -u +%Y)
git checkout -q -- configure.ac packaging/rpm-ostree.spec
next=$(ci/release.sh bump)
if ((now > year)); then test "${next}" = "${now}.1"; else test "${next}" = "${year}.$((rel + 1))"; fi
git checkout -q -- configure.ac packaging/rpm-ostree.spec
# A Release other than 1 is reset
sed -i 's/^Release: .*/Release: 3%{?dist}/' packaging/rpm-ostree.spec
ci/release.sh bump "${year}"
grep -qxF 'Release: 1%{?dist}' packaging/rpm-ostree.spec
git checkout -q -- configure.ac packaging/rpm-ostree.spec
fails() {
    if "$@"; then
        echo "unexpectedly succeeded: $*"
        exit 1
    fi
}
# Errors: a year before year_version, a bad year, a spec/configure.ac mismatch
fails ci/release.sh bump "$((year - 1))"
fails ci/release.sh bump 26
sed -i 's/^Version: .*/Version: 1999.1/' packaging/rpm-ostree.spec
fails ci/release.sh version
fails ci/release.sh bump "${year}"
git checkout -q -- configure.ac packaging/rpm-ostree.spec
echo "All release bump tests passed"
# The shortlog leaves out dependabot's commits (v2026.1..v2026.2 has one)
git log --no-merges --format=%an v2026.1..v2026.2 | grep -q dependabot
ci/release.sh shortlog v2026.2 | tee shortlog.txt
grep -q '^Joseph Marrero' shortlog.txt
fails grep -qi dependabot shortlog.txt
echo "Shortlog test passed"
# A failed release lookup other than "release not found" is an error
out=$(GH_TOKEN=bogus GH_REPO="${GITHUB_REPOSITORY}" ci/release.sh draft 1999.1 /dev/null 2>&1) && exit 1
echo "${out}"
grep -q 'failed to look up release v1999.1' <<<"${out}"
echo "Lookup error test passed"
