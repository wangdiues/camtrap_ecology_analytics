"""
image_records_builder.py
========================
Research-grade camera-trap image record extractor and station metadata merger.

Produces
--------
  image_records_raw.csv / .parquet
      One row per image file with EXIF metadata and derived fields.

  image_records_with_station_metadata.csv / .parquet
      Image records left-joined to station metadata from Excel.

  station_image_summary.csv
      One row per station: image counts, date ranges, camera models, etc.

Usage
-----
  python image_records_builder.py \\
      --images-root  "F:/camtrap_ecology_analytics/02_data/04_raw/images" \\
      --metadata-xlsx "F:/camtrap_ecology_analytics/02_data/04_raw/station_metadata/station_metadata_refined.xlsx" \\
      --sheet "Sheet1" \\
      --output-dir "F:/camtrap_ecology_analytics/02_data/05_processed/records" \\
      --sha256-max-mb 0

Dependencies
------------
  pip install pandas openpyxl pillow pyarrow
"""

from __future__ import annotations

import argparse
import hashlib
import logging
import os
import re
import sys
import traceback
from datetime import datetime
from pathlib import Path
from typing import Any, Dict, List, Optional

# ---------------------------------------------------------------------------
# Logging
# ---------------------------------------------------------------------------
logging.basicConfig(
    level=logging.INFO,
    format="%(asctime)s [%(levelname)-8s] %(message)s",
    datefmt="%Y-%m-%d %H:%M:%S",
)
log = logging.getLogger("image_records")

# ---------------------------------------------------------------------------
# Constants
# ---------------------------------------------------------------------------
IMAGE_EXTS = {".jpg", ".jpeg", ".png", ".bmp", ".tif", ".tiff"}

# EXIF tag IDs we care about
EXIF_TAGS = {
    "DateTimeOriginal": 36867,
    "DateTime":         306,
    "Make":             271,
    "Model":            272,
    "ImageWidth":       256,
    "ImageLength":      257,
    "ExifImageWidth":   40962,
    "ExifImageHeight":  40963,
}

_DATETIME_FMTS = [
    "%Y:%m:%d %H:%M:%S",
    "%Y-%m-%d %H:%M:%S",
    "%Y/%m/%d %H:%M:%S",
    "%d/%m/%Y %H:%M:%S",
    "%Y:%m:%d",
    "%Y-%m-%d",
]


# ---------------------------------------------------------------------------
# EXIF helpers
# ---------------------------------------------------------------------------

def _try_import_pil():
    try:
        from PIL import Image, ExifTags
        return Image, ExifTags
    except ImportError:
        return None, None


def _parse_exif_datetime(value: str) -> Optional[datetime]:
    """Try parsing EXIF datetime string with multiple formats."""
    if not value or not isinstance(value, str):
        return None
    v = value.strip()
    for fmt in _DATETIME_FMTS:
        try:
            return datetime.strptime(v, fmt)
        except ValueError:
            continue
    return None


def _extract_exif(path: Path) -> Dict[str, Any]:
    """
    Extract EXIF metadata from an image file using Pillow.
    Returns an empty dict if Pillow is unavailable or EXIF is absent.
    All errors are silently caught and logged.
    """
    Image, ExifTags = _try_import_pil()
    result: Dict[str, Any] = {
        "exif_DateTimeOriginal": None,
        "exif_DateTime":         None,
        "exif_Make":             None,
        "exif_Model":            None,
        "exif_ImageWidth":       None,
        "exif_ImageHeight":      None,
        "exif_parse_status":     "no_exif",
    }

    if Image is None:
        result["exif_parse_status"] = "pillow_not_installed"
        return result

    try:
        with Image.open(str(path)) as img:
            raw = img._getexif()  # type: ignore[attr-defined]
            if not raw:
                return result

            # Build reverse tag lookup once per process (cached in closure)
            tag_map = {v: k for k, v in ExifTags.TAGS.items()}

            result["exif_parse_status"] = "ok"
            for tag_name, tag_id in EXIF_TAGS.items():
                raw_val = raw.get(tag_id)
                if raw_val is None:
                    continue
                if isinstance(raw_val, bytes):
                    try:
                        raw_val = raw_val.decode("utf-8", errors="replace").strip("\x00")
                    except Exception:
                        raw_val = None
                result[f"exif_{tag_name}"] = raw_val

    except Exception as exc:
        result["exif_parse_status"] = f"error:{exc}"

    return result


