#!/bin/sh
set -eu

root_dir="$(cd "$(dirname "$0")/.." && pwd)"
failed=""

for package in BaseCore DomainCore NetworkCore StorageCore DesignSystem AppDependencies AppFeature AppClipFeature; do
    echo "Testing $package"
    if ! swift test --package-path "$root_dir/Packages/$package" "$@"; then
        failed="$failed $package"
    fi
done

if [ -n "$failed" ]; then
    echo "Failed packages:$failed" >&2
    exit 1
fi
