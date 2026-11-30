# =============================================================================

# Trabajo final - Panel de área y mes para los modelos #

# Angel David Ramirez Torres - 202112704
# Juan Mario Marengo Orozco - 200615120
# Aldemar Figueroa - 202021091

# Pasa los microdatos de personas a un panel de área y mes (32 áreas x 44
# meses, enero de 2023 a agosto de 2026), que es la base de los modelos. Para
# cada área y mes suma, con FEX_C18, la población, la población en edad de
# trabajar (PET), los ocupados formales e informales y los desocupados, y
# cuenta los encuestados. Con eso calcula las tres medidas del resultado:
#   1. Tasa de informalidad: I / (I + F)
#   2. Logaritmos: ln(I / F), ln(F), ln(I)
#   3. Tasas sobre la PET: F / PET, I / PET y (F + I) / PET
# Calcula también los controles (características de la PET de 2025 por área),
# la tabla de población por área (comentario E6), los conteos del flujo de los
# datos (comentario E4) y la misma información por departamento (robustez).
# Produce:
#   - outputs/tablas/09_panel_area_mes.csv
#   - outputs/tablas/09_controles_pet_2025.csv
#   - outputs/tablas/09_resumen_variables_modelo.csv
#   - outputs/tablas/09_poblacion_por_area_2025.csv
#   - outputs/tablas/09_flujo_datos.csv
#   - outputs/tablas/09_panel_departamento_mes.csv
#   - outputs/tablas/09_departamentos_2025.csv
# Debe correrse después del script 02. El script 02 no se modifica.

# Preparación

library(dplyr)         # Manejo de bases
library(arrow)         # Leer parquet
library(here)          # Rutas relativas a la raíz del repositorio

ruta <- here()

dir.create(file.path(ruta, "outputs", "tablas"), recursive = TRUE, showWarnings = FALSE)

#============================== PARÁMETROS ===================================#

minimo_2025 <- 1423500   # Decreto 1572 de 2024
minimo_2026 <- 1750905   # Decreto 1469 de 2025

# Niveles de P3042 agrupados para los controles. La categoría de referencia
# es "básica o menos" (ninguno, preescolar, primaria y secundaria). "No sabe"
# queda por fuera, como en el script 02
educ_media    <- c("Media académica (10o - 13o)", "Media técnica (10o - 13o)",
                   "Normalista (10o - 13o)")
educ_superior <- c("Técnica profesional", "Tecnológica", "Universitaria",
                   "Especialización", "Maestría", "Doctorado")

guardar <- function(tabla, nombre) {
  write.csv(tabla, file.path(ruta, "outputs", "tablas", nombre), row.names = FALSE)
}

#=============================== CARGA =======================================#

GEIH <- read_parquet(
  file.path(ruta, "data", "procesada", "geih_panel_2022_2026_clean.parquet"),
  col_select = c("ANIO", "MES", "DIRECTORIO", "SECUENCIA_P", "ORDEN", "FEX_C18",
                 "AREA", "DPTO", "PET", "OCI", "DSI", "P3271", "P6040", "P3042",
                 "INGLABO"))

filas_panel <- nrow(GEIH)        # para el flujo de los datos (E4)

GEIH <- filter(GEIH, ANIO >= 2023)

# Informalidad del DANE (EI: 1 formal, 0 informal), construida en el script 02
EI <- read_parquet(file.path(ruta, "data", "procesada", "geih_informalidad_2022_2026.parquet")) |>
  filter(ANIO >= 2023)

personas <- GEIH |>
  left_join(EI, by = c("DIRECTORIO", "SECUENCIA_P", "ORDEN", "ANIO", "MES"),
            relationship = "one-to-one") |>
  mutate(pet         = PET %in% 1,
         ocupado     = OCI %in% "Ocupado",
         desocupado  = DSI %in% "Desocupado",
         formal      = ocupado & EI %in% 1,
         informal    = ocupado & EI %in% 0,
         # Los NA de INGLABO no se imputan ni se cuentan como 0
         con_ingreso = ocupado & !is.na(INGLABO) & INGLABO > 0,
         afectado    = con_ingreso & INGLABO >= minimo_2025 & INGLABO < minimo_2026)
rm(GEIH, EI)

