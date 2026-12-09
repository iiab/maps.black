#!/usr/bin/env bash
set -xeuo pipefail
. ../utils.sh

build() {
  set -xeuo pipefail

  download_with_check https://planet.openstreetmap.org/pbf/planet-latest.osm.pbf

  # If I want to develop on smaller areas (could look for a small state if I want faster):
  #
  # ls us-northeast-latest.osm.pbf || download_with_check https://download.geofabrik.de/north-america/us-northeast/us-northeast-latest.osm.pbf
  # ln -sf us-northeast-latest.osm.pbf planet-latest.osm.pbf

  osmium tags-filter -i -o planet-latest-filtered.osm.pbf planet-latest.osm.pbf amenity building waterway=stream,drain,ditch highway=footway,residential,pedestrian,path,track,service,living_street

  # These are infrequently updated, so we skip checking them every run
  if [ ! -f lake_centerline.shp.zip ]; then
    download_with_check https://github.com/acalcutt/osm-lakelines/releases/download/v${lakelinesVersion}/lake_centerline.shp.zip
  fi

  WATER_POLYGONS_FILE=water-polygons-split-3857.zip
  WATER_POLYGONS_URL=https://osmdata.openstreetmap.de/download/$WATER_POLYGONS_FILE

  #  If the normal one goes down, this also works at least for a test:
  # WATER_POLYGONS_FILE=simplified-water-polygons-split-3857.zip
  # WATER_POLYGONS_URL=https://www.osmdata.org/download/$WATER_POLYGONS_FILE

  if [ ! -f $WATER_POLYGONS_FILE ]; then
    download_with_check $WATER_POLYGONS_URL
  fi

  if [ ! -f natural_earth_vector.sqlite.zip ]; then
    download_with_check https://naciscdn.org/naturalearth/packages/natural_earth_vector.sqlite.zip
  fi

  if [ ! -f planetilershortbread.zip ]; then
    download_with_check https://github.com/maps-black/naturalearthtiles-vector/releases/latest/download/planetilershortbread.zip
  fi

  if [ ! -f top_osm_tiles.tsv.gz ]; then
    download_with_check https://raw.githubusercontent.com/onthegomap/planetiler/main/layerstats/top_osm_tiles.tsv.gz
  fi

  rm -f ./openstreetmap-openmaptiles.mbtiles ./openstreetmap-openmaptiles.pmtiles

  # These are the source layers used in Natural Earth. For the osm z6 map, which replaces Natural Earth,
  # we filter for these layers to save a little space. The idea being that if it was good enough for
  # Natural Earth it's good enough for the Natural Earth replacement.
  NE_SOURCE_LAYERS=aerodrome_label,boundary,park,place,poi,transportation,water,water_name,waterway

  # maps.black's original was -Xmx100g which means 100g of memory which can
  # easily crash a big server.
  JAVA_OPTIONS=-Xmx2g

  if [ ! -f ./openstreetmap-openmaptiles.mbtiles ] || [[ ./planet-latest-filtered.osm.pbf -nt ./openstreetmap-openmaptiles.mbtiles ]]; then
    rm -f ./.openstreetmap-openmaptiles.mbtiles
    rm -rf data && mkdir -p data/sources
    java $JAVA_OPTIONS \
      -jar $appdir/planetiler-openmaptiles.jar \
      --osm-path=./planet-latest-filtered.osm.pbf \
      --admin-points-path="./planetilershortbread.zip" \
      --lake-centerlines-path="./lake_centerline.shp.zip" \
      --water-polygons-path="./$WATER_POLYGONS_FILE" \
      --natural-earth-path="./natural_earth_vector.sqlite.zip" \
      --area=planet \
      --bounds=world \
      --download \
      --download-threads=10 \
      --download-chunk-size-mb=1000 \
      --fetch-wikidata \
      --output=./.openstreetmap-openmaptiles.mbtiles \
      --nodemap-type=array \
      --nodemap-storage=mmap \
      --maxzoom=6

      # If you use this, be mindful of the slashes at the end of every line in the
      # chain of arguments. A commented out line breaks the chain.
      # --only-layers=$NE_SOURCE_LAYERS

      mv -f ./.openstreetmap-openmaptiles.mbtiles ./openstreetmap-openmaptiles.mbtiles
      rm -rf data
  fi
  if [ ! -f ./openstreetmap-openmaptiles.pmtiles ] || [[ ./openstreetmap-openmaptiles.mbtiles -nt ./openstreetmap-openmaptiles.pmtiles ]]; then
    pmtiles convert ./openstreetmap-openmaptiles.mbtiles ./.openstreetmap-openmaptiles.pmtiles &&
      mv -f ./.openstreetmap-openmaptiles.pmtiles ./openstreetmap-openmaptiles.pmtiles
  fi
}