# ---------------------------------------------------------------------------
# Checksum helper
# ---------------------------------------------------------------------------

def _sha256(path: Path, max_bytes: int) -> str:
    """
    Compute SHA-256 of *path*.
    If max_bytes == 0, skip entirely.
    If max_bytes > 0, read only the first max_bytes.
    Returns hex string, 'skipped', or 'ERROR:<msg>'.
    """
    if max_bytes == 0:
        return "skipped"
    h = hashlib.sha256()
    try:
        with open(path, "rb") as fh:
            remaining = max_bytes
            while remaining > 0:
                chunk = fh.read(min(1 << 16, remaining))
                if not chunk:
                    break
                h.update(chunk)
                remaining -= len(chunk)
        suffix = "" if max_bytes >= path.stat().st_size else "_partial"
        return h.hexdigest() + suffix
    except OSError as exc:
        return f"ERROR:{exc}"


# ---------------------------------------------------------------------------
# Timestamp resolution
# ---------------------------------------------------------------------------

def _best_timestamp(
    exif_dto: Optional[str],
    exif_dt:  Optional[str],
    file_mtime: float,
) -> Optional[datetime]:
    """
    Return the best available datetime:
      1. EXIF DateTimeOriginal
      2. EXIF DateTime
      3. File mtime
    """
    for raw in (exif_dto, exif_dt):
        parsed = _parse_exif_datetime(raw)
        if parsed:
            return parsed
    return datetime.fromtimestamp(file_mtime)


# ---------------------------------------------------------------------------
# Image scanner
# ---------------------------------------------------------------------------

def scan_station_folder(
    station_dir: Path,
    images_root: Path,
    sha256_max_bytes: int,
) -> List[Dict[str, Any]]:
    """
    Scan all images inside *station_dir* recursively.
    Returns one record dict per image.
    """
    station_name = station_dir.name
    records: List[Dict[str, Any]] = []

    try:
        all_files = list(station_dir.rglob("*"))
    except Exception as exc:
        log.error(f"Cannot list {station_dir}: {exc}")
        return records

    for fpath in all_files:
        if not fpath.is_file():
            continue
        if fpath.suffix.lower() not in IMAGE_EXTS:
            continue

        try:
            stat = fpath.stat()
        except OSError as exc:
            log.warning(f"Cannot stat {fpath}: {exc}")
            continue

        exif = _extract_exif(fpath)
        ts   = _best_timestamp(
            exif.get("exif_DateTimeOriginal"),
            exif.get("exif_DateTime"),
            stat.st_mtime,
        )

        # Width / height: prefer EXIF, else None
        width  = exif.get("exif_ExifImageWidth") or exif.get("exif_ImageWidth")
        height = exif.get("exif_ExifImageHeight") or exif.get("exif_ImageLength")

        checksum = _sha256(fpath, sha256_max_bytes)

        try:
            rel_path = str(fpath.relative_to(images_root))
        except ValueError:
            rel_path = str(fpath)

        records.append({
            "station":              station_name,
            "image_path":           str(fpath),
            "image_relpath":        rel_path,
            "filename":             fpath.name,
            "extension":            fpath.suffix.lower(),
            "size_bytes":           stat.st_size,
            "file_modified":        datetime.fromtimestamp(stat.st_mtime).strftime(
                                        "%Y-%m-%d %H:%M:%S"),
            "checksum_sha256":      checksum,
            "exif_DateTimeOriginal": exif.get("exif_DateTimeOriginal"),
            "exif_DateTime":        exif.get("exif_DateTime"),
            "camera_make":          exif.get("exif_Make"),
            "camera_model":         exif.get("exif_Model"),
            "image_width":          width,
            "image_height":         height,
            "exif_parse_status":    exif.get("exif_parse_status"),
            "timestamp_best":       ts.strftime("%Y-%m-%d %H:%M:%S") if ts else None,
            "timestamp_source":     _ts_source(exif.get("exif_DateTimeOriginal"),
                                                exif.get("exif_DateTime")),
        })

    return records