# Todo ocupado debe ser formal o informal; si no, las tasas no cuadran
sin_ei <- sum(personas$ocupado & !(personas$formal | personas$informal))
cat("Ocupados sin clasificación de informalidad:", sin_ei, "\n")
stopifnot(sin_ei == 0)

#============================ AGREGACIÓN =====================================#

# Suma ponderada por unidad (área o departamento) y mes. Cada mes de la GEIH
# expande a la población del mes, así que la suma de FEX_C18 de un mes es el
# total de ese mes (no se divide por nada)
agregar <- function(datos, unidad) {
  datos |>
    group_by(across(all_of(unidad)), ANIO, MES) |>
    summarise(
      poblacion     = sum(FEX_C18),
      pet           = sum(FEX_C18[pet]),
      ocupados      = sum(FEX_C18[ocupado]),
      formales      = sum(FEX_C18[formal]),
      informales    = sum(FEX_C18[informal]),
      desocupados   = sum(FEX_C18[desocupado]),
      n_personas    = n(),
      n_ocupados    = sum(ocupado),
      n_informales  = sum(informal),
      .groups = "drop") |>
    mutate(
      fecha             = as.Date(paste(ANIO, MES, 1, sep = "-")),
      post              = as.integer(ANIO >= 2026),
      # Medida 1
      tasa_informalidad = 100 * informales / (informales + formales),
      # Medida 2
      ln_i_f            = log(informales / formales),
      ln_formales       = log(formales),
      ln_informales     = log(informales),
      # Medida 3 (en puntos de la PET)
      tasa_formal_pet   = 100 * formales / pet,
      tasa_informal_pet = 100 * informales / pet,
      tasa_ocupacion    = 100 * (formales + informales) / pet)
}

# Intensidad y controles de 2025 por unidad. La fracción afectada y el Kaitz
# repiten la definición del script 08; los controles se calculan sobre la PET
mediana_p <- function(x, w) {
  o  <- order(x)
  cw <- cumsum(w[o]) / sum(w)
  x[o][which(cw >= 0.5)[1]]
}

caracteristicas_2025 <- function(datos, unidad) {
  datos |>
    filter(ANIO == 2025) |>
    group_by(across(all_of(unidad))) |>
    summarise(
      # Intensidad (ocupados con ingreso positivo)
      fraccion_afectada = 100 * sum(FEX_C18[afectado]) / sum(FEX_C18[con_ingreso]),
      kaitz             = minimo_2025 / mediana_p(INGLABO[con_ingreso], FEX_C18[con_ingreso]),
      # Controles (PET de 2025)
      informalidad_2025 = 100 * sum(FEX_C18[informal]) / sum(FEX_C18[ocupado]),
      edad_media_pet    = weighted.mean(P6040[pet], FEX_C18[pet]),
      prop_hombres_pet  = 100 * weighted.mean(P3271[pet] == "Hombre", FEX_C18[pet]),
      prop_media_pet    = {
        con_educ <- pet & !is.na(P3042) & P3042 != "No sabe, no informa"
        100 * weighted.mean(P3042[con_educ] %in% educ_media, FEX_C18[con_educ])
      },
      prop_superior_pet = {
        con_educ <- pet & !is.na(P3042) & P3042 != "No sabe, no informa"
        100 * weighted.mean(P3042[con_educ] %in% educ_superior, FEX_C18[con_educ])
      },
      # Peso de los modelos y tamaño (promedio mensual de 2025)
      poblacion_2025    = sum(FEX_C18) / 12,
      pet_2025          = sum(FEX_C18[pet]) / 12,
      ocupados_2025     = sum(FEX_C18[ocupado]) / 12,
      formales_2025     = sum(FEX_C18[formal]) / 12,
      informales_2025   = sum(FEX_C18[informal]) / 12,
      encuestados_2025  = n(),
      ocupados_encuestados_2025 = sum(ocupado),
      .groups = "drop")
}

#============================== 32 ÁREAS =====================================#

areas <- filter(personas, !is.na(AREA))

panel_area <- agregar(areas, "AREA")
stopifnot(nrow(panel_area) == 32 * 44)                # 32 áreas x 44 meses
stopifnot(all(panel_area$formales > 0, panel_area$informales > 0))

