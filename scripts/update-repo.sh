#!/bin/bash
# update-repo.sh — Add .deb files to the apt repo and regenerate the index.
#
# Usage: ./scripts/update-repo.sh <codename> <deb-file>...
#
# Expects to run inside the gh-pages worktree root. The GPG private key must
# already be imported (GNUPGHOME or the default keyring).
#
# The repo layout (per codename):
#   dists/<codename>/Release          (signed → Release.gpg, InRelease)
#   dists/<codename>/main/binary-amd64/Packages
#   dists/<codename>/main/binary-amd64/Packages.gz
#   pool/<codename>/<package>.deb
#   key.asc
set -euo pipefail

CODENAME="${1:?Usage: update-repo.sh <codename> <deb-file>...}"
shift

if [ $# -eq 0 ]; then
  echo "No .deb files given." >&2
  exit 1
fi

POOL="pool/${CODENAME}"
DIST="dists/${CODENAME}"
BINDIR="${DIST}/main/binary-amd64"

mkdir -p "$POOL" "$BINDIR"

# Copy each .deb into the pool, replacing any older version of the same package
for DEB in "$@"; do
  if [ ! -f "$DEB" ]; then
    echo "File not found: $DEB" >&2
    exit 1
  fi
  PKG_NAME=$(dpkg-deb --show --showformat='${Package}' "$DEB")
  # Remove older versions of this package from the pool
  find "$POOL" -maxdepth 1 -name "${PKG_NAME}_*.deb" -delete
  cp "$DEB" "$POOL/"
  echo "Added $(basename "$DEB") to ${POOL}/"
done

# Generate Packages and Packages.gz
# dpkg-scanpackages wants paths relative to the repo root
dpkg-scanpackages --multiversion "$POOL" /dev/null > "$BINDIR/Packages"
gzip -9c "$BINDIR/Packages" > "$BINDIR/Packages.gz"
echo "Generated Packages ($(grep -c '^Package:' "$BINDIR/Packages") package(s))"

# Generate Release
{
  echo "Origin: bbb-apt"
  echo "Label: BigBlueButton Client Packages"
  echo "Suite: ${CODENAME}"
  echo "Codename: ${CODENAME}"
  echo "Architectures: amd64 all"
  echo "Components: main"
  echo "Date: $(date -Ru)"

  # Checksums
  echo "MD5Sum:"
  for f in "$BINDIR/Packages" "$BINDIR/Packages.gz"; do
    REL="${f#${DIST}/}"
    SIZE=$(stat -c%s "$f")
    MD5=$(md5sum "$f" | cut -d' ' -f1)
    printf " %s %16d %s\n" "$MD5" "$SIZE" "$REL"
  done
  echo "SHA256:"
  for f in "$BINDIR/Packages" "$BINDIR/Packages.gz"; do
    REL="${f#${DIST}/}"
    SIZE=$(stat -c%s "$f")
    SHA=$(sha256sum "$f" | cut -d' ' -f1)
    printf " %s %16d %s\n" "$SHA" "$SIZE" "$REL"
  done
} > "$DIST/Release"

# Sign
gpg --batch --yes --armor --detach-sign --output "$DIST/Release.gpg" "$DIST/Release"
gpg --batch --yes --armor --clearsign --output "$DIST/InRelease" "$DIST/Release"
echo "Signed ${DIST}/Release"
