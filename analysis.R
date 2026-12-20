# Where do people leaving Munich go, is anyone building there,
# and do they still work in Munich?
#
# Runs from start to finish from the repository root:
#   Rscript analysis.R
# Inputs:  data/*.csv and data/oberbayern_districts.gpkg (BKG VG250-EW, Oberbayern only)
# Outputs: output/*.csv (tables for the post) and output/figure_map.png
#
# Packages: sf, dplyr, tidyr, readr, ggplot2, patchwork, scales

suppressPackageStartupMessages({
  library(sf)
  library(dplyr)
  library(tidyr)
  library(readr)
  library(ggplot2)
  library(patchwork)
  library(scales)
})

# District names contain umlauts: make sure R treats text as UTF-8
if (!l10n_info()$`UTF-8`) for (loc in c("en_US.UTF-8", "C.UTF-8")) if (nzchar(suppressWarnings(Sys.setlocale("LC_CTYPE", loc)))) break
dir.create("output", showWarnings = FALSE)

# ---------------------------------------------------------------------------
# 0. Settings
# ---------------------------------------------------------------------------
baseline_years <- 2020:2021   # low interest rates (COVID caveat)
main_years     <- 2022:2025   # after the 2022 rate turn
munich_ags     <- "09162"     # city of Munich (kreisfreie Stadt)
lk_munich_ags  <- "09184"     # Landkreis München
region14_ags   <- c("09174", "09175", "09177", "09178", "09179",
                    "09181", "09184", "09188")  # Planning Region 14 Landkreise
shape_path     <- "data/oberbayern_districts.gpkg"   # cut from BKG VG250-EW, layer VG250_KRS
repo_url       <- "github.com/ChanceZahn/munich-umland"   # change to your repository address

# People per household, used to turn movers into dwellings needed.
# If data/household_size_zensus2022.csv exists (columns ags, persons_per_household),
# the census value for each district is used; otherwise the two assumptions below.
hh_size_low    <- 2.0
hh_size_high   <- 2.5
hh_file        <- "data/household_size_zensus2022.csv"
completions_file <- "data/completions_oberbayern_2020_2025.csv"   # optional: ags, year, dwellings_completed

# Edit after looking at the results: the title should state the finding.
fig_title    <- "Leaving Munich for the Umland?\nThe districts that take the most movers aren't building enough either"
fig_source   <- paste(
  "Sources: Statistisches Amt München (migration); Bayerisches Landesamt für Statistik (permits);",
  "population and boundaries © BKG/Destatis (2026), dl-de/by-2-0.\nCode and data:", repo_url
)

# ---------------------------------------------------------------------------
# 1. Load data
# ---------------------------------------------------------------------------
read_ags <- function(path) read_csv(path, col_types = cols(ags = col_character(), .default = col_guess()),
                                    show_col_types = FALSE)

pop        <- read_ags("data/population_oberbayern_2025-12-31.csv") |>
  rename(population = `population_2025-12-31`)
migration  <- read_ags("data/migration_munich_oberbayern_2020_2025.csv")
permits    <- read_ags("data/permits_oberbayern_2020_2025.csv")
commuters  <- read_ags("data/commuters_into_munich_2025.csv") |>
  rename(commuters_2025 = `commuters_into_munich_2025-06-30`)
totals     <- read_csv("data/munich_migration_totals_2020_2025.csv", show_col_types = FALSE)
rates      <- read_csv("data/mortgage_rate_10y_plus_monthly.csv", show_col_types = FALSE)

# Tidy district names and types from the population file (single source of names)
pop <- pop |>
  mutate(type = if_else(grepl("kreisfrei", type, ignore.case = TRUE), "kreisfreie Stadt", "Landkreis"),
         label = if_else(type == "kreisfreie Stadt" & ags != munich_ags, paste(district, "(Stadt)"),
                 if_else(ags == lk_munich_ags, "München (Landkreis)",
                 if_else(ags == munich_ags, "München (Stadt)", district))))

