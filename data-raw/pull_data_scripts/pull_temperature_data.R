# If any of the queries do not work the code is set up to fail. This is on purpose
# because the queries aren't working we shouldn't be updating data.

### Pull Temperature Data for each JPE tributary -------------------------------

# function to ensure that missing values produce a NA result in max()
# instead of Inf/-Inf, which was causing issues in the rolling mean calculations
# in build_covariates.R
safe_max <- function(x) if (all(is.na(x))) NA_real_ else max(x, na.rm = T)
safe_min <- function(x) if (all(is.na(x))) NA_real_ else min(x, na.rm = T)

## Battle Creek ----------------------------------------------------------------
### Temp Data Pull
#### Gage UBC
# Data are provided by USFWS Battle/Clear team. Data were checked Sep 2026.
# Melody Scarborough provided data for 10/1/2025 through 9/3/2026 on 11/16/2026. These were manually appended to
# UBC_RST_ALL_Ashley_FlowWest_2026.csv

battle_creek_daily_temp <- read_csv(
  here::here(
    "data-raw",
    "temperature-data",
    "UBC_RST_ALL_Ashley_FlowWest_2026.csv"
  )
) |>
  dplyr::mutate(date = as_date(mdy_hm(DT, tz = "UTC"))) |>
  dplyr::group_by(date) |>
  dplyr::summarise(
    mean = mean(TEMP_C, na.rm = TRUE),
    max = safe_max(TEMP_C),
    min = safe_min(TEMP_C)
  ) |>
  tidyr::pivot_longer(
    mean:min,
    names_to = "statistic",
    values_to = "value"
  ) |>
  dplyr::mutate(
    stream = "battle creek",
    site_group = "battle creek",
    gage_agency = "USFWS",
    gage_number = "UBC", # site is not included in the temperature data object
    parameter = "temperature"
  )

## Butte Creek -----------------------------------------------------------------
### Temp Data Pull
#### Gage #BCK
butte_creek_temp_query <- dataRetrieval::read_waterdata_daily(
  "USGS-11390000",
  "00010"
)
butte_creek_daily_temp <- butte_creek_temp_query |>
  dplyr::select(time, value, statistic_id) |>
  dplyr::as_tibble() |>
  dplyr::select(-geometry) |>
  tidyr::pivot_wider(names_from = "statistic_id", values_from = "value") |>
  dplyr::rename(max = `00001`, min = `00002`, date = time) |>
  dplyr::select(-c(`00008`, `00003`)) |>
  dplyr::mutate(mean = (max + min) / 2) |>
  tidyr::pivot_longer(
    max:mean,
    names_to = "statistic",
    values_to = "value"
  ) |>
  dplyr::mutate(
    stream = "butte creek",
    site_group = "butte creek",
    gage_agency = "USGS",
    gage_number = "11390000",
    parameter = "temperature"
  )

## Clear Creek ----------------------------------------------------------------
### Temp Data Pull
# Clear_RSTTemps2026.xlsx contains updated RST logger data for both the UCC and LCC
# gages (one sheet per gage), provided 12/2026. It covers 10/1/2025 through 10/2026,
# which overlaps with (and extends beyond) the end of the historic csv pulls below.
# The overlapping dates match the historic data, so the historic csv is used for dates
# prior to the new data and the new data is used for the overlapping period and beyond.
# helper to read a Clear_RSTTemps2026.xlsx sheet (one gage) and summarise to daily stats
read_clear_creek_rst_temp <- function(sheet) {
  readxl::read_excel(
    here::here(
      "data-raw",
      "temperature-data",
      "Clear_RSTTemps2026.xlsx"
    ),
    sheet = sheet
  ) |>
    dplyr::mutate(date = as_date(Date)) |>
    dplyr::group_by(date) |>
    dplyr::summarise(
      mean = mean(Temp_C, na.rm = TRUE),
      max = safe_max(Temp_C),
      min = safe_min(Temp_C)
    )
}

# Upper Clear Creek
upperclear_creek_rst_temp <- read_clear_creek_rst_temp("UCC")

upperclear_creek_daily_temp <- read_csv(
  here::here(
    "data-raw",
    "temperature-data",
    "ClearCreek_UCC_2003_2025_09012026.csv"
  )
) |>
  dplyr::mutate(date = as_date(mdy(DT, tz = "UTC"))) |>
  dplyr::group_by(date) |>
  dplyr::summarise(
    mean = mean(TEMP_C, na.rm = TRUE),
    max = safe_max(TEMP_C),
    min = safe_min(TEMP_C)
  ) |>
  dplyr::filter(date < min(upperclear_creek_rst_temp$date)) |>
  dplyr::bind_rows(upperclear_creek_rst_temp) |>
  tidyr::pivot_longer(
    mean:min,
    names_to = "statistic",
    values_to = "value"
  ) |>
  dplyr::mutate(
    stream = "clear creek",
    site_group = "clear creek",
    gage_agency = "USFWS",
    gage_number = "UCC", # site is not included in the temperature data object and is added in covariate prep as needed
    parameter = "temperature"
  )


