"""
Automated individual ID extraction from camera trap images.

Pipeline:
  1. Load all tiger / common_leopard images from raw image directory
  2. Crop central region (remove sky/ground margins) where animal is most likely
  3. Extract HOG + HSV colour histogram features (more discriminative than ORB)
  4. Cluster into provisional individuals using Ward agglomerative clustering
     with biologically-informed k, or DBSCAN for exploratory runs
  5. Write updated annotation CSV with auto-assigned individual IDs
  6. Export HTML review report — one section per cluster, thumbnail strip

Usage:
    python 05_tools/02_diagnostic/extract_individual_ids.py
    python 05_tools/02_diagnostic/extract_individual_ids.py --species tiger
    python 05_tools/02_diagnostic/extract_individual_ids.py --species common_leopard
    python 05_tools/02_diagnostic/extract_individual_ids.py --method agglomerative --k 10
    python 05_tools/02_diagnostic/extract_individual_ids.py --method dbscan --eps 0.35

Outputs (in 08_results/mark_recapture/auto_id/):
    auto_id_annotation.csv           — annotation template with auto individual_id
    features_{species}.npy           — raw feature matrix (numpy, for reproducibility)
    review_report_tiger.html         — visual cluster review page
    review_report_common_leopard.html

NOTE: Auto-IDs are provisional. Review the HTML report and correct any
      mis-clustered images before running 25_mark_recapture.R.
"""

import argparse
import csv
import os
import sys
import warnings
from pathlib import Path
from collections import defaultdict

import numpy as np
from PIL import Image
import cv2
from sklearn.cluster import AgglomerativeClustering, DBSCAN
from sklearn.preprocessing import StandardScaler
from sklearn.decomposition import PCA
import scipy.spatial.distance as ssd

# ── Config ────────────────────────────────────────────────────────────────────
PROJECT_ROOT = Path(__file__).resolve().parents[2]   # F:/camtrap_ecology_analytics
IMG_ROOT     = PROJECT_ROOT / "02_data" / "04_raw" / "images"
ANNOT_IN     = PROJECT_ROOT / "02_data" / "02_interim" / "individual_id_annotation_template.csv"
OUT_DIR      = PROJECT_ROOT / "08_results" / "mark_recapture" / "auto_id"
OUT_DIR.mkdir(parents=True, exist_ok=True)

TARGET_SPECIES = ["tiger", "common_leopard", "elephant"]

# Feature extraction settings
THUMB_SIZE   = (200, 150)   # thumbnail size for HTML report

# Expected individuals per species (biologically-informed; adjustable via CLI)
# Used as k for agglomerative clustering
EXPECTED_INDIVIDUALS = {
    "tiger":          10,   # ~3-5/100km², study area ~1500km² → 8-12 likely
    "common_leopard": 18,   # higher density → 15-22 likely
    "elephant":       40,   # Asian elephant herds in S-C Bhutan; ~30-50 likely
}

# Directory name aliases (handles typos in raw image folders)
SPECIES_DIR_ALIASES = {
    "elephant": ["elephant", "elephants"],
}

# Max images sampled per station (per species) for large datasets.
# Elephants trigger cameras in herds → 69k images; subsample to keep runtime tractable.
# Set 0 to use all images.
MAX_PER_STATION_DEFAULT = {
    "tiger":          0,    # 1329 images — use all
    "common_leopard": 0,    # 2045 images — use all
    "elephant":       15,   # 92 stations × 15 = ~1380 images, ~5 min runtime
}

# DBSCAN fallback settings (used if --method dbscan)
EPS_DEFAULT        = 0.30
MIN_SAMPLES_DEFAULT = 2

# ── Helpers ───────────────────────────────────────────────────────────────────

def load_image_gray(path: Path, max_dim: int = 800) -> np.ndarray | None:
    """Load image as grayscale, resize to max_dim on longest side."""
    try:
        img = cv2.imread(str(path), cv2.IMREAD_GRAYSCALE)
        if img is None:
            return None
        h, w = img.shape[:2]
        scale = max_dim / max(h, w)
        if scale < 1.0:
            img = cv2.resize(img, (int(w * scale), int(h * scale)),
                             interpolation=cv2.INTER_AREA)
        return img
    except Exception:
        return None


