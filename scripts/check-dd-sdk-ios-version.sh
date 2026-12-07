#!/usr/bin/env bash
# Verifies that the dd-sdk-ios version used by the sample iOS app matches the dd-sdk-ios version that the
# dd-sdk-kotlin-multiplatform (datadog-multiplatform) library is built against.
set -euo pipefail

root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
catalog="$root/gradle/libs.versions.toml"
project="$root/sample/ios/project.yml"

multiplatform_version="$(sed -nE 's/^datadog-multiplatform[[:space:]]*=[[:space:]]*"([^"]+)".*/\1/p' "$catalog")"
if [[ -z "$multiplatform_version" ]]; then
    echo "error: unable to find datadog-multiplatform version in $catalog" >&2
    exit 1
fi

upstream_catalog_url="https://raw.githubusercontent.com/DataDog/dd-sdk-kotlin-multiplatform/$multiplatform_version/gradle/libs.versions.toml"
if ! upstream_catalog="$(curl --fail --silent --show-error --location --retry 3 "$upstream_catalog_url")"; then
    echo "error: unable to download $upstream_catalog_url" >&2
    exit 1
fi
expected="$(sed -nE 's/^datadog-ios[[:space:]]*=[[:space:]]*"([^"]+)".*/\1/p' <<< "$upstream_catalog")"
if [[ -z "$expected" ]]; then
    echo "error: unable to find datadog-ios version in $upstream_catalog_url" >&2
    exit 1
fi

actual="$(awk '
    /^[^[:space:]]/ { in_packages = ($0 ~ /^packages:/) }
    in_packages && /^  [^[:space:]]/ { in_package = ($0 ~ /^  dd-sdk-ios:/) }
    in_package && /^    version:/ { print $2; exit }
' "$project")"
if [[ -z "$actual" ]]; then
    echo "error: unable to find dd-sdk-ios version in $project" >&2
    exit 1
fi

if [[ "$actual" != "$expected" ]]; then
    echo "error: dd-sdk-ios version mismatch" >&2
    echo "  dd-sdk-kotlin-multiplatform $multiplatform_version uses dd-sdk-ios $expected" >&2
    echo "  ${project#"$root/"} uses dd-sdk-ios $actual" >&2
    exit 1
fi

echo "dd-sdk-ios $actual matches dd-sdk-kotlin-multiplatform $multiplatform_version"
