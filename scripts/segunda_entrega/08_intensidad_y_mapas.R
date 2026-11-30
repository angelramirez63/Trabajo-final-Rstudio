# =============================================================================

# Trabajo final - Intensidad del tratamiento por área y mapas #

# Angel David Ramirez Torres - 202112704
# Juan Mario Marengo Orozco - 200615120
# Aldemar Figueroa - 202021091

# Calcula, para cada una de las 32 áreas, las dos medidas de cuánto pesaba el
# salario mínimo antes del alza (todo 2025):
#   - Fracción afectada (medida principal): proporción de ocupados con
#     $1.423.500 <= INGLABO < $1.750.905, es decir, los que el alza obliga a
#     subir el pago.
#   - Índice de Kaitz (alternativa): mínimo de 2025 / mediana de INGLABO.
# Ambas se calculan entre los ocupados con ingreso laboral positivo y se
# ponderan con FEX_C18. Guarda también la informalidad y los ocupados de 2025
# por área, que usan los modelos (control y peso).
# Produce:
#   - outputs/tablas/08_intensidad_por_area.csv
#   - outputs/tablas/08_ingreso_minimo_2025.csv
#   - outputs/figuras/08_mapa_fraccion_afectada.png
#   - outputs/figuras/08_mapa_kaitz.png
# Debe correrse después del script 02.

# Preparación

library(dplyr)         # Manejo de bases
library(ggplot2)       # Gráficos y mapas (geom_sf)
library(ggrepel)       # Etiquetas que no se superponen
library(sf)            # Shapefile de departamentos
library(BAMMtools)     # Cortes naturales de Jenks
library(arrow)         # Leer parquet
library(here)          # Rutas relativas a la raíz del repositorio

ruta <- here()

dir.create(file.path(ruta, "outputs", "figuras"), recursive = TRUE, showWarnings = FALSE)
dir.create(file.path(ruta, "outputs", "tablas"), recursive = TRUE, showWarnings = FALSE)

#============================== PARÁMETROS ===================================#

minimo_2025 <- 1423500   # Decreto 1572 de 2024
minimo_2026 <- 1750905   # Decreto 1469 de 2025

fuente <- "Fuente: elaboración propia con datos de la GEIH (DANE) y el MGN (DANE)."

# Nombre de cada área: código DANE del departamento de la capital (AREA)
nombres_areas <- c(
  "5" = "Medellín", "8" = "Barranquilla", "11" = "Bogotá", "13" = "Cartagena",
  "15" = "Tunja", "17" = "Manizales", "18" = "Florencia", "19" = "Popayán",
  "20" = "Valledupar", "23" = "Montería", "27" = "Quibdó", "41" = "Neiva",
  "44" = "Riohacha", "47" = "Santa Marta", "50" = "Villavicencio", "52" = "Pasto",
  "54" = "Cúcuta", "63" = "Armenia", "66" = "Pereira", "68" = "Bucaramanga",
  "70" = "Sincelejo", "73" = "Ibagué", "76" = "Cali", "81" = "Arauca",
  "85" = "Yopal", "86" = "Mocoa", "88" = "San Andrés", "91" = "Leticia",
  "94" = "Inírida", "95" = "San José del Guaviare", "97" = "Mitú",
  "99" = "Puerto Carreño")

#============================= FUNCIONES =====================================#

# Mediana ponderada (los factores de expansión cambian por persona)
mediana_p <- function(x, w) {
  o  <- order(x)
  cw <- cumsum(w[o]) / sum(w)
  x[o][which(cw >= 0.5)[1]]
}

#========================= CARGA: OCUPADOS DE 2025 ===========================#

GEIH <- read_parquet(
  file.path(ruta, "data", "procesada", "geih_panel_2022_2026_clean.parquet"),
  col_select = c("ANIO", "MES", "DIRECTORIO", "SECUENCIA_P", "ORDEN", "FEX_C18",
                 "OCI", "INGLABO", "AREA")) |>
  filter(ANIO == 2025, !is.na(AREA), OCI %in% "Ocupado")   # 32 áreas, todo 2025

EI <- read_parquet(file.path(ruta, "data", "procesada", "geih_informalidad_2022_2026.parquet")) |>
  filter(ANIO == 2025)