#Lower Clear Creek
lowerclear_creek_rst_temp <- read_clear_creek_rst_temp("LCC")

lowerclear_creek_daily_temp <- read_csv(
  here::here(
    "data-raw",
    "temperature-data",
    "ClearCreek_LCC_2001_2025_09012026.csv"
  )
) |>
  dplyr::filter(!is.na(DT)) |>
  dplyr::mutate(date = as_date(mdy(DT, tz = "UTC"))) |>
  dplyr::group_by(date) |>
  dplyr::summarise(
    mean = mean(TEMP_C, na.rm = TRUE),
    max = safe_max(TEMP_C),
    min = safe_min(TEMP_C)
  ) |>
  dplyr::filter(date < min(lowerclear_creek_rst_temp$date)) |>
  dplyr::bind_rows(lowerclear_creek_rst_temp) |>
  tidyr::pivot_longer(
    mean:min,
    names_to = "statistic",
    values_to = "value"
  ) |>
  dplyr::mutate(
    stream = "clear creek",
    site_group = "clear creek",
    gage_agency = "USFWS",
    gage_number = "LCC", # site is not included in the temperature data object and is added in covariate prep as needed
    parameter = "temperature"
  )


## Deer Creek ------------------------------------------------------------------
### Temp Data Pull
#### Gage # DVC
### Temp Data Pull Tests
deer_creek_temp_query <- CDECRetrieve::cdec_query(
  station = "DCV",
  dur_code = "H",
  sensor_num = "25",
  start_date = "1998-01-01"
)

deer_creek_daily_temp <- deer_creek_temp_query |>
  dplyr::mutate(
    date = as_date(datetime),
    temp_degC = SRJPEdata::fahrenheit_to_celsius(parameter_value)
  ) |>
  dplyr::filter(temp_degC < 40, temp_degC > 0) |>
  dplyr::group_by(date) |>
  dplyr::summarise(
    mean = mean(temp_degC, na.rm = TRUE),
    max = safe_max(temp_degC),
    min = safe_min(temp_degC)
  ) |>
  tidyr::pivot_longer(
    mean:min,
    names_to = "statistic",
    values_to = "value"
  ) |>
  dplyr::mutate(
    stream = "deer creek",
    site_group = "deer creek",
    gage_agency = "CDEC",
    gage_number = "DCV",
    parameter = "temperature"
  )

## Feather River ---------------------------------------------------------------
### Temp Data Pull
#### Interpolation Data
#GRL will represent the High Flow Channel (HFC) and FRA will represent the Low Flow Channel (LFC).
# Interpolation feather hfc
feather_hfc_interpolated <- readr::read_csv(here::here(
  "data-raw",
  "temperature-data",
  "feather_hfc_temp_interpolation.csv"
)) |>
  dplyr::mutate(date = as_date(date)) |>
  dplyr::mutate(
    parameter = "temperature",
    site_group = "upper feather hfc"
  )

#Note: There is no current updated gage for Feather High Flow Channel, we initially
#explored GRL gage from CDEC but most recent data is from 2007. Overall data coverage
#is out of range of our interest (2003-2017)
# Interpolation feather lfc
feather_lfc_interpolated <- readr::read_csv(here::here(
  "data-raw",
  "temperature-data",
  "feather_lfc_temp_interpolation.csv"
)) |>
  dplyr::mutate(date = as_date(date)) |>
  dplyr::mutate(
    parameter = "temperature",
    site_group = "upper feather lfc"
  )

### Temp Data Pull
#### Gage #FRA
# pulling temp data for Feather River Low Flow Channel - FRA
feather_lfc_temp_query <- CDECRetrieve::cdec_query(
  station = "FRA",
  dur_code = "H",
  sensor_num = "25",
  start_date = "1997-01-01"
)

feather_lfc_river_daily_temp <- feather_lfc_temp_query |>
  dplyr::mutate(
    date = as_date(datetime),
    year = year(datetime),
    parameter_value = SRJPEdata::fahrenheit_to_celsius(
      parameter_value
    )
  ) |>
  dplyr::group_by(date) |>
  dplyr::summarise(
    mean = mean(parameter_value, na.rm = TRUE),
    max = safe_max(parameter_value),
    min = safe_min(parameter_value)
  ) |>
  tidyr::pivot_longer(
    mean:min,
    names_to = "statistic",
    values_to = "query_value"
  ) |>
  dplyr::full_join(feather_lfc_interpolated) |>
  # we want to use the query values instead of the interpolated values where they exist
  dplyr::mutate(
    value = ifelse(!is.na(query_value), query_value, value),
    gage_agency = ifelse(!is.na(query_value), "CDEC", gage_agency),
    gage_number = ifelse(!is.na(query_value), "FRA", gage_number),
    stream = "feather river",
    site_group = "upper feather lfc",
    parameter = "temperature"
  ) |>
  dplyr::select(-query_value)