caract_area <- caracteristicas_2025(areas, "AREA")

# El script 08 calcula la intensidad con la misma definición: deben coincidir
intensidad_08 <- read.csv(file.path(ruta, "outputs", "tablas", "08_intensidad_por_area.csv"))
control <- inner_join(caract_area, intensidad_08, by = "AREA", suffix = c("", "_08"))
stopifnot(nrow(control) == 32,
          max(abs(control$fraccion_afectada - control$fraccion_afectada_08)) < 1e-8)

guardar(panel_area, "09_panel_area_mes.csv")

guardar(caract_area |>
          select(AREA, fraccion_afectada, kaitz, informalidad_2025, edad_media_pet,
                 prop_hombres_pet, prop_media_pet, prop_superior_pet, ocupados_2025),
        "09_controles_pet_2025.csv")

# Resumen de las variables del modelo (tabla del anexo): cada área cuenta una
# vez; las tasas mensuales usan las 1.408 celdas de área y mes
resumir <- function(x, variable, decimales = 1) {
  q <- quantile(x, c(0, 0.25, 0.5, 0.75, 1))
  tibble::tibble(variable, decimales, media = mean(x), desviacion = sd(x), minimo = q[[1]],
                 p25 = q[[2]], mediana = q[[3]], p75 = q[[4]], maximo = q[[5]])
}
resumen_modelo <- bind_rows(
  resumir(caract_area$fraccion_afectada, "Fracción afectada, % de ocupados"),
  resumir(caract_area$kaitz, "Índice de Kaitz", 2),
  resumir(caract_area$informalidad_2025, "Informalidad, % de ocupados"),
  resumir(panel_area$tasa_informalidad, "Informalidad mensual 2023-2026, %"),
  resumir(panel_area$tasa_ocupacion, "Ocupación mensual, % de la PET"),
  resumir(panel_area$tasa_formal_pet, "Empleo formal mensual, % de la PET"),
  resumir(panel_area$tasa_informal_pet, "Empleo informal mensual, % de la PET"),
  resumir(caract_area$prop_media_pet, "Educación media, % de la PET"),
  resumir(caract_area$prop_superior_pet, "Educación superior, % de la PET"),
  resumir(caract_area$edad_media_pet, "Edad media de la PET, años"),
  resumir(caract_area$prop_hombres_pet, "Hombres, % de la PET"),
  resumir(caract_area$ocupados_2025 / 1000, "Ocupados, miles", 0))
print(resumen_modelo, width = Inf)
guardar(resumen_modelo, "09_resumen_variables_modelo.csv")

# Tabla de población por área (E6): promedios mensuales de 2025
poblacion_area <- caract_area |>
  left_join(select(intensidad_08, AREA, area), by = "AREA") |>
  transmute(AREA, area, poblacion_2025, pet_2025, ocupados_2025, formales_2025,
            informales_2025, informalidad_2025, encuestados_2025,
            ocupados_encuestados_2025) |>
  arrange(desc(poblacion_2025))
guardar(poblacion_area, "09_poblacion_por_area_2025.csv")

#========================== FLUJO DE LOS DATOS (E4) ==========================#

flujo <- tibble::tibble(
  paso = c("Panel de personas, enero de 2022 a agosto de 2026",
           "Desde enero de 2023",
           "En las 32 áreas (AREA no es NA)",
           "Ocupados en las 32 áreas",
           "Celdas de área y mes del panel"),
  filas = c(filas_panel, nrow(personas), nrow(areas), sum(areas$ocupado),
            nrow(panel_area)))
print(flujo)
guardar(flujo, "09_flujo_datos.csv")

#========================== DEPARTAMENTOS (ROBUSTEZ) =========================#

# Incluye cabeceras, centros poblados y zona rural: cubre todo el país, no
# solo las capitales
panel_dpto <- agregar(personas, "DPTO")
caract_dpto <- caracteristicas_2025(personas, "DPTO")

cat("Departamentos:", n_distinct(panel_dpto$DPTO),
    "| celdas:", nrow(panel_dpto), "\n")

guardar(panel_dpto, "09_panel_departamento_mes.csv")
guardar(caract_dpto, "09_departamentos_2025.csv")

#===============================================================================