def _ts_source(dto: Optional[str], dt: Optional[str]) -> str:
    if _parse_exif_datetime(dto):
        return "exif_DateTimeOriginal"
    if _parse_exif_datetime(dt):
        return "exif_DateTime"
    return "file_mtime"


# ---------------------------------------------------------------------------
# Station folder discovery
# ---------------------------------------------------------------------------

def discover_station_dirs(
    images_root: Path,
    station_filter: Optional[List[str]] = None,
) -> List[Path]:
    """
    Return sorted list of immediate sub-directories of *images_root*.
    Optionally filter to only station names in *station_filter*.
    """
    if not images_root.is_dir():
        log.error(f"Images root does not exist: {images_root}")
        return []

    dirs = sorted(
        [d for d in images_root.iterdir() if d.is_dir()],
        key=lambda d: d.name,
    )

    if station_filter:
        filter_set = {s.strip() for s in station_filter}
        dirs = [d for d in dirs if d.name in filter_set]

    log.info(f"Found {len(dirs)} station directories under {images_root}")
    return dirs


# ---------------------------------------------------------------------------
# Station metadata reader
# ---------------------------------------------------------------------------

def read_station_metadata(
    xlsx_path: Path,
    sheet: str = "Sheet1",
) -> "pd.DataFrame":
    """
    Read station metadata from Excel.
    The 'station' column is stripped and used as the join key.
    Returns a pandas DataFrame.
    """
    try:
        import pandas as pd
    except ImportError:
        log.error("pandas is not installed — cannot read station metadata.")
        sys.exit(1)

    try:
        df = pd.read_excel(str(xlsx_path), sheet_name=sheet, engine="openpyxl")
    except Exception as exc:
        log.error(f"Cannot read {xlsx_path} (sheet={sheet!r}): {exc}")
        raise

    # Normalise station column
    station_col = None
    for col in df.columns:
        if col.lower().strip() in ("station", "station_id", "station_name", "site"):
            station_col = col
            break

    if station_col is None:
        log.warning(
            f"No 'station' column found in {xlsx_path} sheet={sheet!r}. "
            f"Available columns: {list(df.columns)}"
        )
        # Use first column as fallback
        station_col = df.columns[0]
        log.warning(f"Using first column '{station_col}' as station key.")

    if station_col != "station":
        df = df.rename(columns={station_col: "station"})

    df["station"] = df["station"].astype(str).str.strip()
    log.info(f"Station metadata: {len(df)} rows from {xlsx_path.name} (sheet={sheet!r})")
    return df


# ---------------------------------------------------------------------------
# Station summary
# ---------------------------------------------------------------------------

def build_station_summary(records_df: "pd.DataFrame") -> "pd.DataFrame":
    """
    Aggregate image records by station.

    Returns a DataFrame with one row per station.
    """
    import pandas as pd

    df = records_df.copy()

    # Parse timestamp_best safely
    df["timestamp_best_dt"] = pd.to_datetime(df["timestamp_best"], errors="coerce")

    agg = df.groupby("station").agg(
        n_images=("filename", "count"),
        first_timestamp=("timestamp_best_dt", "min"),
        last_timestamp=("timestamp_best_dt", "max"),
        n_camera_models=("camera_model", lambda s: s.dropna().nunique()),
        size_bytes_min=("size_bytes", "min"),
        size_bytes_max=("size_bytes", "max"),
        size_bytes_mean=("size_bytes", "mean"),
        n_exif_ok=("exif_parse_status", lambda s: (s == "ok").sum()),
        n_exif_fail=("exif_parse_status", lambda s: (s != "ok").sum()),
    ).reset_index()

    # Days span
    agg["days_span"] = (
        (agg["last_timestamp"] - agg["first_timestamp"])
        .dt.total_seconds()
        .div(86_400)
        .round(1)
    )

    # Format timestamps back to strings
    for col in ("first_timestamp", "last_timestamp"):
        agg[col] = agg[col].dt.strftime("%Y-%m-%d %H:%M:%S")

    return agg.sort_values("station").reset_index(drop=True)


# ---------------------------------------------------------------------------
# Output writers
# ---------------------------------------------------------------------------