# ---------------------------------------------------------------------------
# 2. Checks (stop if the inputs are not what we expect)
# ---------------------------------------------------------------------------
stopifnot(nrow(pop) == 23)
stopifnot(all(migration$net_gain_for_district ==
              migration$moved_from_munich_to_district - migration$moved_to_munich_from_district))
stopifnot(n_distinct(migration$ags) == 22, !munich_ags %in% migration$ags)
stopifnot(n_distinct(permits$ags) == 23, all(range(permits$year) == c(2020, 2025)))

# Oberbayern totals printed in the sources (moves in to Munich, moves out of Munich)
ob_printed <- tribble(~year, ~in_ob, ~out_ob,
  2020, 24372, 35474, 2021, 25227, 36559, 2022, 25420, 38551,
  2023, 25358, 38928, 2024, 24713, 32868, 2025, 24549, 31289)
ob_check <- migration |> group_by(year) |>
  summarise(in_ob = sum(moved_to_munich_from_district), out_ob = sum(moved_from_munich_to_district)) |>
  inner_join(ob_printed, by = "year", suffix = c("", "_printed"))
stopifnot(all(ob_check$in_ob == ob_check$in_ob_printed), all(ob_check$out_ob == ob_check$out_ob_printed))

# ---------------------------------------------------------------------------
# 3. District table: gross flows, net flows, permits, commuters
# ---------------------------------------------------------------------------
period_of <- function(y) case_when(y %in% baseline_years ~ "2020_21", y %in% main_years ~ "2022_25")

flows <- migration |>
  mutate(period = period_of(year)) |>
  group_by(ags, period) |>
  summarise(n_years   = n_distinct(year),
            from_munich = sum(moved_from_munich_to_district) / n_years,  # Munich -> district, per year
            to_munich   = sum(moved_to_munich_from_district) / n_years,  # district -> Munich, per year
            net         = from_munich - to_munich,
            .groups = "drop") |>
  select(-n_years)

builds <- permits |>
  mutate(period = period_of(year)) |>
  group_by(ags, period) |>
  summarise(permits = sum(dwellings_all_measures) / n_distinct(year), .groups = "drop")

district <- pop |>
  select(ags, label, type, population) |>
  left_join(flows  |> pivot_wider(names_from = period, values_from = c(from_munich, to_munich, net)), by = "ags") |>
  left_join(builds |> pivot_wider(names_from = period, values_from = permits, names_prefix = "permits_"), by = "ags") |>
  left_join(commuters |> select(ags, commuters_2025), by = "ags") |>
  mutate(
    k = population / 1000,
    from_munich_per1000_2022_25 = from_munich_2022_25 / k,
    to_munich_per1000_2022_25   = to_munich_2022_25 / k,
    net_per1000_2020_21         = net_2020_21 / k,
    net_per1000_2022_25         = net_2022_25 / k,
    permits_per1000_2020_21     = permits_2020_21 / k,
    permits_per1000_2022_25     = permits_2022_25 / k,
    permits_change_pct          = 100 * (permits_2022_25 / permits_2020_21 - 1),
    commuters_per1000_2025      = commuters_2025 / k,
    in_region14                 = ags %in% region14_ags
  ) |>
  select(-k) |>
  arrange(desc(net_per1000_2022_25))

write_csv(district |> mutate(across(where(is.double), ~ round(.x, 1))), "output/district_table.csv")

# ---------------------------------------------------------------------------
# 3b. Do the permits keep up with the movers? Movers -> households -> dwellings needed
# ---------------------------------------------------------------------------
hh <- if (file.exists(hh_file)) read_ags(hh_file) |> select(ags, persons_per_household) else NULL
absorb <- district |>
  filter(ags != munich_ags) |>
  select(ags, label, in_region14, net_2022_25, permits_2022_25) |>
  mutate(households_low_size  = net_2022_25 / hh_size_high,   # bigger households -> fewer dwellings
         households_high_size = net_2022_25 / hh_size_low,
         share_of_permits_min = 100 * households_low_size / permits_2022_25,
         share_of_permits_max = 100 * households_high_size / permits_2022_25)