def animal_crop(img: np.ndarray, margin: float = 0.15) -> np.ndarray:
    """
    Simple animal-region crop: remove top/bottom margin (sky/ground),
    keep centre strip where animal is most likely to be.
    For camera traps the animal is usually in the centre-lower portion.
    """
    h, w = img.shape[:2]
    top    = int(h * margin)
    bottom = int(h * (1 - margin * 0.5))
    left   = int(w * margin)
    right  = int(w * (1 - margin))
    crop = img[top:bottom, left:right]
    return crop if crop.size > 0 else img


def extract_features(img: np.ndarray) -> np.ndarray | None:
    """
    Extract combined HOG + colour histogram feature vector.
    HOG captures edge/gradient patterns (stripe/rosette texture).
    HSV histogram captures colour distribution differences.
    Both are fast, work without GPU, and are more informative than ORB mean-pool.
    """
    try:
        h, w = img.shape[:2]
        # Resize to fixed size for consistent HOG
        img_resized = cv2.resize(img, (128, 128), interpolation=cv2.INTER_AREA)

        # HOG features (grayscale)
        win_size   = (128, 128)
        block_size = (16, 16)
        block_str  = (8, 8)
        cell_size  = (8, 8)
        n_bins     = 9
        hog = cv2.HOGDescriptor(win_size, block_size, block_str, cell_size, n_bins)
        hog_feat = hog.compute(img_resized).flatten()

        # Colour histogram in HSV (load colour version separately)
        img_bgr = cv2.cvtColor(img, cv2.COLOR_GRAY2BGR)  # placeholder; see below
        hsv     = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2HSV)
        h_hist  = cv2.calcHist([hsv], [0], None, [16], [0, 180]).flatten()
        s_hist  = cv2.calcHist([hsv], [1], None, [16], [0, 256]).flatten()
        v_hist  = cv2.calcHist([hsv], [2], None, [16], [0, 256]).flatten()
        col_feat = np.concatenate([h_hist, s_hist, v_hist])
        col_feat = col_feat / (col_feat.sum() + 1e-8)   # normalise

        feat = np.concatenate([hog_feat, col_feat])
        return feat.astype(np.float32)
    except Exception:
        return None


def extract_features_colour(img_bgr: np.ndarray) -> np.ndarray | None:
    """
    Full-colour feature extraction: HOG on grayscale + HSV histogram.
    Preferred over grayscale-only when colour image is available.
    """
    try:
        gray       = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2GRAY)
        img_gray_r = cv2.resize(gray, (128, 128), interpolation=cv2.INTER_AREA)

        win_size   = (128, 128)
        block_size = (16, 16)
        block_str  = (8, 8)
        cell_size  = (8, 8)
        n_bins     = 9
        hog_desc = cv2.HOGDescriptor(win_size, block_size, block_str, cell_size, n_bins)
        hog_feat = hog_desc.compute(img_gray_r).flatten()

        hsv      = cv2.cvtColor(img_bgr, cv2.COLOR_BGR2HSV)
        h_hist   = cv2.calcHist([hsv], [0], None, [32], [0, 180]).flatten()
        s_hist   = cv2.calcHist([hsv], [1], None, [32], [0, 256]).flatten()
        v_hist   = cv2.calcHist([hsv], [2], None, [32], [0, 256]).flatten()
        col_feat = np.concatenate([h_hist, s_hist, v_hist])
        col_feat = col_feat / (col_feat.sum() + 1e-8)

        feat = np.concatenate([hog_feat, col_feat])
        return feat.astype(np.float32)
    except Exception:
        return None


def load_image_colour(path: Path, max_dim: int = 800) -> np.ndarray | None:
    """Load image as BGR colour, resize."""
    try:
        img = cv2.imread(str(path), cv2.IMREAD_COLOR)
        if img is None:
            return None
        h, w = img.shape[:2]
        scale = max_dim / max(h, w)
        if scale < 1.0:
            img = cv2.resize(img, (int(w * scale), int(h * scale)),
                             interpolation=cv2.INTER_AREA)
        return img
    except Exception:
        return None


