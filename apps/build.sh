#!/usr/bin/env bash
set -xeuo pipefail
. ../utils.sh

build() {
  set -xeuo pipefail

  sudo apt install -y build-essential cmake zlib1g-dev libsqlite3-dev unzip osmium-tool

  if [ ! -f ./mb-util ]; then
    (
      git clone --quiet https://github.com/mapbox/mbutil.git mbutil_upstream
      cd mbutil_upstream
      git reset ${mbutilVersion} --hard
    )
    ln -fs mbutil_upstream/mb-util mb-util
  fi

  if [ ! -f ./pmtiles ]; then
    (
      mkdir -p ./pmtiles_upstream
      cd ./pmtiles_upstream
      download_with_check https://github.com/protomaps/go-pmtiles/releases/download/v${pmtilesVersion}/go-pmtiles_${pmtilesVersion}_Linux_x86_64.tar.gz
      tar xzvf go-pmtiles_${pmtilesVersion}_Linux_x86_64.tar.gz
      cp ./pmtiles ../pmtiles
    )
    rm -rf pmtiles_upstream
  fi

  if [ ! -f ./martin ]; then
    (
      mkdir -p martin_upstream
      cd martin_upstream
      download_with_check https://github.com/maplibre/martin/releases/download/v${martinVersion}/martin-x86_64-unknown-linux-gnu.tar.gz
      tar xzvf martin-x86_64-unknown-linux-gnu.tar.gz
      cp ./martin ../martin
      cp ./mbtiles ../mbtiles
      cp ./martin-cp ../martin-cp
    )
    rm -rf martin_upstream
  fi

  if [ ! -f ./spreet ]; then
    (
      mkdir -p spreet_upstream
      cd spreet_upstream
      download_with_check https://github.com/flother/spreet/releases/download/v${spreetVersion}/spreet-x86_64-unknown-linux-musl.tar.gz
      tar xzvf spreet-x86_64-unknown-linux-musl.tar.gz
      mv ./spreet ../spreet
    )
    rm -rf spreet_upstream
  fi

  if [ ! -d ./maputnik ]; then
    (
      mkdir -p maputnik
      cd maputnik
      download_with_check https://github.com/maplibre/maputnik/releases/download/v${maputnikVersion}/dist.zip
      unzip dist.zip
    )
  fi

  if [ ! -d ./maputnik-desktop ]; then
    (
      mkdir -p maputnik-desktop
      cd maputnik-desktop
      download_with_check https://github.com/maplibre/maputnik/releases/download/v${maputnikVersion}/desktop.zip
      unzip desktop.zip
    )
  fi

  if [ ! -d ./java_upstream ]; then
    (
      curl -LO https://download.java.net/java/GA/jdk23.0.1/c28985cbf10d4e648e4004050f8781aa/11/GPL/openjdk-23.0.1_linux-x64_bin.tar.gz
      mkdir -p java_upstream && tar --directory java_upstream --strip-components 1 -xzvf openjdk-23.0.1_linux-x64_bin.tar.gz && rm -f openjdk-23.0.1_linux-x64_bin.tar.gz
    )
  fi

  if [ ! -f ./java ]; then
    ln -fs java_upstream/bin/java java
  fi

  if [ ! -d ./maven_upstream ]; then
    (
      curl -LO https://dlcdn.apache.org/maven/maven-3/3.10.2/binaries/apache-maven-3.10.2-bin.tar.gz
      mkdir -p maven_upstream && tar --directory maven_upstream --strip-components 1 -xzvf apache-maven-3.10.2-bin.tar.gz && rm -f apache-maven-3.10.2-bin.tar.gz
    )
  fi

  if [ ! -f ./mvn ]; then
    ln -fs maven_upstream/bin/mvn mvn
  fi

  if [ ! -f ./planetiler.jar ]; then
    (
      download_with_check https://github.com/onthegomap/planetiler/releases/download/v${planetilerVersion}/planetiler.jar
    )
  fi

  # If developing, it may be convenient to rebuild planetiler-openmaptiles.jar every time
  # rm -f ./planetiler-openmaptiles.jar

  if [ ! -f ./planetiler-openmaptiles.jar ]; then
    rm -rf planetiler-openmaptiles
    (
      git clone --recurse-submodules --quiet https://github.com/iiab/planetiler-openmaptiles planetiler-openmaptiles

      cd planetiler-openmaptiles
      # `PLANETILER_BRANCH=add-languages` for maps.black's version
      # `PLANETILER_BRANCH=iiab-z6` for IIAB's maxzoom 6 version
      # The -tag and -base-url are used (perhaps among other things) to generate the path:
      #   "https://raw.githubusercontent.com/maps-black/openmaptiles/refs/heads/add-languages/openmaptiles.yaml"
      #   If we want to stop referring to maps.black's branch here, we'd need to fork the openmaptiles repository as well.
      PLANETILER_BRANCH=iiab-z6
      git checkout $PLANETILER_BRANCH
      mvn -DskipTests=true clean package
      java -cp target/*-with-deps.jar org.openmaptiles.Generate -tag="add-languages" -base-url="https://raw.githubusercontent.com/maps-black/openmaptiles/refs/heads/"
      cp ./target/planetiler-openmaptiles-*-SNAPSHOT-with-deps.jar ../planetiler-openmaptiles.jar
    )
    rm -rf planetiler-openmaptiles
  fi
}