if (!is.null(hh)) {
  absorb <- absorb |> left_join(hh, by = "ags") |>
    mutate(households_census = net_2022_25 / persons_per_household,
           share_of_permits_census = 100 * households_census / permits_2022_25)
}
if (file.exists(completions_file)) {
  comp <- read_ags(completions_file) |> filter(year %in% main_years) |>
    group_by(ags) |> summarise(completions_2022_25 = sum(dwellings_completed) / n_distinct(year), .groups = "drop")
  absorb <- absorb |> left_join(comp, by = "ags") |>
    mutate(share_of_completions_min = 100 * households_low_size / completions_2022_25,
           share_of_completions_max = 100 * households_high_size / completions_2022_25)
  if (!is.null(hh)) absorb <- absorb |> mutate(share_of_completions_census = 100 * households_census / completions_2022_25)
}
absorb <- absorb |> arrange(desc(share_of_permits_max))
write_csv(absorb |> mutate(across(where(is.double), ~ round(.x, 1))), "output/movers_vs_permits.csv")

r14 <- absorb |> filter(in_region14) |>
  summarise(net = sum(net_2022_25), permits = sum(permits_2022_25))


# ---------------------------------------------------------------------------
# 4. Year-by-year flows between Munich and the ring (Region 14) and the rest of Oberbayern
# ---------------------------------------------------------------------------
by_year <- migration |>
  mutate(area = if_else(ags %in% region14_ags, "Region 14 Landkreise", "Rest of Oberbayern")) |>
  group_by(year, area) |>
  summarise(moved_from_munich = sum(moved_from_munich_to_district),
            moved_to_munich   = sum(moved_to_munich_from_district),
            net_for_area      = moved_from_munich - moved_to_munich, .groups = "drop") |>
  full_join(permits |>
              mutate(area = case_when(ags == munich_ags ~ "City of Munich",
                                      ags %in% region14_ags ~ "Region 14 Landkreise",
                                      TRUE ~ "Rest of Oberbayern")) |>
              group_by(year, area) |> summarise(permits = sum(dwellings_all_measures), .groups = "drop"),
            by = c("year", "area"))
write_csv(by_year, "output/flows_by_year.csv")

rates_by_year <- rates |> group_by(year) |>
  summarise(mortgage_rate_10y_plus = round(mean(effective_rate_pct_fixed_over_10y), 2),
            months = n(), .groups = "drop") |>
  filter(year >= 2020)
write_csv(rates_by_year, "output/mortgage_rates_by_year.csv")

# ---------------------------------------------------------------------------
# 5. Numbers for the post (printed to the console)
# ---------------------------------------------------------------------------
fmt <- function(x, d = 1) formatC(x, format = "f", digits = d, big.mark = ",")

cat("\n=== District table, yearly averages 2022-25 (sorted by net arrivals from Munich per 1,000) ===\n")
district |>
  transmute(District = label,
            `From Munich` = round(from_munich_2022_25),
            `To Munich`   = round(to_munich_2022_25),
            Net           = round(net_2022_25),
            `Net /1000`   = round(net_per1000_2022_25, 1),
            `Net /1000 20-21` = round(net_per1000_2020_21, 1),
            `Permits /1000` = round(permits_per1000_2022_25, 1),
            `Permits chg %` = round(permits_change_pct),
            `Commuters /1000` = round(commuters_per1000_2025)) |>
  as.data.frame() |> print(row.names = FALSE)

ring <- district |> filter(ags != munich_ags)
cat("\nRank correlation across the 22 districts, 2022-25 (descriptive only):\n")
cat("  net arrivals from Munich vs permits, per 1,000:",
    fmt(cor(ring$net_per1000_2022_25, ring$permits_per1000_2022_25, method = "spearman"), 2), "\n")
cat("  net arrivals from Munich vs commuters into Munich, per 1,000:",
    fmt(cor(ring$net_per1000_2022_25, ring$commuters_per1000_2025, method = "spearman"), 2), "\n")