# Temperature data for HFC Feather River
# pulling temp data for Feather River Low Flow Channel - FRA
feather_hfc_temp_query <- CDECRetrieve::cdec_query(
  station = "GRL",
  dur_code = "H",
  sensor_num = "25",
  start_date = "1997-01-01"
)

feather_hfc_river_daily_temp <- feather_hfc_temp_query |>
  dplyr::mutate(
    date = as_date(datetime),
    year = year(datetime),
    parameter_value = SRJPEdata::fahrenheit_to_celsius(
      parameter_value
    )
  ) |>
  dplyr::group_by(date) |>
  dplyr::summarise(
    mean = mean(parameter_value, na.rm = TRUE),
    max = safe_max(parameter_value),
    min = safe_min(parameter_value)
  ) |>
  tidyr::pivot_longer(
    mean:min,
    names_to = "statistic",
    values_to = "query_value"
  ) |>
  dplyr::full_join(feather_hfc_interpolated) |>
  # we want to use the query values instead of the interpolated values where they exist
  dplyr::mutate(
    value = ifelse(!is.na(query_value), query_value, value),
    gage_agency = ifelse(!is.na(query_value), "CDEC", gage_agency),
    gage_number = ifelse(!is.na(query_value), "GRL", gage_number),
    stream = "feather river",
    site_group = "upper feather hfc",
    parameter = "temperature"
  ) |>
  dplyr::select(-query_value)

## Mill Creek ------------------------------------------------------------------
### Temp Data Pull
#### Gage #MLM
mill_creek_temp_query <- CDECRetrieve::cdec_query(
  station = "MLM",
  dur_code = "H",
  sensor_num = "25",
  start_date = "1995-01-01"
)

mill_creek_daily_temp <- mill_creek_temp_query |>
  dplyr::mutate(
    date = as_date(datetime),
    temp_degC = SRJPEdata::fahrenheit_to_celsius(parameter_value)
  ) |>
  dplyr::filter(temp_degC < 40, temp_degC > 0) |>
  dplyr::group_by(date) |>
  dplyr::summarise(
    mean = mean(temp_degC, na.rm = TRUE),
    max = safe_max(temp_degC),
    min = safe_min(temp_degC)
  ) |>
  tidyr::pivot_longer(
    mean:min,
    names_to = "statistic",
    values_to = "value"
  ) |>
  dplyr::mutate(
    stream = "mill creek",
    site_group = "mill creek",
    gage_agency = "CDEC",
    gage_number = "MLM",
    parameter = "temperature"
  )

## Sacramento River ------------------------------------------------------------
### Temp Data Pull
### USCS 11390500
sac_river_temp_query <- dataRetrieval::read_waterdata_daily(
  "USGS-11390500",
  "00010"
)

sac_river_daily_temp_raw <- sac_river_temp_query |>
  dplyr::select(time, value, statistic_id) |>
  dplyr::as_tibble() |>
  dplyr::select(-geometry) |>
  tidyr::pivot_wider(names_from = "statistic_id", values_from = "value") |>
  dplyr::rename(max = `00001`, min = `00002`, date = time) |>
  dplyr::select(-c(`00003`)) |>
  dplyr::mutate(mean = (max + min) / 2) |>
  tidyr::pivot_longer(
    max:mean,
    names_to = "statistic",
    values_to = "value"
  ) |>
  dplyr::mutate(
    stream = "sacramento river",
    gage_agency = "USGS",
    gage_number = "11390500",
    parameter = "temperature"
  )

sac_river_daily_temp <- sac_river_daily_temp_raw

# Red Bluff --------------------------------------------------------------------
# NO TEMP DATA

## Yuba River ------------------------------------------------------------------
### Temp Data Pull
#### Interpolation pull for Yuba
yuba_river_interpolated <- readr::read_csv(here::here(
  "data-raw",
  "temperature-data",
  "yuba_temp_interpolation.csv"
)) |>
  dplyr::mutate(parameter = "temperature")

### Temp Data Pull
#### Gage #YR7
### Temp Data Pull Tests
yuba_river_temp_query <- CDECRetrieve::cdec_query(
  station = "YR7",
  dur_code = "E",
  sensor_num = "146",
  start_date = "1999-01-01"
)