def cluster_individuals_agglomerative(feat_matrix: np.ndarray, k: int) -> np.ndarray:
    """Ward agglomerative clustering with fixed k (number of expected individuals)."""
    # PCA to 50 dims for speed (if needed)
    n_samples, n_feats = feat_matrix.shape
    if n_feats > 50:
        n_comp = min(50, n_samples - 1)
        feat_matrix = PCA(n_components=n_comp, random_state=42).fit_transform(feat_matrix)

    # Standardise
    feat_std = StandardScaler().fit_transform(feat_matrix)
    k = min(k, n_samples)
    agg = AgglomerativeClustering(n_clusters=k, linkage="ward")
    return agg.fit_predict(feat_std)


def cluster_individuals_dbscan(feat_matrix: np.ndarray, eps: float,
                               min_samples: int) -> np.ndarray:
    """DBSCAN on standardised feature matrix (Euclidean distance)."""
    n_samples, n_feats = feat_matrix.shape
    if n_feats > 50:
        n_comp = min(50, n_samples - 1)
        feat_matrix = PCA(n_components=n_comp, random_state=42).fit_transform(feat_matrix)
    feat_std = StandardScaler().fit_transform(feat_matrix)
    db = DBSCAN(eps=eps, min_samples=min_samples, metric="euclidean", n_jobs=-1)
    return db.fit_predict(feat_std)


def make_thumbnail_b64(path: Path, size: tuple = THUMB_SIZE) -> str:
    """Return base64-encoded JPEG thumbnail for HTML embedding."""
    import base64
    import io
    try:
        img = Image.open(path).convert("RGB")
        img.thumbnail(size, Image.LANCZOS)
        buf = io.BytesIO()
        img.save(buf, format="JPEG", quality=60)
        return base64.b64encode(buf.getvalue()).decode()
    except Exception:
        return ""


def write_html_report(species: str, image_paths: list, labels: np.ndarray,
                      prefix: str, out_path: Path) -> None:
    """Write an HTML file with one section per cluster, thumbnails in rows."""
    cluster_ids = sorted(set(labels))
    n_noise     = (labels == -1).sum()

    html = [
        "<!DOCTYPE html><html><head><meta charset='utf-8'>",
        f"<title>Individual ID Review — {species}</title>",
        "<style>",
        "body{font-family:sans-serif;margin:20px}",
        ".cluster{border:2px solid #4575B4;margin:15px 0;padding:10px;border-radius:6px}",
        ".noise{border-color:#D73027}",
        ".cluster-title{font-size:1.2em;font-weight:bold;margin-bottom:8px}",
        ".thumbs{display:flex;flex-wrap:wrap;gap:6px}",
        ".thumb{text-align:center;font-size:11px}",
        "img{border:1px solid #ccc;border-radius:3px}",
        "</style></head><body>",
        f"<h1>Auto Individual ID — {species.replace('_',' ').title()}</h1>",
        f"<p><b>{len(cluster_ids)} clusters</b> found "
        f"({n_noise} noise/unassigned images shown at bottom)</p>",
        "<p style='color:#888'>Review each cluster: images in the same cluster "
        "are predicted to be the same individual. "
        "Correct the <code>individual_id</code> column in "
        "<code>auto_id_annotation.csv</code> if wrong.</p>",
        "<hr>",
    ]

    for cid in cluster_ids:
        idxs = np.where(labels == cid)[0]
        ind_name = f"{prefix}_{cid:03d}" if cid >= 0 else "NOISE / UNASSIGNED"
        css_cls  = "cluster noise" if cid == -1 else "cluster"

        html.append(f"<div class='{css_cls}'>")
        html.append(f"<div class='cluster-title'>{ind_name} "
                    f"({len(idxs)} image{'s' if len(idxs)!=1 else ''})</div>")
        html.append("<div class='thumbs'>")

        for idx in idxs[:50]:   # cap at 50 thumbnails per cluster
            p    = image_paths[idx]
            b64  = make_thumbnail_b64(Path(p))
            fname = Path(p).name
            station = Path(p).parts[-3]
            dt    = fname.split("-")[1] if "-" in fname else ""
            lbl   = f"{station}<br>{dt}"
            if b64:
                html.append(
                    f"<div class='thumb'>"
                    f"<img src='data:image/jpeg;base64,{b64}' "
                    f"width='{THUMB_SIZE[0]}' height='{THUMB_SIZE[1]}' "
                    f"title='{fname}'>"
                    f"<br>{lbl}</div>"
                )
        if len(idxs) > 50:
            html.append(f"<div style='align-self:center'>... and {len(idxs)-50} more</div>")
        html.append("</div></div>")

    html.append("</body></html>")
    out_path.write_text("\n".join(html), encoding="utf-8")


