# =============================================================================
# Trabajo final - Cifras de la presentación y de los documentos
#
# Reproduce, en un solo lugar, los números que aparecen en la presentación
# (G8_salario_minimo_2026) y en el guion:
#   1. Datos: registros, meses, variables y número de áreas (diapositiva 6)
#   2. Tabla 1: enero-agosto de 2025 frente a enero-agosto de 2026 (diapositiva 7)
#   3. Serie de la tasa de informalidad, enero-agosto de 2023 a 2026 (figura 9)
#   4. Cambio porcentual del ingreso medio y del mínimo (figura 10)
#
# La informalidad es la del DANE (variable EI del script 02: 1 formal, 0 informal).
# Se debe correr después de los scripts 01 y 02.
#
# Cada indicador se calcula para dos poblaciones, porque las diapositivas dicen
# "ocupados de 18 a 65 años" pero las cifras de la primera entrega son de todos
# los ocupados:
#   - "todos los ocupados"
#   - "ocupados de 18 a 65 años"
# La presentación usa "todos los ocupados"; la otra se deja para compararla.
# =============================================================================

library(dplyr)    # Manejo de bases
library(tidyr)    # Pasar tablas de largo a ancho
library(arrow)    # Leer parquet
library(here)     # Rutas relativas a la raíz del repositorio

ruta <- here()
dir.create(file.path(ruta, "outputs", "tablas"), recursive = TRUE, showWarnings = FALSE)

#============================== PARÁMETROS ===================================#

# Salario mínimo mensual legal vigente
smmlv <- c("2023" = 1160000, "2024" = 1300000, "2025" = 1423500, "2026" = 1750905)

# Auxilio de transporte 2026: el mínimo más el auxilio suman exactamente $2.000.000
auxilio_2026 <- 249095
valor_2m     <- 2000000

# Se trabaja desde 2023 (en 2022 hay 8 áreas sin la variable AREA)
anio_inicio <- 2023

# Para comparar periodos iguales se usa enero-agosto de cada año
meses_comparables <- 1:8

#============================ CARGA Y VARIABLES ==============================#

ruta_panel <- file.path(ruta, "data", "procesada", "geih_panel_2022_2026_clean.parquet")

panel <- read_parquet(
  ruta_panel,
  col_select = c("ANIO", "MES", "DIRECTORIO", "SECUENCIA_P", "ORDEN", "FEX_C18",
                 "OCI", "INGLABO", "P6040", "AREA")) |>
  filter(ANIO >= anio_inicio)

n_variables_panel <- length(open_dataset(ruta_panel)$schema$names)

# Informalidad del DANE por persona y mes (script 02)
EI <- read_parquet(file.path(ruta, "data", "procesada", "geih_informalidad_2022_2026.parquet"))

panel <- panel |>
  left_join(EI, by = c("DIRECTORIO", "SECUENCIA_P", "ORDEN", "ANIO", "MES"),
            relationship = "one-to-one")
rm(EI)

# Ocupados: informal = EI 0; ingreso positivo = INGLABO mayor que 0
ocupados <- panel |>
  filter(OCI %in% "Ocupado") |>
  mutate(informal  = EI == 0,
         ingreso   = suppressWarnings(as.numeric(INGLABO)),
         edad      = as.numeric(P6040),
         minimo    = smmlv[as.character(ANIO)],
         n_minimos = ingreso / minimo)

#=============================== 1. DATOS ====================================#

# Cifras de la diapositiva 6
meses_panel <- panel |> distinct(ANIO, MES) |> nrow()
areas_mes   <- panel |> filter(!is.na(AREA)) |> distinct(AREA, ANIO, MES) |> count(AREA)

datos <- tibble(
  indicador = c("Registros persona-mes (desde 2023)", "Meses", "Columnas del panel",
                "Áreas distintas (variable AREA)", "Meses mínimos con AREA por área"),
  valor     = c(nrow(panel), meses_panel, n_variables_panel,
                n_distinct(areas_mes$AREA), min(areas_mes$n)))
print(datos)
write.csv(datos, file.path(ruta, "outputs", "tablas", "cifras_datos.csv"), row.names = FALSE)

#============================ 2. TABLA 1 =====================================#

