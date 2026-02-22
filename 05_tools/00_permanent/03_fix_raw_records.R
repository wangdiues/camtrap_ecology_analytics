# tools/fix_raw_records.R
# Applies two data corrections to combined_station_records.csv:
#   1. Remove 4 records where Species == station ID (RMNP_041, duplicate images)
#   2. Normalise 214 Species string variants to ~55 canonical names
# Run once before pipeline. Creates a dated backup first.

library(readr)
library(dplyr)

raw_path <- "02_data/04_raw/station_metadata/combined_station_records.csv"
backup_path <- paste0("02_data/04_raw/station_metadata/combined_station_records_backup_",
                      format(Sys.Date(), "%Y%m%d"), ".csv")

dat <- read_csv(raw_path, show_col_types = FALSE)
cat("Rows before:", nrow(dat), "\n")

# Back up original
file.copy(raw_path, backup_path, overwrite = FALSE)
cat("Backup written to:", backup_path, "\n")

# ── 1. Remove RMNP_041 station-ID-as-species records ─────────────────────────
dat <- dat |> filter(Species != "RMNP_041_Chapgontop")
cat("Rows after removing 4 bad RMNP_041 records:", nrow(dat), "\n")

# ── 2. Species name normalisation lookup ─────────────────────────────────────
species_map <- c(
  # Asiatic Golden Cat
  "Asiatic Golden cat"              = "Asiatic Golden Cat",
  "Asiatic golden cat"              = "Asiatic Golden Cat",
  "Asiatic Golden cats"             = "Asiatic Golden Cat",
  "AsiaticGolden Cats"              = "Asiatic Golden Cat",
  "Golden Cat"                      = "Asiatic Golden Cat",

  # Assamese Macaque
  "Asamee macaque"                  = "Assamese Macaque",
  "Asamese macaque"                 = "Assamese Macaque",
  "Assamese macaque"                = "Assamese Macaque",
  "Assemese Maccaque"               = "Assamese Macaque",
  "Macaque"                         = "Assamese Macaque",

  # Barking Deer
  "Barking deer"                    = "Barking Deer",

  # Black Stork
  "Black Strok"                     = "Black Stork",
  "Black strock"                    = "Black Stork",
  "Black strok"                     = "Black Stork",

  # Brown Fish Owl
  "Brown fish awl"                  = "Brown Fish Owl",

  # Tawny Fish Owl
  "Tawney fish owl"                 = "Tawny Fish Owl",
  "Twany fish owl"                  = "Tawny Fish Owl",
  "Tawny fish owl"                  = "Tawny Fish Owl",

  # Brush-tailed Porcupine
  "Asiatic brush-tailed porcupine"  = "Brush-tailed Porcupine",
  "Asiatic brush-trial porcupine"   = "Brush-tailed Porcupine",
  "Brush-tailed Porcupine"          = "Brush-tailed Porcupine",
  "Brush_tailed porcupine"          = "Brush-tailed Porcupine",
  "Bush Tail procupine"             = "Brush-tailed Porcupine",
  "Bush tail pocurpine"             = "Brush-tailed Porcupine",
  "Bush tail procupine"             = "Brush-tailed Porcupine",

  # Capped Langur
  "Capped langur"                   = "Capped Langur",

  # Chinese Pangolin
  "Chinese pangolin"                = "Chinese Pangolin",

  # Civet (generic)
  "Civets"                          = "Civet",
  "Ceivet"                          = "Civet",

  # Clouded Leopard
  "Cloaded leopard"                 = "Clouded Leopard",
  "Clouded leopard"                 = "Clouded Leopard",

  # Common Leopard
  "Commom Leopard"                  = "Common Leopard",
  "Common Laeopard"                 = "Common Leopard",
  "Common Leoprd"                   = "Common Leopard",
  "Common leopard"                  = "Common Leopard",
  "Common-Leopard"                  = "Common Leopard",
  "Black panther"                   = "Common Leopard",

  # Common Green Magpie
  "Common green megpai"             = "Common Green Magpie",
  "Common green magpie"             = "Common Green Magpie",

  # Common Palm Civet
  "Common palm Civet"               = "Common Palm Civet",
  "Common palm cievet"              = "Common Palm Civet",
  "Common palm civet"               = "Common Palm Civet",
  "Common plam civet"               = "Common Palm Civet",

  # Crab-eating Mongoose
  "Crab Eating Mongoose"            = "Crab-eating Mongoose",
  "Crab eating mongooe"             = "Crab-eating Mongoose",
  "Crab eating mongoose"            = "Crab-eating Mongoose",
  "Crab eating mongosse"            = "Crab-eating Mongoose",
  "Crab-Eating Mangoose"            = "Crab-eating Mongoose",
  "Crab-Eating Mongoose"            = "Crab-eating Mongoose",
  "Crab-Eating mongoose"            = "Crab-eating Mongoose",
  "Crab-eating Mongoose"            = "Crab-eating Mongoose",
  "Crap eating mongoose"            = "Crab-eating Mongoose",

  # Crested Serpent Eagle
  "Crested serphent eagle"          = "Crested Serpent Eagle",

  # Domestic Animals
  "Domestic Animals"                = "Domestic Animal",
  "Domesticate Animal"              = "Domestic Animal",
  "Domestice Animals"               = "Domestic Animal",
  "Domestic dog"                    = "Dog",

  # Elephant
  "Elephants"                       = "Elephant",

  # Emerald Dove
  "E.dove"                          = "Emerald Dove",
  "Emerald dove"                    = "Emerald Dove",

  # Gaur
  "Guar"                            = "Gaur",

  # Golden Langur
  "Golden langur"                   = "Golden Langur",
  "GoldenLangur"                    = "Golden Langur",
  "Golgen langur"                   = "Golden Langur",

  # Greater Racket-tailed Drongo
  "Greater Raket tailed drongo"     = "Greater Racket-tailed Drongo",

  # Greater Necklaced Laughingthrush
  "Greater neckedlaced laughingthrush" = "Greater Necklaced Laughingthrush",

  # Himalayan Black Bear
  "Asiatic black bear"              = "Himalayan Black Bear",
  "Bear"                            = "Himalayan Black Bear",
  "Himalayan  black bear"           = "Himalayan Black Bear",
  "Himalayan black bear"            = "Himalayan Black Bear",
  "Himalayan Black Bear"            = "Himalayan Black Bear",

  # Himalayan Crestless Porcupine
  "Himalayan Crestless Procupine"   = "Himalayan Crestless Porcupine",
  "Himalayan crestless porcupine"   = "Himalayan Crestless Porcupine",
  "Himalayan crestless procupine"   = "Himalayan Crestless Porcupine",

  # Himalayan Palm Civet
  "Himalayan  Palm Civet"           = "Himalayan Palm Civet",
  "Himalayan Plam Civet"            = "Himalayan Palm Civet",
  "Himalayan palm civet"            = "Himalayan Palm Civet",

  # Himalayan Serow
  "Himalayan serow"                 = "Himalayan Serow",
  "Himalyan Serow"                  = "Himalayan Serow",
  "Himlayan serow"                  = "Himalayan Serow",
  "Serow"                           = "Himalayan Serow",

  # Himalayan Yellow-throated Marten
  "Himalayan Yellow Throated Marten"    = "Himalayan Yellow-throated Marten",
  "Himalayan Yellow-Throated Marten"    = "Himalayan Yellow-throated Marten",
  "Himalayan Yellow-throated Martin"    = "Himalayan Yellow-throated Marten",
  "HimalayanYellow-throated Marten"     = "Himalayan Yellow-throated Marten",
  "Yellow Throated Marten"              = "Himalayan Yellow-throated Marten",
  "Yellow Throated Martin"              = "Himalayan Yellow-throated Marten",
  "Yellow throated Martin"              = "Himalayan Yellow-throated Marten",
  "Yellow throated marten"              = "Himalayan Yellow-throated Marten",
  "Yellow throated martin"              = "Himalayan Yellow-throated Marten",
  "Yellow-Throated Martin"              = "Himalayan Yellow-throated Marten",
  "Yellow-throared Martin"              = "Himalayan Yellow-throated Marten",
  "Yellow-throated Marten"              = "Himalayan Yellow-throated Marten",
  "Yellow-throated Martin"              = "Himalayan Yellow-throated Marten",
  "Yellow-throated marten"              = "Himalayan Yellow-throated Marten",
  "Yellow-throated martin"              = "Himalayan Yellow-throated Marten",

  # Indian Peafowl
  "Indian peafowl"                  = "Indian Peafowl",
  "Peacock"                         = "Indian Peafowl",

  # Insect
  "Insects"                         = "Insect",

  # Jungle Fowl / Red Junglefowl
  "Jungle fowl"                     = "Red Junglefowl",
  "Red Jungle Fowl"                 = "Red Junglefowl",
  "Red junglefowl"                  = "Red Junglefowl",

  # Kalij Pheasant
  "Kalig pheasant"                  = "Kalij Pheasant",
  "Kalij pheasant"                  = "Kalij Pheasant",
  "Kalij pheasent"                  = "Kalij Pheasant",

  # Large Indian Civet
  "Large Indian civet"              = "Large Indian Civet",
  "Large indian Ceivet"             = "Large Indian Civet",
  "Large indian civet"              = "Large Indian Civet",

  # Leopard Cat
  "Leopard cat"                     = "Leopard Cat",
  "Loepard Cat"                     = "Leopard Cat",

  # Malayan Giant Squirrel
  "Malayan Gaint Squirrel"          = "Malayan Giant Squirrel",
  "Malayan giant Squirel"           = "Malayan Giant Squirrel",
  "Malayan giant squirrel"          = "Malayan Giant Squirrel",

  # Marbled Cat
  "Marbled cat"                     = "Marbled Cat",

  # Masked Palm Civet
  "Mask palm civet"                 = "Masked Palm Civet",
  "Musk palm civet"                 = "Masked Palm Civet",

  # Monitor Lizard
  "Mnitor Lizard"                   = "Monitor Lizard",
  "Water monitor lizard"            = "Water Monitor Lizard",
  "water monitor lizard"            = "Water Monitor Lizard",

  # Mongoose
  "Moongose"                        = "Mongoose",

  # Porcupine (unidentified)
  "Porcopine"                       = "Porcupine",
  "Procupine"                       = "Porcupine",

  # Rodent
  "Rodents"                         = "Rodent",

  # Sambar
  "Sambar Deer"                     = "Sambar",
  "Sambar deer"                     = "Sambar",
  "Samber"                          = "Sambar",
  "Samber Deer"                     = "Sambar",
  "Spotted deer"                    = "Sambar",

  # Unknown
  "Species"                         = "Unknown",

  # Vehicle
  "Veichle"                         = "Vehicle",

  # White-crested Laughingthrush
  "White creasted laughing thrush"  = "White-crested Laughingthrush",

  # Wild Boar
  "Wild Boar"                       = "Wild Boar",
  "Wild Pig"                        = "Wild Boar",
  "Wild boar"                       = "Wild Boar",
  "Wild pig"                        = "Wild Boar",
  "WildPig"                         = "Wild Boar",

  # Woolly Hare
  "Wooly hare"                      = "Woolly Hare",

  # Wild Dog / Dhole
  "Wild Dog"                        = "Wild Dog",
  "Wild dog"                        = "Wild Dog",

  # Birds generic
  "Avian"                           = "Bird",
  "Birds"                           = "Bird",

  # Rufous-throated Partridge
  "Rufous throated partridge"       = "Rufous-throated Partridge",

  # Slaty-backed Forktail
  "Slaty backed forktail"           = "Slaty-backed Forktail",

  # Orange-headed Thrush
  "Orange headed thrush"            = "Orange-headed Thrush",

  # Scaly Thrush
  "Scaly thrush"                    = "Scaly Thrush",

  # Hill Partridge
  "Hill partridge"                  = "Hill Partridge",

  # Green-billed Malkoha
  "Green billed malkoha"            = "Green-billed Malkoha",

  # Blue Whistling Thrush
  "Blue whistling thrush"           = "Blue Whistling Thrush",

  # Blue Rock Thrush
  "Blue rock thrush"                = "Blue Rock Thrush",

  # Lesser Adjutant
  "Lesser adjutant"                 = "Lesser Adjutant",

  # Oriental Pied Hornbill
  "Oriental pied hornbill"          = "Oriental Pied Hornbill",

  # Spotted Dove
  "Spotted dove"                    = "Spotted Dove",

  # Pallas Squirrel
  "Pallas squirrel"                 = "Pallas Squirrel"
)

dat <- dat |>
  mutate(Species = dplyr::recode(Species, !!!species_map))

# ── Report ────────────────────────────────────────────────────────────────────
n_canonical <- length(unique(dat$Species))
cat("Canonical species count:", n_canonical, "\n")
cat("Top species:\n")
print(sort(table(dat$Species), decreasing = TRUE)[1:10])

write_csv(dat, raw_path)
cat("Written:", raw_path, "\n")
cat("Rows after:", nrow(dat), "\n")