# ── Main pipeline ─────────────────────────────────────────────────────────────

def process_species(species: str, eps: float, min_samples: int,
                    method: str = "agglomerative", k_override: int = 0,
                    max_per_station: int = -1) -> dict:
    """Run full pipeline for one species. Returns {image_path: individual_id}."""
    prefix_map = {"tiger": "TIGER", "common_leopard": "LEO", "elephant": "ELEP"}
    prefix = prefix_map.get(species, species.upper()[:5])
    k_ind  = k_override if k_override > 0 else EXPECTED_INDIVIDUALS.get(species, 10)

    # Per-station image cap: use CLI override if provided, else species default
    if max_per_station < 0:
        cap = MAX_PER_STATION_DEFAULT.get(species, 0)
    else:
        cap = max_per_station

    # Directory name aliases (e.g. "elephants" typo)
    sp_dirs = SPECIES_DIR_ALIASES.get(species, [species])

    # Gather image paths, applying per-station cap
    import random as _random
    _random.seed(42)
    img_paths = []
    for stn_dir in sorted(IMG_ROOT.iterdir()):
        stn_imgs = []
        for sp_dir_name in sp_dirs:
            sp_dir = stn_dir / sp_dir_name
            if sp_dir.is_dir():
                stn_imgs.extend(sorted(sp_dir.glob("*.jpg")))
        if cap > 0 and len(stn_imgs) > cap:
            stn_imgs = _random.sample(stn_imgs, cap)
        img_paths.extend(sorted(stn_imgs))

    print(f"\n{'='*60}")
    print(f"Species: {species}  |  Images: {len(img_paths)}  |  k={k_ind}")
    print(f"{'='*60}")

    if len(img_paths) == 0:
        print("  No images found. Skipping.")
        return {}

    # Step 1: Extract HOG + colour histogram features
    print(f"  Extracting HOG + HSV histogram features...")
    features = []
    failed = 0
    # Suppress OpenCV JPEG warnings (harmless extraneous bytes from camera traps)
    os.environ["OPENCV_LOG_LEVEL"] = "ERROR"
    for i, p in enumerate(img_paths):
        if i % 200 == 0:
            print(f"    {i}/{len(img_paths)}", flush=True)
        img_bgr = load_image_colour(p)
        if img_bgr is None:
            features.append(None)
            failed += 1
            continue
        crop_bgr = cv2.cvtColor(
            animal_crop(cv2.cvtColor(img_bgr, cv2.COLOR_BGR2GRAY)),
            cv2.COLOR_GRAY2BGR
        )
        # Use full colour crop for feature extraction
        h, w = img_bgr.shape[:2]
        margin = 0.15
        top    = int(h * margin); bottom = int(h * (1 - margin * 0.5))
        left   = int(w * margin); right  = int(w * (1 - margin))
        crop_c = img_bgr[top:bottom, left:right]
        if crop_c.size == 0:
            crop_c = img_bgr
        feat = extract_features_colour(crop_c)
        features.append(feat)

    valid_mask  = [f is not None for f in features]
    valid_idx   = [i for i, ok in enumerate(valid_mask) if ok]
    valid_paths = [img_paths[i] for i in valid_idx]
    valid_feats = np.array([features[i] for i in valid_idx])

    print(f"  Features extracted: {len(valid_idx)}/{len(img_paths)} ({failed} failed)")

    if len(valid_idx) < 3:
        print("  Too few valid features. Skipping clustering.")
        return {}

    # Step 2: Cluster
    if method == "agglomerative":
        print(f"  Clustering: Ward agglomerative, k={k_ind}...")
        labels = cluster_individuals_agglomerative(valid_feats, k=k_ind)
        n_clusters = len(set(labels))
        n_noise    = 0
    else:
        print(f"  Clustering: DBSCAN eps={eps}, min_samples={min_samples}...")
        labels = cluster_individuals_dbscan(valid_feats, eps=eps, min_samples=min_samples)
        n_clusters = len(set(labels)) - (1 if -1 in labels else 0)
        n_noise    = (labels == -1).sum()

    print(f"  Clusters found: {n_clusters}  |  Noise/unassigned: {n_noise}")

    # Save feature matrix for reproducibility
    np.save(OUT_DIR / f"features_{species}.npy", valid_feats)

    # Step 4: Build individual_id map (path → ID string)
    id_map = {}
    for i, (path, label) in enumerate(zip(valid_paths, labels)):
        if label >= 0:
            ind_id = f"{prefix}_{label + 1:03d}"
        else:
            ind_id = f"{prefix}_UNASSIGNED"
        id_map[str(path)] = ind_id

    # Images that failed feature extraction → UNKNOWN
    for i in set(range(len(img_paths))) - set(valid_idx):
        id_map[str(img_paths[i])] = f"{prefix}_UNKNOWN"

    # Step 5: Write HTML review report
    print(f"  Writing HTML review report...")
    html_path = OUT_DIR / f"review_report_{species}.html"
    write_html_report(species, [str(p) for p in valid_paths], labels,
                      prefix, html_path)
    print(f"  Report: {html_path}")

    return id_map