yuba_river_daily_temp <- yuba_river_temp_query |>
  dplyr::mutate(date = as_date(datetime)) |>
  dplyr::mutate(year = year(datetime)) |>
  dplyr::group_by(date) |>
  dplyr::summarise(
    mean = mean(parameter_value, na.rm = TRUE),
    max = safe_max(parameter_value),
    min = safe_min(parameter_value)
  ) |>
  tidyr::pivot_longer(
    mean:min,
    names_to = "statistic",
    values_to = "query_value"
  ) |>
  dplyr::full_join(yuba_river_interpolated) |>
  # we want to use the query values instead of the interpolated values where they exist
  dplyr::mutate(
    value = ifelse(!is.na(query_value), query_value, value),
    gage_agency = ifelse(!is.na(query_value), "CDEC", gage_agency),
    gage_number = ifelse(!is.na(query_value), "YR7", gage_number),
    stream = "yuba river",
    site_group = "yuba river",
    parameter = "temperature"
  ) |>
  dplyr::select(-query_value)

# Define the required object names
required_objects <- c(
  "butte_creek_temp_query",
  "deer_creek_temp_query",
  "feather_lfc_temp_query",
  "feather_hfc_temp_query",
  "mill_creek_temp_query",
  "sac_river_temp_query",
  "yuba_river_temp_query"
)

# Check if all objects exist
if (!all(sapply(required_objects, exists))) {
  stop(
    "One or more of the temp queries do not exist in the environment."
  )
}

# If all objects exist, continue with the rest of the code
print("All required objects exist. Proceeding...")

#Combine all temperature data from different streams
temp <- data.table::rbindlist(
  list(
    battle_creek_daily_temp,
    butte_creek_daily_temp,
    deer_creek_daily_temp,
    mill_creek_daily_temp,
    sac_river_daily_temp |> dplyr::mutate(site_group = "tisdale"),
    sac_river_daily_temp |>
      dplyr::mutate(site_group = "knights landing"),
    yuba_river_daily_temp,
    feather_lfc_river_daily_temp,
    feather_hfc_river_daily_temp,
    # TODO do we need a lower feather river temp?
    upperclear_creek_daily_temp,
    lowerclear_creek_daily_temp
  ),
  use.names = TRUE,
  fill = TRUE
) |>
  filter(!is.na(date))

data.table::setDT(temp)


# Reshape the data to 'wider' format (like pivot_wider)
reshaped_temp <- data.table::dcast(
  temp,
  ... ~ statistic,
  value.var = "value"
)


# Group by week and year, and perform the summarization
updated_temp_data <- reshaped_temp[,
  .(
    max = safe_max(max),
    mean = mean(mean, na.rm = TRUE),
    min = safe_min(min)
  ),
  by = .(
    week = lubridate::week(date),
    year = lubridate::year(date),
    stream,
    gage_number,
    gage_agency,
    site_group,
    parameter
  )
]

# Display the final result
print(head(updated_temp_data))

longer_updated_temp_data <- updated_temp_data |>
  dplyr::filter(!is.na(week)) |>
  dplyr::mutate(
    max = ifelse(max == "-Inf", NA, max),
    min = ifelse(min == "Inf", NA, min)
  ) |>
  tidyr::pivot_longer(
    max:min,
    names_to = "statistic",
    values_to = "value"
  ) |>
  glimpse()

# For Knights Landing we pull RST temperature to fill in data gaps
kl_rst <- longer_updated_temp_data |>
  dplyr::filter(
    gage_number == "reported at RST" & site_group == "knights landing"
  ) |>
  dplyr::rename(
    rst_value = value,
    gage_number_rst = gage_number,
    gage_agency_rst = gage_agency
  )
kl_temp <- longer_updated_temp_data |>
  dplyr::filter(
    gage_number != "reported at RST" &
      site_group == "knights landing" &
      parameter == "temperature"
  ) |>
  dplyr::full_join(kl_rst) |>
  dplyr::mutate(
    gage_number = ifelse(
      is.na(value) & !is.na(rst_value),
      gage_number_rst,
      gage_number
    ),
    gage_agency = ifelse(
      is.na(value) & !is.na(rst_value),
      gage_agency_rst,
      gage_agency
    ),
    value = ifelse(is.na(value) & !is.na(rst_value), rst_value, value)
  ) |>
  dplyr::select(-c(gage_number_rst, gage_agency_rst, rst_value))

temperature_data <- longer_updated_temp_data |>
  # remove knights landing temperature
  dplyr::mutate(
    rm = ifelse(
      site_group == "knights landing" &
        parameter == "temperature",
      "remove",
      "keep"
    )
  ) |>
  dplyr::filter(rm != "remove" | is.na(rm), year >= 1990) |>
  dplyr::filter(value <= 35) |>
  dplyr::select(-rm) |>
  # add on knights landing temperature where gaps have been filled in
  dplyr::bind_rows(kl_temp)

#Save package
usethis::use_data(temperature_data, overwrite = TRUE)
