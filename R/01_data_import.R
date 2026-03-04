# ==============================================================================
# 01_data_import.R — Excel Import, Column Naming, Reverse Scoring
# ==============================================================================
source("R/00_setup.R")

# --- Step 1: Read entire sheet without headers --------------------------------
raw_all <- read.xlsx(data_file, sheet = "Sheet1",
                     colNames = FALSE, skipEmptyRows = FALSE, skipEmptyCols = FALSE)

cat("Raw dimensions:", nrow(raw_all), "rows x", ncol(raw_all), "cols\n")

# Row 1 = Question text, Row 2 = Variable codes, Row 3 = Time labels, Row 4+ = Data
quest_vec <- as.character(raw_all[1, ])
codes_vec <- as.character(raw_all[2, ])
times_vec <- as.character(raw_all[3, ])
raw_data  <- raw_all[4:nrow(raw_all), ]

# Read legend
legend <- read.xlsx(data_file, sheet = "legend")
cat("Legend (PWS quadrants):\n")
print(legend)

cat("\nData:", nrow(raw_data), "rows x", ncol(raw_data), "cols\n")
cat("All vectors length:", length(quest_vec), length(codes_vec), length(times_vec), "\n")

# --- Step 2: Build systematic column names ------------------------------------

# Forward-fill variable codes (codes only appear at T-12 column of each item)
filled_codes <- codes_vec
current_code <- NA
for (i in seq_along(filled_codes)) {
  if (!is.na(filled_codes[i]) && filled_codes[i] != "NA") {
    current_code <- filled_codes[i]
  }
  # Assign current code to T-6 and T0 columns (which have time labels but NA code)
  if ((is.na(filled_codes[i]) || filled_codes[i] == "NA") &&
      !is.na(times_vec[i]) && times_vec[i] %in% c("T-12", "T-6", "T0")) {
    filled_codes[i] <- current_code
  }
}

# Build col_info tibble
col_info <- tibble(
  col_idx  = 1:length(codes_vec),
  code_raw = codes_vec,
  code_filled = filled_codes,
  time     = times_vec,
  question = quest_vec
) %>%
  mutate(
    col_type = case_when(
      time %in% c("T-12", "T-6", "T0") & !is.na(code_filled) & code_filled != "NA" ~ "item_data",
      str_detect(time, "_Avg$")   ~ "avg",
      str_detect(time, "Trend")   ~ "trend",
      TRUE ~ "unknown"
    ),
    # Clean time labels
    time_clean = case_when(
      time == "T-12" ~ "T12",
      time == "T-6"  ~ "T6",
      time == "T0"   ~ "T0",
      TRUE ~ time
    ),
    # Standardize variable codes (OC-6 -> OC_6 etc.)
    var_code_clean = str_replace_all(code_filled, "-", "_"),
    # Build final column name
    col_name = case_when(
      col_type == "item_data" ~ paste0(var_code_clean, "_", time_clean),
      col_type == "avg"       ~ time,
      col_type == "trend"     ~ time,
      TRUE ~ paste0("col_", col_idx)
    )
  )

# Ensure unique column names
col_names_final <- make.unique(col_info$col_name, sep = "_dup")

cat("\nSample column names (first 20):\n")
print(head(col_names_final, 20))
cat("\nSample column names (around OC area, cols 17-25):\n")
print(col_names_final[17:25])

# --- Step 3: Apply column names to data ---------------------------------------
names(raw_data) <- col_names_final

# Add respondent ID
raw_data <- raw_data %>%
  mutate(respondent_id = row_number(), .before = 1)

cat("\nData dimensions:", nrow(raw_data), "rows x", ncol(raw_data), "cols\n")

# --- Step 4: Convert data to numeric -----------------------------------------
item_cols <- names(raw_data)[str_detect(names(raw_data), "_(T12|T6|T0)$")]
cat("\nItem columns found:", length(item_cols), "\n")

raw_data <- raw_data %>%
  mutate(across(all_of(item_cols), as.numeric))

# --- Step 5: Verify item columns per construct --------------------------------
construct_def <- tribble(
  ~construct, ~prefix, ~n_items,
  "JS",   "JS_",   5,
  "OC",   "OC_",   18,
  "JE",   "JE_",   12,
  "TI",   "TI_",   6,
  "JP",   "JP_",   10,
  "JAlt", "JAlt_", 6,
  "PS",   "PS_",   3,
  "PL",   "PL_",   3,
  "IPC",  "IPC_",  3,
  "EPC",  "EPC_",  4
)

cat("\n--- Column verification ---\n")
for (i in seq_len(nrow(construct_def))) {
  ct <- construct_def$construct[i]
  for (tp in c("T12", "T6", "T0")) {
    pattern <- paste0("^", ct, "_+[0-9]+_", tp, "$")
    found <- names(raw_data)[str_detect(names(raw_data), pattern)]
    expected <- construct_def$n_items[i]
    status <- if (length(found) == expected) "OK" else "MISMATCH"
    cat(sprintf("  %4s at %s: %d/%d items [%s]\n", ct, tp, length(found), expected, status))
    if (length(found) != expected && length(found) > 0) {
      cat("    Found:", paste(found, collapse = ", "), "\n")
    }
  }
}

# --- Step 6: Identify and reverse-score items ---------------------------------
cat("\n--- Reverse-scored items detection ---\n")

# Check question text for reverse markers
reverse_check <- col_info %>%
  filter(col_type == "item_data", time == "T-12") %>%
  filter(str_detect(question, regex("®|\\(R\\)|reverse", ignore_case = TRUE))) %>%
  select(var_code_clean, question)

cat("Items with reverse markers in question text:\n")
print(reverse_check, n = 20)

# Apply reverse scoring for identified items
reverse_items <- unique(reverse_check$var_code_clean)
cat("\nReverse-scoring these items:", paste(reverse_items, collapse = ", "), "\n")

for (item in reverse_items) {
  for (tp in c("T12", "T6", "T0")) {
    col <- paste0(item, "_", tp)
    if (col %in% names(raw_data)) {
      raw_data[[col]] <- reverse_score(raw_data[[col]])
      cat("  Reverse-scored:", col, "\n")
    }
  }
}

# --- Step 7: Save processed import -------------------------------------------
saveRDS(raw_data, file.path(data_proc, "01_imported_data.rds"))
saveRDS(col_info, file.path(data_proc, "01_column_info.rds"))

cat("\n=== Data import complete ===\n")
cat("Saved to:", file.path(data_proc, "01_imported_data.rds"), "\n")
cat("Respondents:", nrow(raw_data), "\n")
cat("Total columns:", ncol(raw_data), "\n")