def _parse_elephant_row(img_path_abs: Path, species: str,
                        ind_id: str, fieldnames: list) -> dict:
    """
    Build a CSV row dict for an image that has no template entry.
    Parses filename convention: STATION-YYYY-MM-DD_HH-MM-SS-CAMERA_ID.jpg
    Returns a dict with all fieldnames, filling blanks for unknown fields.
    """
    import re
    fname = img_path_abs.name                   # e.g. PWS_001_Chakamari-2022-03-31_14-43-15-CA700701.jpg
    station = img_path_abs.parent.parent.name   # e.g. PWS_001_Chakamari (two levels up from file)

    # Relative image path (project-root-relative, forward slashes)
    try:
        rel = img_path_abs.relative_to(PROJECT_ROOT)
        rel_path = str(rel).replace("\\", "/")
    except ValueError:
        rel_path = str(img_path_abs).replace("\\", "/")

    # Parse date / time / camera from filename
    # Pattern: ANYTHING-YYYY-MM-DD_HH-MM-SS-CAMERA.jpg
    m = re.search(r"-(\d{4}-\d{2}-\d{2})_(\d{2})-(\d{2})-(\d{2})-(.+)\.jpg$",
                  fname, re.IGNORECASE)
    if m:
        date_str   = m.group(1)                 # YYYY-MM-DD
        time_str   = f"{m.group(2)}:{m.group(3)}:{m.group(4)}"   # HH:MM:SS
        camera_id  = m.group(5)
    else:
        date_str  = ""
        time_str  = ""
        camera_id = ""

    row = {fn: "" for fn in fieldnames}
    row["image_path"]    = rel_path
    row["station"]       = station
    row["species"]       = species
    row["date"]          = date_str
    row["time"]          = time_str
    row["camera_id"]     = camera_id
    row["individual_id.x"] = ""
    row["flank_visible"] = ""
    row["image_quality"] = "AUTO-ID PROVISIONAL"
    row["notes"]         = "AUTO-ID provisional — review HTML report"
    row["burst_group"]   = ""
    row["individual_id.y"] = ind_id
    row["individual_id"]   = ind_id
    return row


