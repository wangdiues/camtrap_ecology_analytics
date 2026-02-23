#!/usr/bin/env python3
"""
Extract GEE covariates for camera-trap stations within a study area.

Outputs:
1) monthly_covariates.csv
2) annual_landcover.csv
3) landcover_change_summary.csv
"""

from __future__ import annotations

import argparse
import datetime as dt
import json
from pathlib import Path
from typing import Dict, List

import ee
import pandas as pd


def _month_starts(start_date: dt.date, end_date: dt.date) -> List[dt.date]:
    cur = dt.date(start_date.year, start_date.month, 1)
    out: List[dt.date] = []
    while cur <= end_date:
        out.append(cur)
        if cur.month == 12:
            cur = dt.date(cur.year + 1, 1, 1)
        else:
            cur = dt.date(cur.year, cur.month + 1, 1)
    return out


def _month_end(month_start: dt.date) -> dt.date:
    if month_start.month == 12:
        return dt.date(month_start.year + 1, 1, 1)
    return dt.date(month_start.year, month_start.month + 1, 1)


def _load_study_area(study_area_path: Path) -> ee.Geometry:
    # Supports GeoPackage (.gpkg, layer="study_area"), Shapefile, and GeoJSON.
    import geopandas as gpd

    if str(study_area_path).lower().endswith(".gpkg"):
        gdf = gpd.read_file(study_area_path, layer="study_area")
    else:
        gdf = gpd.read_file(study_area_path)
    if gdf.empty:
        raise ValueError(f"Study area file is empty: {study_area_path}")
    gdf = gdf.to_crs(epsg=4326)
    geom = gdf.unary_union
    return ee.Geometry(json.loads(gpd.GeoSeries([geom]).to_json())["features"][0]["geometry"])


def _points_to_fc(df: pd.DataFrame, station_col: str, lon_col: str, lat_col: str) -> ee.FeatureCollection:
    feats = []
    for _, row in df.iterrows():
        geom = ee.Geometry.Point([float(row[lon_col]), float(row[lat_col])])
        feats.append(ee.Feature(geom, {"station": str(row[station_col])}))
    return ee.FeatureCollection(feats)


def _feature_rows(fc: ee.FeatureCollection, extra: Dict) -> List[Dict]:
    info = fc.getInfo()
    rows: List[Dict] = []
    for feat in info["features"]:
        props = feat["properties"]
        row = {"station": props.get("station")}
        for k, v in props.items():
            if k != "station":
                row[k] = v
        row.update(extra)
        rows.append(row)
    return rows


def _monthly_image(start_iso: str, end_iso: str, study_geom: ee.Geometry) -> ee.Image:
    ndvi_evi = (
        ee.ImageCollection("MODIS/061/MOD13Q1")
        .filterDate(start_iso, end_iso)
        .filterBounds(study_geom)
        .select(["NDVI", "EVI"])
        .mean()
        .multiply(0.0001)
        .rename(["ndvi", "evi"])
    )

    lst_c = (
        ee.ImageCollection("MODIS/061/MOD11A2")
        .filterDate(start_iso, end_iso)
        .filterBounds(study_geom)
        .select("LST_Day_1km")
        .mean()
        .multiply(0.02)
        .subtract(273.15)
        .rename("lst_c")
    )

    precip_mm = (
        ee.ImageCollection("UCSB-CHG/CHIRPS/DAILY")
        .filterDate(start_iso, end_iso)
        .filterBounds(study_geom)
        .select("precipitation")
        .sum()
        .rename("precip_mm")
    )

    ntl = (
        ee.ImageCollection("NOAA/VIIRS/DNB/MONTHLY_V1/VCMCFG")
        .filterDate(start_iso, end_iso)
        .filterBounds(study_geom)
        .select("avg_rad")
        .mean()
        .rename("ntl_radiance")
    )

    return ee.Image.cat([ndvi_evi, lst_c, precip_mm, ntl]).clip(study_geom)


def _extract_monthly(
    station_fc: ee.FeatureCollection,
    study_geom: ee.Geometry,
    start_date: dt.date,
    end_date: dt.date,
) -> pd.DataFrame:
    rows: List[Dict] = []
    for month_start in _month_starts(start_date, end_date):
        month_end = _month_end(month_start)
        start_iso = month_start.isoformat()
        end_iso = month_end.isoformat()

        img = _monthly_image(start_iso, end_iso, study_geom)
        sampled = img.sampleRegions(collection=station_fc, scale=1000, geometries=False)
        rows.extend(
            _feature_rows(
                sampled,
                {
                    "year": month_start.year,
                    "month": month_start.month,
                    "month_start": start_iso,
                },
            )
        )
    return pd.DataFrame(rows)