# Indicadores de un conjunto de ocupados de enero-agosto de un año.
# Los totales son promedios mensuales: se suma el factor de expansión y se
# divide por el número de meses
indicadores <- function(x) {
  n_meses <- n_distinct(x$MES)
  pos     <- x |> filter(!is.na(ingreso), ingreso > 0)   # ocupados con ingreso positivo
  tibble(
    ocupados_formales_millones   = sum(x$FEX_C18[!x$informal]) / n_meses / 1e6,
    ocupados_informales_millones = sum(x$FEX_C18[x$informal])  / n_meses / 1e6,
    tasa_informalidad            = 100 * weighted.mean(x$informal, x$FEX_C18),
    ingreso_medio_formales       = weighted.mean(pos$ingreso[!pos$informal], pos$FEX_C18[!pos$informal]) / 1e6,
    ingreso_medio_informales     = weighted.mean(pos$ingreso[pos$informal],  pos$FEX_C18[pos$informal])  / 1e6,
    # Sobre ocupados con ingreso positivo, con el mínimo del propio año
    pct_menos_de_1_minimo        = 100 * weighted.mean(pos$n_minimos < 1,    pos$FEX_C18),
    pct_menos_de_095_minimos     = 100 * weighted.mean(pos$n_minimos < 0.95, pos$FEX_C18),
    pct_exactamente_2_millones   = 100 * weighted.mean(pos$ingreso == valor_2m, pos$FEX_C18))
}

calcular <- function(base, etiqueta) {
  base |>
    filter(MES %in% meses_comparables, ANIO %in% c(2025, 2026)) |>
    group_by(ANIO) |>
    group_modify(~ indicadores(.x)) |>
    ungroup() |>
    mutate(poblacion = etiqueta, .before = 1)
}

por_anio <- bind_rows(
  calcular(ocupados, "todos los ocupados"),
  calcular(filter(ocupados, edad >= 18, edad <= 65), "ocupados de 18 a 65 años"))

# Formato de la tabla: indicador, 2025, 2026 y cambio
tabla1 <- por_anio |>
  pivot_longer(-c(poblacion, ANIO), names_to = "indicador", values_to = "valor") |>
  pivot_wider(names_from = ANIO, values_from = valor, names_prefix = "ene_ago_") |>
  mutate(cambio_absoluto = ene_ago_2026 - ene_ago_2025,
         cambio_pct      = 100 * (ene_ago_2026 / ene_ago_2025 - 1))

# Fila del salario mínimo
tabla1 <- bind_rows(
  tibble(poblacion = "todos los ocupados", indicador = "salario_minimo_mensual",
         ene_ago_2025 = smmlv[["2025"]], ene_ago_2026 = smmlv[["2026"]]) |>
    mutate(cambio_absoluto = ene_ago_2026 - ene_ago_2025,
           cambio_pct      = 100 * (ene_ago_2026 / ene_ago_2025 - 1)),
  tabla1)

print(as.data.frame(tabla1), digits = 4)
write.csv(tabla1, file.path(ruta, "outputs", "tablas", "tabla1_presentacion.csv"), row.names = FALSE)

# Comprobación del auxilio de transporte (diapositiva 8)
cat("\nMínimo 2026 + auxilio de transporte =", smmlv[["2026"]] + auxilio_2026, "\n")

#================ 3. SERIE DE INFORMALIDAD (FIGURA 9) ========================#

# Tasa de informalidad de enero-agosto de cada año, todos los ocupados
serie_informalidad <- ocupados |>
  filter(MES %in% meses_comparables) |>
  group_by(ANIO) |>
  summarise(tasa_informalidad = 100 * weighted.mean(informal, FEX_C18), .groups = "drop")

print(serie_informalidad)
write.csv(serie_informalidad, file.path(ruta, "outputs", "tablas", "serie_informalidad_ene_ago.csv"),
          row.names = FALSE)

#================== 4. CAMBIO % DEL INGRESO (FIGURA 10) ======================#

fig10 <- tibble(
  serie      = c("Salario mínimo", "Formales", "Informales"),
  cambio_pct = c(100 * (smmlv[["2026"]] / smmlv[["2025"]] - 1),
                 tabla1$cambio_pct[tabla1$poblacion == "todos los ocupados" &
                                     tabla1$indicador == "ingreso_medio_formales"],
                 tabla1$cambio_pct[tabla1$poblacion == "todos los ocupados" &
                                     tabla1$indicador == "ingreso_medio_informales"]))

print(fig10)
write.csv(fig10, file.path(ruta, "outputs", "tablas", "cambio_ingreso_figura10.csv"), row.names = FALSE)

#===============================================================================
