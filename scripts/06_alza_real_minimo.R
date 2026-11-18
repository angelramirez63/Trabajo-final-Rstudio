# ==============================================================================
# Trabajo final - Alza nominal y real del salario mínimo, 2023-2026
# ==============================================================================
# Calcula cuánto subió el salario mínimo mensual cada enero en pesos corrientes
# (alza nominal) y cuánto subió una vez descontada la inflación (alza real),
# con el IPC total nacional del DANE (base diciembre de 2018 = 100) guardado en
# data/externos/anex-IPC-Indices-sep2026.xlsx.
#
# Hay dos formas de medir el alza real, porque el mínimo es una cifra fija desde
# el 1 de enero y los precios siguen subiendo durante el año:
#   - Principal: se descuenta la inflación del año anterior (dic/dic), que es la
#     que ya se conocía cuando se fijó el mínimo.
#   - Alternativa: se descuenta la inflación entre el promedio de enero-agosto
#     del año y el promedio de enero-agosto del año anterior, que es la ventana
#     de comparación de los ingresos de la GEIH.
#
# Entrada : data/externos/anex-IPC-Indices-sep2026.xlsx
# Salida  : outputs/tablas/alza_minimo_nominal_real.csv
# ==============================================================================

library(dplyr)    # Manejo de bases
library(tidyr)    # Pasar el IPC de ancho a largo
library(readxl)   # Leer el anexo del DANE (xlsx)
library(here)     # Rutas relativas a la raíz del repositorio

ruta <- here()

# ------------------------------------------------------------------------------
# 1. Salario mínimo mensual (pesos corrientes)
# ------------------------------------------------------------------------------
# Los valores están escritos a mano. Si cambian hay que editar también los
# scripts 04 y 05. El de 2022 sirve solo para calcular el alza de 2023.
smmlv <- c("2022" = 1000000, "2023" = 1160000, "2024" = 1300000,
           "2025" = 1423500, "2026" = 1750905)

decretos <- c("2023" = "Decreto 2613 de 2022", "2024" = "Decreto 2292 de 2023",
              "2025" = "Decreto 1572 de 2024", "2026" = "Decreto 1469 de 2025")

# ------------------------------------------------------------------------------
# 2. IPC total nacional mensual (empalmado, 2003-2026)
# ------------------------------------------------------------------------------
# La fila 9 del anexo trae "Mes" y los años; las 12 filas siguientes son los
# meses de enero a diciembre. Las filas posteriores son notas.
ipc <- read_excel(file.path(ruta, "data", "externos", "anex-IPC-Indices-sep2026.xlsx"),
                  skip = 8, n_max = 12) |>
  mutate(mes = row_number()) |>
  select(-1) |>
  pivot_longer(-mes, names_to = "anio", values_to = "ipc") |>
  mutate(anio = suppressWarnings(as.integer(anio))) |>
  filter(!is.na(anio), !is.na(ipc))

indice <- function(anio, mes) {
  ipc$ipc[ipc$anio == anio & ipc$mes == mes]
}

# Promedio del IPC de enero a agosto de un año
promedio_ene_ago <- function(anio) {
  mean(ipc$ipc[ipc$anio == anio & ipc$mes <= 8])
}

# ------------------------------------------------------------------------------
# 3. Alza nominal y real por año
# ------------------------------------------------------------------------------
anios <- 2023:2026

tabla <- tibble(anio = anios) |>
  rowwise() |>
  mutate(
    salario_minimo   = smmlv[[as.character(anio)]],
    decreto          = decretos[[as.character(anio)]],
    # Alza nominal: de los niveles del decreto (en 2025 el Gobierno anunció 9,54 %,
    # pero 1.300.000 -> 1.423.500 da 9,50 %)
    alza_nominal     = 100 * (salario_minimo / smmlv[[as.character(anio - 1)]] - 1),
    # Medida principal: inflación del año anterior, diciembre contra diciembre
    inflacion_previa = 100 * (indice(anio - 1, 12) / indice(anio - 2, 12) - 1),
    alza_real        = 100 * ((1 + alza_nominal / 100) / (1 + inflacion_previa / 100) - 1),
    # Alternativa: promedio enero-agosto frente a enero-agosto del año anterior
    inflacion_ene_ago = 100 * (promedio_ene_ago(anio) / promedio_ene_ago(anio - 1) - 1),
    alza_real_ene_ago = 100 * ((1 + alza_nominal / 100) / (1 + inflacion_ene_ago / 100) - 1)
  ) |>
  ungroup()

# Acumulado 2023-2025 (los tres años anteriores al alza de 2026)
previos <- tabla |> filter(anio <= 2025)
acumular <- function(x) 100 * (prod(1 + x / 100) - 1)

acumulado <- tibble(
  anio              = "2023-2025 (acumulado)",
  salario_minimo    = smmlv[["2025"]],
  decreto           = NA_character_,
  alza_nominal      = acumular(previos$alza_nominal),
  inflacion_previa  = acumular(previos$inflacion_previa),
  alza_real         = acumular(previos$alza_real),
  inflacion_ene_ago = acumular(previos$inflacion_ene_ago),
  alza_real_ene_ago = acumular(previos$alza_real_ene_ago)
)

resultado <- bind_rows(tabla |> mutate(anio = as.character(anio)), acumulado) |>
  transmute(
    anio,
    salario_minimo,
    decreto,
    alza_nominal_pct                = round(alza_nominal, 2),
    inflacion_anio_previo_dic_pct   = round(inflacion_previa, 2),
    alza_real_pct                   = round(alza_real, 2),
    inflacion_prom_ene_ago_pct      = round(inflacion_ene_ago, 2),
    alza_real_prom_ene_ago_pct      = round(alza_real_ene_ago, 2)
  )

print(as.data.frame(resultado))

write.csv(resultado, file.path(ruta, "outputs", "tablas", "alza_minimo_nominal_real.csv"),
          row.names = FALSE, na = "")