def _write_outputs(
    raw_df:      "pd.DataFrame",
    merged_df:   "pd.DataFrame",
    summary_df:  "pd.DataFrame",
    output_dir:  Path,
    missing_stations: List[str],
) -> None:
    """Write all output files."""
    import pandas as pd

    output_dir.mkdir(parents=True, exist_ok=True)

    # CSV outputs
    raw_csv     = output_dir / "image_records_raw.csv"
    merged_csv  = output_dir / "image_records_with_station_metadata.csv"
    summary_csv = output_dir / "station_image_summary.csv"

    raw_df.to_csv(raw_csv,     index=False, encoding="utf-8")
    merged_df.to_csv(merged_csv, index=False, encoding="utf-8")
    summary_df.to_csv(summary_csv, index=False, encoding="utf-8")
    log.info(f"CSV files written to {output_dir}")

    # Parquet outputs
    try:
        import pyarrow  # noqa: F401
        raw_df.to_parquet(output_dir / "image_records_raw.parquet",    index=False)
        merged_df.to_parquet(output_dir / "image_records_with_station_metadata.parquet", index=False)
        log.info("Parquet files written.")
    except ImportError:
        log.warning("pyarrow not installed — Parquet files skipped.")

    # Missing stations report
    if missing_stations:
        miss_path = output_dir / "stations_missing_metadata.txt"
        miss_path.write_text("\n".join(missing_stations) + "\n", encoding="utf-8")
        log.warning(
            f"{len(missing_stations)} stations have no metadata — "
            f"listed in {miss_path.name}"
        )


# ---------------------------------------------------------------------------
# Merge & validation
# ---------------------------------------------------------------------------

def merge_with_metadata(
    raw_df:    "pd.DataFrame",
    meta_df:   "pd.DataFrame",
) -> tuple:
    """
    Left-join image records to station metadata on 'station'.

    Returns (merged_df, missing_stations_list).
    """
    import pandas as pd

    merged = raw_df.merge(meta_df, on="station", how="left", suffixes=("", "_meta"))

    # Identify stations with no metadata match
    meta_stations = set(meta_df["station"].unique())
    img_stations  = set(raw_df["station"].unique())
    missing       = sorted(img_stations - meta_stations)

    if missing:
        log.warning(f"Stations with images but no metadata ({len(missing)}): {missing[:10]}")
    matched = len(img_stations & meta_stations)
    log.info(
        f"Merge: {len(raw_df):,} images × {len(meta_df)} metadata rows → "
        f"{len(merged):,} merged rows | "
        f"{matched} stations matched, {len(missing)} unmatched."
    )
    return merged, missing


# ---------------------------------------------------------------------------
# CLI
# ---------------------------------------------------------------------------

def _parse_args(argv=None) -> argparse.Namespace:
    p = argparse.ArgumentParser(
        description="Camera-trap image record extractor and station metadata merger",
        formatter_class=argparse.RawDescriptionHelpFormatter,
        epilog=__doc__,
    )
    p.add_argument(
        "--images-root", "-i",
        default=r"F:\camtrap_ecology_analytics\02_data\04_raw\images",
        help="Root directory containing station sub-folders",
    )
    p.add_argument(
        "--metadata-xlsx", "-m",
        default=r"F:\camtrap_ecology_analytics\02_data\04_raw\station_metadata\station_metadata_refined.xlsx",
        help="Path to station metadata Excel file",
    )
    p.add_argument(
        "--sheet", "-s",
        default="Sheet1",
        help="Excel sheet name (default: Sheet1)",
    )
    p.add_argument(
        "--output-dir", "-o",
        default=r"F:\camtrap_ecology_analytics\02_data\05_processed\records",
        help="Output directory",
    )
    p.add_argument(
        "--stations",
        nargs="*",
        default=None,
        metavar="STATION",
        help="Optional list of station folder names to process (default: all)",
    )
    p.add_argument(
        "--sha256-max-mb",
        type=float,
        default=0.0,
        help=(
            "Max MB of each image to hash for SHA-256. "
            "0 = skip hashing entirely (fastest). "
            "Full file hashed if file <= this size. (default: 0)"
        ),
    )
    p.add_argument(
        "--verbose", "-v",
        action="store_true",
        help="Enable debug logging",
    )
    return p.parse_args(argv)


# ---------------------------------------------------------------------------
# Main
# ---------------------------------------------------------------------------

