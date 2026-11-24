#! /usr/bin/env bash
. ./utils.sh

build() {
  set -xeuo pipefail

  (cd apps/ && . ./build.sh && build)
  (cd osm-vector/ && . ./build.sh && build)
}

gh_pages() {
  set -xeuo pipefail
  (cd gh-pages/ && . ./build.sh && build)
}

prep() {
  rsync --update -avHP /usr/local/0-9se/sites/.maps.black/ /usr/local/0-9se/sites/maps.black/
}

for var in "$@"; do
  "$var"
done