cat("\n=== Movers from Munich as households, compared with dwellings permitted, yearly 2022-25 ===\n")
cat(sprintf("Assumed household size %.1f to %.1f persons%s\n", hh_size_low, hh_size_high,
            if (!is.null(hh)) "; census values also shown" else " (census file not yet added)"))
print(absorb |> mutate(across(where(is.double), ~ round(.x))) |> as.data.frame(), row.names = FALSE)
cat(sprintf("Region 14 Landkreise: %s net movers from Munich per year; %s dwellings permitted per year; Munich movers alone would need %d-%d%% of them\n",
            fmt(r14$net, 0), fmt(r14$permits, 0),
            round(100 * r14$net / hh_size_high / r14$permits), round(100 * r14$net / hh_size_low / r14$permits)))

cat("\n=== The other half: where Munich's own new residents come from (net, per year) ===\n")
totals |> select(year, component, net_for_munich) |>
  pivot_wider(names_from = component, values_from = net_for_munich) |>
  as.data.frame() |> print(row.names = FALSE)
cat("Reading: Munich loses residents to the rest of Germany (mostly Bavaria, mostly the Umland) and to 'unknown'\n",
    "(probably mostly removals from the register; not confirmed by the source), and gains them from abroad. Arrivals from abroad keep demand in the city high\n",
    "while the movers to the Umland add demand there.\n")

cat("\n=== Munich <-> Region 14 Landkreise and rest of Oberbayern, by year ===\n")
print(as.data.frame(by_year), row.names = FALSE)

cat("\n=== City of Munich, all moves by origin/destination (incl. 'unknown') ===\n")
print(as.data.frame(totals), row.names = FALSE)

cat("\n=== Mortgage rates, fixed over 10 years, yearly average (%) ===\n")
print(as.data.frame(rates_by_year), row.names = FALSE)

# ---------------------------------------------------------------------------
# 6. Figures: two maps side by side (static), and the same maps year by year (animated)
# ---------------------------------------------------------------------------
shapes_base <- st_read(shape_path, quiet = TRUE) |>
  filter(GF == 4, substr(AGS, 1, 3) == "091") |>
  select(ags = AGS, geometry)

# Only Munich is labelled; district names and figures go in the post and the README
munich_label <- shapes_base |> filter(ags == munich_ags) |>
  st_set_agr("constant") |> st_point_on_surface() |>
  mutate(x = st_coordinates(geometry)[, 1], y = st_coordinates(geometry)[, 2]) |>
  st_drop_geometry()

# Yearly values per district (for the animation) and the 2022-25 average (static map)
yearly <- pop |> select(ags, population) |>
  cross_join(tibble(year = 2020:2025)) |>
  left_join(migration |> select(ags, year, net_gain_for_district), by = c("ags", "year")) |>
  left_join(permits |> select(ags, year, dwellings_all_measures), by = c("ags", "year")) |>
  mutate(net_per1000     = net_gain_for_district / (population / 1000),
         permits_per1000 = dwellings_all_measures / (population / 1000))

# The static map uses its own colour range; the animation uses one fixed range so every frame is comparable
lim_net     <- range(c(yearly$net_per1000, district$net_per1000_2022_25), na.rm = TRUE)
lim_permits <- range(c(yearly$permits_per1000, district$permits_per1000_2022_25), na.rm = TRUE)

legend_net     <- "People moving from Munich, minus people moving to Munich,\nper 1,000 residents per year"
legend_permits <- "Dwellings approved for construction (building permits),\nper 1,000 residents per year"

map_theme <- theme_void(base_size = 11) +
  theme(legend.position = "bottom",
        legend.title = element_text(size = 8.5, colour = "grey25"),
        legend.key.width = unit(1.6, "cm"), legend.key.height = unit(0.3, "cm"),
        plot.title = element_text(face = "bold", size = 11))