def main(argv=None) -> int:
    args = _parse_args(argv)

    if args.verbose:
        log.setLevel(logging.DEBUG)

    try:
        import pandas as pd
    except ImportError:
        log.error("pandas is required: pip install pandas")
        return 1

    images_root  = Path(args.images_root)
    metadata_xlsx = Path(args.metadata_xlsx)
    output_dir   = Path(args.output_dir)
    sha256_max   = int(args.sha256_max_mb * 1024 * 1024)

    log.info("=" * 65)
    log.info("Camera-trap Image Record Builder")
    log.info(f"  Images root  : {images_root}")
    log.info(f"  Metadata     : {metadata_xlsx}")
    log.info(f"  Sheet        : {args.sheet}")
    log.info(f"  Output dir   : {output_dir}")
    log.info(f"  SHA-256 cap  : {'disabled' if sha256_max == 0 else f'{args.sha256_max_mb} MB'}")
    log.info("=" * 65)

    # ── Discover stations ─────────────────────────────────────────────────
    station_dirs = discover_station_dirs(images_root, args.stations)
    if not station_dirs:
        log.error("No station directories found. Check --images-root.")
        return 1

    # ── Scan images ───────────────────────────────────────────────────────
    all_records: List[Dict] = []
    n_stations = len(station_dirs)
    for idx, sdir in enumerate(station_dirs, 1):
        log.info(f"  [{idx}/{n_stations}] Scanning {sdir.name}…")
        recs = []
        try:
            recs = scan_station_folder(sdir, images_root, sha256_max)
        except Exception as exc:
            log.error(f"    FAILED {sdir.name}: {exc}\n{traceback.format_exc()}")
        log.info(f"    → {len(recs):,} images")
        all_records.extend(recs)

    if not all_records:
        log.warning("No image records collected — nothing to write.")
        return 0

    raw_df = pd.DataFrame(all_records)
    log.info(f"\nTotal image records: {len(raw_df):,} across {raw_df['station'].nunique()} stations")

    # ── Read station metadata ─────────────────────────────────────────────
    meta_df: Optional["pd.DataFrame"] = None
    if metadata_xlsx.is_file():
        try:
            meta_df = read_station_metadata(metadata_xlsx, sheet=args.sheet)
        except Exception as exc:
            log.error(f"Station metadata read failed: {exc}")
    else:
        log.warning(f"Metadata file not found: {metadata_xlsx}")

    # ── Merge ─────────────────────────────────────────────────────────────
    if meta_df is not None:
        merged_df, missing_stations = merge_with_metadata(raw_df, meta_df)
    else:
        merged_df = raw_df.copy()
        missing_stations = sorted(raw_df["station"].unique().tolist())
        log.warning("No metadata available — merged file is identical to raw.")

    # ── Station summary ───────────────────────────────────────────────────
    summary_df = build_station_summary(raw_df)
    log.info(f"Station summary: {len(summary_df)} stations")

    # ── Write outputs ─────────────────────────────────────────────────────
    _write_outputs(raw_df, merged_df, summary_df, output_dir, missing_stations)

    # ── Final report ──────────────────────────────────────────────────────
    print("\n" + "=" * 60)
    print("  IMAGE RECORDS BUILD COMPLETE")
    print("=" * 60)
    print(f"  Total images    : {len(raw_df):,}")
    print(f"  Stations        : {raw_df['station'].nunique()}")
    exif_ok  = (raw_df["exif_parse_status"] == "ok").sum()
    exif_pct = exif_ok / max(len(raw_df), 1) * 100
    print(f"  EXIF extracted  : {exif_ok:,} ({exif_pct:.1f}%)")
    print(f"  Missing metadata: {len(missing_stations)} stations")
    print(f"\n  Output → {output_dir}")
    for fname in [
        "image_records_raw.csv",
        "image_records_raw.parquet",
        "image_records_with_station_metadata.csv",
        "image_records_with_station_metadata.parquet",
        "station_image_summary.csv",
    ]:
        fp = output_dir / fname
        mark = "✓" if fp.exists() else "✗"
        print(f"    {mark} {fname}")
    print("=" * 60 + "\n")

    return 0


if __name__ == "__main__":
    sys.exit(main())
