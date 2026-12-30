#!/usr/bin/env bash
set -euo pipefail

root=$(cd -- "$(dirname -- "$0")/.." && pwd -P)
script="$root/scripts/verify-stage3.sh"
tmp=$(mktemp -d)
trap 'rm -rf "$tmp"' EXIT HUP INT TERM
export GNUPGHOME="$tmp/gnupg"
mkdir -m 700 "$GNUPGHOME"

command -v gpg >/dev/null
command -v gpgv >/dev/null
command -v sha512sum >/dev/null
command -v awk >/dev/null
command -v sed >/dev/null

# CLI contract: --help/-h print usage to stdout and exit 0; a wrong
# argument count prints usage to stderr and exits 2; a malformed
# fingerprint exits 2 before any file or signature check.
for help_flag in --help -h; do
    help_output=$(bash "$script" "$help_flag")
    case "$help_output" in
        *"Usage:"*"verify-stage3.sh STAGE3_TARBALL"*) ;;
        *)
            printf 'Help flag %s did not print usage\n' "$help_flag" >&2
            exit 1
            ;;
    esac
done

expect_usage_error() {
    set +e
    error_output=$(bash "$script" "$@" 2>&1 >/dev/null)
    error_status=$?
    set -e
    if [[ $error_status -ne 2 ]]; then
        printf 'Expected exit 2 for arguments [%s], got %s\n' "$*" "$error_status" >&2
        exit 1
    fi
    case "$error_output" in
        *"Usage:"*) ;;
        *)
            printf 'Expected usage on stderr for arguments [%s]\n' "$*" >&2
            exit 1
            ;;
    esac
}

expect_usage_error
expect_usage_error one two three
expect_usage_error one two three four five

expect_fingerprint_error() {
    set +e
    error_output=$(bash "$script" tarball digests keyring "$1" 2>&1 >/dev/null)
    error_status=$?
    set -e
    if [[ $error_status -ne 2 ]]; then
        printf 'Expected exit 2 for fingerprint [%s], got %s\n' "$1" "$error_status" >&2
        exit 1
    fi
    case "$error_output" in
        *"40 or 64 hexadecimal"*) ;;
        *)
            printf 'Expected fingerprint-format error for [%s]\n' "$1" >&2
            exit 1
            ;;
    esac
}

# Too short, too long (41), non-hexadecimal at valid length, and empty.
expect_fingerprint_error "ABC123"
expect_fingerprint_error "11111111111111111111111111111111111111111"
expect_fingerprint_error "GGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGGG"
expect_fingerprint_error ""

# Generate a disposable signing key so CI exercises real OpenPGP verification.
gpg --batch --pinentry-mode loopback --passphrase '' \
  --quick-generate-key "AIOS CI Test Key <aios-ci@example.invalid>" ed25519 sign 0 >/dev/null 2>&1
fingerprint=$(gpg --batch --with-colons --list-secret-keys |
  awk -F: '$1 == "fpr" { print $10; exit }')
test -n "$fingerprint"
gpg --batch --export "$fingerprint" > "$tmp/release.gpg"

printf 'test Gentoo stage archive\n' > "$tmp/stage3.tar.xz"
digest=$(sha512sum "$tmp/stage3.tar.xz" | awk '{print $1}')
printf '# SHA512 HASH\n%s  stage3.tar.xz\n# BLAKE2B512 HASH\n' "$digest" > "$tmp/DIGESTS"
gpg --batch --yes --armor --clearsign --output "$tmp/stage3.tar.xz.DIGESTS.asc" "$tmp/DIGESTS"

# The expected fingerprint may be lowercase and space-grouped, as copied
# from key listings; the script normalizes it before comparison.
spaced_fingerprint=$(printf '%s' "${fingerprint,,}" | sed 's/.\{4\}/& /g')
bash "$script" "$tmp/stage3.tar.xz" "$tmp/stage3.tar.xz.DIGESTS.asc" \
  "$tmp/release.gpg" "$spaced_fingerprint"

if bash "$script" "$tmp/stage3.tar.xz" "$tmp/stage3.tar.xz.DIGESTS.asc" \
  "$tmp/release.gpg" "1111111111111111111111111111111111111111"; then
    printf 'Unexpected signing-key fingerprint passed\n' >&2
    exit 1
fi

# Modify the signed cleartext itself; signature verification must fail.
sed 's/stage3.tar.xz/stage3-altered.tar.xz/' \
  "$tmp/stage3.tar.xz.DIGESTS.asc" > "$tmp/tampered.DIGESTS.asc"
if bash "$script" "$tmp/stage3.tar.xz" "$tmp/tampered.DIGESTS.asc" \
  "$tmp/release.gpg" "$fingerprint"; then
    printf 'Modified signed digest unexpectedly passed signature verification\n' >&2
    exit 1
fi

# A valid signature with a changed archive must fail the SHA-512 check.
printf 'tampered archive\n' > "$tmp/stage3.tar.xz"
if bash "$script" "$tmp/stage3.tar.xz" "$tmp/stage3.tar.xz.DIGESTS.asc" \
  "$tmp/release.gpg" "$fingerprint"; then
    printf 'Tampered archive unexpectedly passed digest verification\n' >&2
    exit 1
fi

# A correctly signed digest file for a different filename must fail lookup.
printf '# SHA512 HASH\n%s  other-stage3.tar.xz\n# BLAKE2B512 HASH\n' "$digest" > "$tmp/other.DIGESTS"
gpg --batch --yes --armor --clearsign --output "$tmp/other.DIGESTS.asc" "$tmp/other.DIGESTS"
if bash "$script" "$tmp/stage3.tar.xz" "$tmp/other.DIGESTS.asc" \
  "$tmp/release.gpg" "$fingerprint"; then
    printf 'Digest for a different archive unexpectedly passed\n' >&2
    exit 1
fi
