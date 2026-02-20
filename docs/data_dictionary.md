# Data Dictionary

## Core Cleaned Dataset

Primary file:
- `data/raw/station_metadata/camera_trap_data_cleaned.csv`

Core fields:
- `station`: camera station identifier
- `Species`: standardized species/common category label
- `DateTimeOriginal`: event timestamp
- `Date`: date component
- `Time`: time component
- `delta.time.secs`: inter-detection interval in seconds
- `delta.time.mins`: inter-detection interval in minutes
- `delta.time.hours`: inter-detection interval in hours
- `delta.time.days`: inter-detection interval in days
- `Directory`: image directory path
- `FileName`: image filename
- `n_images`: number of images in event burst
- `latitude`: station latitude
- `longitude`: station longitude
- `setup_date`: camera setup date
- `retrieval_date`: camera retrieval date
- `Species_Original`: pre-standardization species label
- `DateTimeOriginal_Raw`: raw timestamp field

## Validation Schemas

- `config/schemas/cleaned_data.schema.json`
- `config/schemas/record_table.schema.json`
- `config/schemas/station_metadata.schema.json`

## Notes

- Legacy scripts may expect project-root filenames (`camera_trap_data_cleaned.csv`, `combined_station_records.csv`).
- Stage runner compatibility logic can hydrate these from configured canonical paths in `config/config.yml`.