def update_annotation_csv(id_maps: dict) -> None:
    """Merge auto IDs back into annotation CSV and write to auto_id/.

    For species already present in the template (tiger, common_leopard):
      updates existing rows' individual_id column.
    For NEW species not in the template (elephant):
      appends new rows generated from the found image paths.
    """
    if not ANNOT_IN.exists():
        print(f"\nAnnotation template not found: {ANNOT_IN}")
        return

    rows = []
    with open(ANNOT_IN, newline="", encoding="utf-8") as f:
        reader = csv.DictReader(f)
        fieldnames = list(reader.fieldnames or [])
        for row in reader:
            rows.append(row)

    # Ensure individual_id columns exist in fieldnames
    for col in ("individual_id.y", "individual_id"):
        if col not in fieldnames:
            fieldnames.append(col)

    # Species present in the template
    template_species = set(r.get("species", "") for r in rows)

    # Step 1: update existing rows (tiger / common_leopard)
    updated = 0
    for row in rows:
        img_path = row.get("image_path", "").replace("\\", "/")
        species  = row.get("species", "")
        if species not in id_maps:
            continue
        fname = img_path.split("/")[-1]
        for raw_path, ind_id in id_maps[species].items():
            rp = raw_path.replace("\\", "/")
            if rp.endswith(fname) or rp == img_path:
                row["individual_id.y"] = ind_id
                row["individual_id"]   = ind_id
                updated += 1
                break

    # Step 2: append rows for species NOT in the template (e.g. elephant)
    appended = 0
    for species, path_id_map in id_maps.items():
        if species in template_species:
            continue
        print(f"  Appending {len(path_id_map)} rows for new species: {species}")
        for raw_path, ind_id in path_id_map.items():
            new_row = _parse_elephant_row(Path(raw_path), species, ind_id, fieldnames)
            rows.append(new_row)
            appended += 1

    out_csv = OUT_DIR / "auto_id_annotation.csv"
    with open(out_csv, "w", newline="", encoding="utf-8") as f:
        writer = csv.DictWriter(f, fieldnames=fieldnames)
        writer.writeheader()
        writer.writerows(rows)

    print(f"\nAnnotation CSV written: {out_csv}")
    print(f"  Rows updated (existing species): {updated}/{len(rows) - appended}")
    print(f"  Rows appended (new species):     {appended}")
    print(f"\nNEXT STEPS:")
    print(f"  1. Open the HTML review reports in a browser:")
    for sp in id_maps:
        print(f"       {OUT_DIR / f'review_report_{sp}.html'}")
    print(f"  2. Check each cluster — images in the same cluster = same individual")
    print(f"  3. Correct any wrong assignments in auto_id_annotation.csv")
    print(f"  4. Copy the corrected file to:")
    print(f"       {ANNOT_IN}")
    print(f"  5. Run: $RSCRIPT run_stage.R mark_recapture")


# ── Entry point ───────────────────────────────────────────────────────────────

def main():
    parser = argparse.ArgumentParser(
        description="Auto individual ID from camera trap images using HOG+HSV features"
    )
    parser.add_argument("--species", choices=TARGET_SPECIES + ["all"], default="all",
                        help="Species to process (default: all)")
    parser.add_argument("--method", choices=["agglomerative", "dbscan"],
                        default="agglomerative",
                        help="Clustering method (default: agglomerative)")
    parser.add_argument("--k", type=int, default=0,
                        help="Number of individuals for agglomerative clustering "
                             "(0 = use EXPECTED_INDIVIDUALS dict)")
    parser.add_argument("--eps", type=float, default=EPS_DEFAULT,
                        help=f"DBSCAN eps distance threshold (default: {EPS_DEFAULT})")
    parser.add_argument("--min-samples", type=int, default=MIN_SAMPLES_DEFAULT,
                        help=f"DBSCAN min_samples (default: {MIN_SAMPLES_DEFAULT})")
    parser.add_argument("--max-per-station", type=int, default=-1,
                        help="Max images sampled per station (0=all, -1=species default)")
    args = parser.parse_args()

    species_list = TARGET_SPECIES if args.species == "all" else [args.species]

    print("=" * 60)
    print("Camera Trap Automated Individual ID")
    print(f"  Species  : {', '.join(species_list)}")
    print(f"  Method   : {args.method}")
    if args.method == "agglomerative":
        print(f"  k        : {args.k if args.k > 0 else 'auto (EXPECTED_INDIVIDUALS)'}")
    else:
        print(f"  DBSCAN   : eps={args.eps}, min_samples={args.min_samples}")
    cap_str = str(args.max_per_station) if args.max_per_station >= 0 else "species default"
    print(f"  Station cap: {cap_str}")
    print(f"  Output   : {OUT_DIR}")
    print("=" * 60)

    id_maps = {}
    for sp in species_list:
        id_map = process_species(sp, eps=args.eps, min_samples=args.min_samples,
                                 method=args.method, k_override=args.k,
                                 max_per_station=args.max_per_station)
        if id_map:
            id_maps[sp] = id_map

    if id_maps:
        update_annotation_csv(id_maps)
    else:
        print("\nNo individuals identified. Check image paths and try adjusting parameters.")


if __name__ == "__main__":
    main()