ocupados <- GEIH |>
  left_join(EI, by = c("DIRECTORIO", "SECUENCIA_P", "ORDEN", "ANIO", "MES"),
            relationship = "one-to-one") |>
  mutate(informal    = EI == 0,
         # Los NA de INGLABO no se imputan ni se cuentan como 0
         con_ingreso = !is.na(INGLABO) & INGLABO > 0,
         afectado    = INGLABO >= minimo_2025 & INGLABO < minimo_2026)
rm(GEIH, EI)

#===================== INTENSIDAD DEL TRATAMIENTO POR ÁREA ===================#

intensidad <- ocupados |>
  group_by(AREA) |>
  summarise(
    # Fracción afectada y Kaitz: solo ocupados con ingreso positivo
    fraccion_afectada = 100 * weighted.mean(afectado[con_ingreso], FEX_C18[con_ingreso]),
    mediana_ingreso   = mediana_p(INGLABO[con_ingreso], FEX_C18[con_ingreso]),
    # Informalidad y ocupados de 2025: control y peso de los modelos
    informalidad_2025 = 100 * weighted.mean(informal, FEX_C18),
    ocupados_2025     = sum(FEX_C18) / 12,          # promedio mensual
    encuestados_2025  = n(),
    .groups = "drop") |>
  mutate(kaitz = minimo_2025 / mediana_ingreso,
         area  = nombres_areas[as.character(AREA)]) |>
  relocate(AREA, area) |>
  arrange(desc(fraccion_afectada))

print(intensidad, n = Inf)
print(summary(intensidad[, c("fraccion_afectada", "kaitz")]))
cat("Correlación fracción afectada - Kaitz:",
    round(cor(intensidad$fraccion_afectada, intensidad$kaitz), 2), "\n")

write.csv(intensidad, file.path(ruta, "outputs", "tablas", "08_intensidad_por_area.csv"),
          row.names = FALSE)

#============== CÓMO SE REPORTA EL MÍNIMO EN 2025 (32 ÁREAS) =================#

# Cifras del texto de la sección de datos: quien gana el mínimo lo reporta sin
# el auxilio de transporte ($200.000 en 2025, Decreto 1573 de 2024), así que
# los umbrales de la fracción afectada y el Kaitz usan el mínimo solo
con_ingreso_2025 <- filter(ocupados, con_ingreso)
ingreso_minimo <- tibble::tibble(
  pct_exactamente_minimo = 100 * weighted.mean(con_ingreso_2025$INGLABO == minimo_2025,
                                               con_ingreso_2025$FEX_C18),
  pct_minimo_mas_auxilio = 100 * weighted.mean(con_ingreso_2025$INGLABO == minimo_2025 + 200000,
                                               con_ingreso_2025$FEX_C18),
  ingreso_mas_frecuente  = con_ingreso_2025 |> count(INGLABO, wt = FEX_C18) |>
                             slice_max(n, n = 1, with_ties = FALSE) |> pull(INGLABO))
print(ingreso_minimo)
write.csv(ingreso_minimo, file.path(ruta, "outputs", "tablas", "08_ingreso_minimo_2025.csv"),
          row.names = FALSE)

#================================ MAPAS ======================================#

# Geometrías y función mapa_areas() (cortes de Jenks, Cundinamarca en gris y
# recuadro de San Andrés), compartidas con el mapa de resultados del script 10
source(file.path(ruta, "scripts", "segunda_entrega", "funciones_mapa.R"), local = TRUE,
       encoding = "UTF-8")

formato_pct   <- function(x) paste0(formatC(x, format = "f", digits = 1, decimal.mark = ","), " %")
formato_kaitz <- function(x) formatC(x, format = "f", digits = 2, decimal.mark = ",")

nota <- paste0("Ocupados con ingreso positivo, todo 2025. Cortes naturales de Jenks.\n",
               "Cundinamarca (gris) no tiene área propia. San Andrés, en el recuadro.")

g_fa    <- mapa_areas(intensidad, "fraccion_afectada", "Fracción\nafectada", formato_pct, nota,
                      fuente)
g_kaitz <- mapa_areas(intensidad, "kaitz", "Índice de\nKaitz", formato_kaitz, nota, fuente)

ggsave(file.path(ruta, "outputs", "figuras", "08_mapa_fraccion_afectada.png"), g_fa,
       width = 13, height = 12, units = "cm", dpi = 300, bg = "white")
ggsave(file.path(ruta, "outputs", "figuras", "08_mapa_kaitz.png"), g_kaitz,
       width = 13, height = 12, units = "cm", dpi = 300, bg = "white")