def _extract_annual_landcover(
    station_fc: ee.FeatureCollection,
    study_geom: ee.Geometry,
    start_year: int,
    end_year: int,
) -> pd.DataFrame:
    rows: List[Dict] = []
    for year in range(start_year, end_year + 1):
        img = (
            ee.ImageCollection("MODIS/061/MCD12Q1")
            .filterDate(f"{year}-01-01", f"{year + 1}-01-01")
            .filterBounds(study_geom)
            .select("LC_Type1")
            .first()
        )
        sampled = img.sampleRegions(collection=station_fc, scale=500, geometries=False)
        rows.extend(_feature_rows(sampled, {"year": year}))
    out = pd.DataFrame(rows)
    if "LC_Type1" in out.columns:
        out = out.rename(columns={"LC_Type1": "lc_type1"})
    return out


def _landcover_change_summary(annual_lc: pd.DataFrame) -> pd.DataFrame:
    if annual_lc.empty:
        return pd.DataFrame(columns=["station", "year_first", "year_last", "lc_first", "lc_last", "changed"])
    grp = annual_lc.sort_values(["station", "year"]).groupby("station", as_index=False)
    first = grp.first()[["station", "year", "lc_type1"]].rename(
        columns={"year": "year_first", "lc_type1": "lc_first"}
    )
    last = grp.last()[["station", "year", "lc_type1"]].rename(
        columns={"year": "year_last", "lc_type1": "lc_last"}
    )
    out = first.merge(last, on="station", how="inner")
    out["changed"] = out["lc_first"] != out["lc_last"]
    return out


def main() -> None:
    parser = argparse.ArgumentParser(description="Extract GEE covariates for study-area camera stations.")
    parser.add_argument("--stations-csv", default="data/raw/station_metadata/camera_trap_data_cleaned.csv")
    parser.add_argument("--study-area", default="02_data/01_external/spatial_data.gpkg")
    parser.add_argument("--outdir", default="data/interim/gee_covariates")
    parser.add_argument("--station-col", default="station")
    parser.add_argument("--lon-col", default="longitude")
    parser.add_argument("--lat-col", default="latitude")
    parser.add_argument("--start-date", default="2022-01-01")
    parser.add_argument("--end-date", default="2022-12-31")
    parser.add_argument("--project", default="", help="Optional GEE Cloud project id.")
    args = parser.parse_args()

    stations_csv = Path(args.stations_csv)
    study_area = Path(args.study_area)
    outdir = Path(args.outdir)
    outdir.mkdir(parents=True, exist_ok=True)

    if not stations_csv.exists():
        raise FileNotFoundError(f"Stations CSV not found: {stations_csv}")
    if not study_area.exists():
        raise FileNotFoundError(f"Study area file not found: {study_area}")

    if args.project:
        ee.Initialize(project=args.project)
    else:
        ee.Initialize()

    start_date = dt.date.fromisoformat(args.start_date)
    end_date = dt.date.fromisoformat(args.end_date)
    if end_date < start_date:
        raise ValueError("end-date must be >= start-date")

    df = pd.read_csv(stations_csv)
    required = [args.station_col, args.lon_col, args.lat_col]
    missing = [c for c in required if c not in df.columns]
    if missing:
        raise ValueError(f"Missing required station columns: {', '.join(missing)}")

    # Unique station points only.
    stn = (
        df[[args.station_col, args.lon_col, args.lat_col]]
        .dropna()
        .drop_duplicates(subset=[args.station_col])
        .copy()
    )

    study_geom = _load_study_area(study_area)
    station_fc = _points_to_fc(stn, args.station_col, args.lon_col, args.lat_col).filterBounds(study_geom)

    monthly = _extract_monthly(station_fc, study_geom, start_date, end_date)
    monthly_path = outdir / "monthly_covariates.csv"
    monthly.to_csv(monthly_path, index=False)

    annual_lc = _extract_annual_landcover(station_fc, study_geom, start_date.year, end_date.year)
    annual_lc_path = outdir / "annual_landcover.csv"
    annual_lc.to_csv(annual_lc_path, index=False)

    lc_change = _landcover_change_summary(annual_lc)
    lc_change_path = outdir / "landcover_change_summary.csv"
    lc_change.to_csv(lc_change_path, index=False)

    print(f"Done. Wrote: {monthly_path}")
    print(f"Done. Wrote: {annual_lc_path}")
    print(f"Done. Wrote: {lc_change_path}")


if __name__ == "__main__":
    main()