draw_maps <- function(values, subtitle, lim_n = lim_net, lim_p = lim_permits, year_label = NULL) {
  # values: tibble with ags, net, permits; year_label: big year shown on the animation frames
  d <- shapes_base |> left_join(values, by = "ags")
  bb <- st_bbox(shapes_base)
  year_layer <- if (is.null(year_label)) NULL else
    annotate("text", x = bb[["xmax"]], y = bb[["ymax"]], label = year_label,
             hjust = 1, vjust = 1, size = 9, fontface = "bold", colour = "grey20")
  left <- ggplot(d) +
    geom_sf(aes(fill = if_else(ags == munich_ags, NA_real_, net)), colour = "white", linewidth = 0.3) +
    geom_text(data = munich_label, aes(x = x, y = y, label = "Munich"), size = 3, fontface = "bold") +
    year_layer +
    scale_fill_gradient2(low = "#b2182b", mid = "#f7f7f7", high = "#08519c", midpoint = 0,
                         limits = lim_n, oob = squish, na.value = "grey80", name = legend_net,
                         guide = guide_colourbar(title.position = "top")) +
    labs(title = "Net moves from Munich into each district") + map_theme
  right <- ggplot(d) +
    geom_sf(aes(fill = if_else(ags == munich_ags, NA_real_, permits)), colour = "white", linewidth = 0.3) +
    geom_text(data = munich_label, aes(x = x, y = y, label = "Munich"), size = 3, fontface = "bold") +
    scale_fill_gradient(low = "#f2f0f7", high = "#54278f", limits = lim_p, oob = squish,
                        na.value = "grey80", name = legend_permits, guide = guide_colourbar(title.position = "top")) +
    labs(title = "Building permits: dwellings approved for construction") + map_theme
  (left | right) +
    plot_annotation(title = fig_title, subtitle = subtitle, caption = fig_source,
                    theme = theme(plot.title = element_text(face = "bold", size = 14),
                                  plot.subtitle = element_text(size = 11),
                                  plot.caption = element_text(size = 7, colour = "grey40", hjust = 0)))
}

# Static figure: yearly average 2022-25
static_values <- district |> transmute(ags, net = net_per1000_2022_25, permits = permits_per1000_2022_25)
ggsave("output/figure_map.png",
       draw_maps(static_values, "Oberbayern districts, yearly average 2022 to 2025. Munich itself is shown in grey.",
                 lim_n = range(static_values$net, na.rm = TRUE), lim_p = range(static_values$permits, na.rm = TRUE)),
       width = 10, height = 6.4, dpi = 200, bg = "white")

# Animated figure: one frame per year, 2020 to 2025
if (requireNamespace("av", quietly = TRUE)) {
  frame_dir <- file.path(tempdir(), "frames"); dir.create(frame_dir, showWarnings = FALSE)
  frames <- character(0)
  for (yr in 2020:2025) {
    v <- yearly |> filter(year == yr) |> transmute(ags, net = net_per1000, permits = permits_per1000)
    period_note <- if (yr %in% baseline_years) "low mortgage rates" else "after the 2022 rate rise"
    f <- file.path(frame_dir, sprintf("frame_%d.png", yr))
    ggsave(f, draw_maps(v, sprintf("Oberbayern districts, %d (%s). Munich itself is shown in grey.", yr, period_note),
                     year_label = as.character(yr)),
           width = 10, height = 6.4, dpi = 120, bg = "white")
    frames <- c(frames, f)
  }
  # Each year shown for 2 seconds; the last year is held a little longer
  seq_frames <- c(rep(frames, each = 2), frames[length(frames)])
  av::av_encode_video(seq_frames, "output/figure_map_animated.mp4", framerate = 1, verbose = FALSE)
  av::av_encode_video(seq_frames, "output/figure_map_animated.gif", framerate = 1, verbose = FALSE)
  cat("Saved output/figure_map_animated.mp4 and .gif\n")
} else {
  cat("Package 'av' not installed: skipped the animation (install.packages('av'))\n")
}

write_csv(yearly |> mutate(across(c(net_per1000, permits_per1000), ~ round(.x, 2))), "output/district_by_year.csv")
cat("\nSaved output/figure_map.png, output/district_table.csv, output/district_by_year.csv, output/flows_by_year.csv\n")
