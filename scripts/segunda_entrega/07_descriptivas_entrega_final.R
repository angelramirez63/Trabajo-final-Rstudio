# =============================================================================

# Trabajo final - Estadísticas descriptivas de la entrega final #

# Angel David Ramirez Torres - 202112704
# Juan Mario Marengo Orozco - 200615120
# Aldemar Figueroa - 202021091

# Rehace las gráficas principales de la primera entrega con los ajustes que
# pidió el equipo pedagógico (tamaño legible, ejes ajustados a la variación,
# sin ingresos en pesos corrientes) y separa las cifras nacionales de las de
# las 32 áreas (variable AREA). Produce:
#   - outputs/tablas/07_descriptivas_nacional_32_areas.csv
#   - outputs/tablas/07_serie_informalidad_mensual.csv
#   - outputs/figuras/07_tasa_informalidad_nacional_32_areas.png
#   - outputs/figuras/07_histograma_ingreso_minimos.png
# Debe correrse después del script 02 (usa la informalidad del DANE, EI).
# El script 04 se conserva sin cambios porque reproduce la primera entrega.

# Preparación

library(dplyr)         # Manejo de bases
library(tidyr)         # Pasar la tabla a formato ancho
library(ggplot2)       # Gráficos
library(scales)        # Formato de ejes
library(arrow)         # Leer parquet
library(here)          # Rutas relativas a la raíz del repositorio

ruta <- here()

dir.create(file.path(ruta, "outputs", "figuras"), recursive = TRUE, showWarnings = FALSE)
dir.create(file.path(ruta, "outputs", "tablas"), recursive = TRUE, showWarnings = FALSE)

#============================== PARÁMETROS ===================================#

# Salario mínimo mensual (mismos valores que los scripts 04, 05 y 06)
smmlv <- c("2023" = 1160000, "2024" = 1300000, "2025" = 1423500, "2026" = 1750905)

# Periodo comparable: enero-agosto de cada año (agosto de 2026 es el último mes)
meses_comparables <- 1:8

fuente <- "Fuente: elaboración propia con datos de la GEIH (DANE)."

# Tema común. Las figuras se guardan al ancho del texto del documento
# (16 cm), así que el tamaño de letra del gráfico es el que se ve impreso
tema <- theme_minimal(base_size = 10) +
  theme(plot.caption = element_text(hjust = 0, color = "grey40", size = 8),
        legend.position = "bottom",
        panel.grid.minor = element_blank())

colores_anio <- c("2025" = "#1f77b4", "2026" = "#d62728")

guardar <- function(grafico, nombre, ancho = 16, alto = 9) {
  ggsave(file.path(ruta, "outputs", "figuras", nombre), grafico,
         width = ancho, height = alto, units = "cm", dpi = 300, bg = "white")
}

#========================= CARGA Y VARIABLES =================================#

GEIH <- read_parquet(
  file.path(ruta, "data", "procesada", "geih_panel_2022_2026_clean.parquet"),
  col_select = c("ANIO", "MES", "DIRECTORIO", "SECUENCIA_P", "ORDEN", "FEX_C18",
                 "OCI", "INGLABO", "AREA")) |>
  filter(ANIO >= 2023)

# Informalidad del DANE (EI: 1 formal, 0 informal), construida en el script 02
EI <- read_parquet(file.path(ruta, "data", "procesada", "geih_informalidad_2022_2026.parquet"))

ocupados <- GEIH |>
  left_join(EI, by = c("DIRECTORIO", "SECUENCIA_P", "ORDEN", "ANIO", "MES"),
            relationship = "one-to-one") |>
  filter(OCI %in% "Ocupado") |>
  mutate(fecha     = as.Date(paste(ANIO, MES, 1, sep = "-")),
         informal  = EI == 0,
         en_areas  = !is.na(AREA),                       # una de las 32 áreas
         con_ingreso = !is.na(INGLABO) & INGLABO > 0,    # ingreso laboral positivo
         n_minimos = INGLABO / smmlv[as.character(ANIO)])
rm(GEIH, EI)

# Cada ocupado cuenta en el total nacional y, si tiene AREA, también en las 32 áreas
por_ambito <- bind_rows(
  ocupados |> mutate(ambito = "Nacional"),
  ocupados |> filter(en_areas) |> mutate(ambito = "32 áreas"))

#=========== TABLA: NACIONAL Y 32 ÁREAS, ENERO-AGOSTO 2025 Y 2026 ============#

# Ocupados en millones (promedio mensual: la suma de factores se divide por
# los 8 meses), tasa de informalidad y peso del mínimo en la distribución.
# El "en el mínimo" usa una banda de +-5 % alrededor del mínimo del año porque
# en 2026 muchos reportan $1.750.000 y no $1.750.905 exactos
descriptivas <- por_ambito |>
  filter(ANIO %in% c(2025, 2026), MES %in% meses_comparables) |>
  group_by(ambito, ANIO) |>
  summarise(
    ocupados_millones   = sum(FEX_C18) / length(meses_comparables) / 1e6,
    formales_millones   = sum(FEX_C18[!informal]) / length(meses_comparables) / 1e6,
    informales_millones = sum(FEX_C18[informal]) / length(meses_comparables) / 1e6,
    tasa_informalidad   = 100 * weighted.mean(informal, FEX_C18),
    pct_en_el_minimo    = 100 * weighted.mean(abs(n_minimos[con_ingreso] - 1) <= 0.05,
                                              FEX_C18[con_ingreso]),
    pct_bajo_095_minimos = 100 * weighted.mean(n_minimos[con_ingreso] < 0.95,
                                               FEX_C18[con_ingreso]),
    pct_exactamente_2_millones = 100 * weighted.mean(INGLABO[con_ingreso] == 2000000,
                                                     FEX_C18[con_ingreso]),
    encuestados = n(),
    .groups = "drop") |>
  pivot_longer(-c(ambito, ANIO), names_to = "indicador") |>
  pivot_wider(names_from = ANIO, names_prefix = "ene_ago_", values_from = value) |>
  mutate(cambio = ene_ago_2026 - ene_ago_2025)

print(descriptivas, n = Inf)

write.csv(descriptivas, file.path(ruta, "outputs", "tablas", "07_descriptivas_nacional_32_areas.csv"),
          row.names = FALSE)

#========= FIGURA 1: TASA DE INFORMALIDAD MENSUAL, NACIONAL Y 32 ÁREAS =======#

# Ajustes frente a la primera entrega: el eje ya no va de 0 a 100 % (aplanaba
# la variación) y se separa el total nacional de las 32 áreas, que es la
# muestra del análisis
serie <- por_ambito |>
  group_by(ambito, fecha) |>
  summarise(tasa_informalidad = 100 * weighted.mean(informal, FEX_C18), .groups = "drop")

write.csv(serie, file.path(ruta, "outputs", "tablas", "07_serie_informalidad_mensual.csv"),
          row.names = FALSE)

# Alza del mínimo de cada enero, escrita sobre la línea vertical
alzas <- tibble(fecha = as.Date(paste0(names(smmlv), "-01-01")),
                alza  = c(0.16, smmlv[-1] / smmlv[-length(smmlv)] - 1)) |>
  mutate(etiqueta = paste0("+", number(100 * alza, accuracy = 0.1, decimal.mark = ","), " %"),
         tipo_linea = if_else(fecha == as.Date("2026-01-01"), "dashed", "dotted"))

g1 <- ggplot(serie, aes(x = fecha, y = tasa_informalidad, color = ambito)) +
  geom_vline(data = alzas, aes(xintercept = fecha, linetype = tipo_linea), color = "grey50") +
  geom_text(data = alzas, aes(x = fecha, y = Inf, label = etiqueta), inherit.aes = FALSE,
            vjust = 1.3, hjust = -0.1, size = 2.8, color = "grey30") +
  geom_line(linewidth = 0.8) +
  geom_point(size = 0.9) +
  # Un panel por ámbito con su propio eje: los niveles difieren en 13 puntos y
  # con un eje común la variación de cada serie se aplana
  facet_wrap(~ factor(ambito, levels = c("Nacional", "32 áreas")), ncol = 1, scales = "free_y") +
  scale_linetype_identity() +
  scale_color_manual(values = c("Nacional" = "#ff7f0e", "32 áreas" = "#1f77b4"), guide = "none") +
  scale_y_continuous(labels = function(x) paste0(x, " %"), breaks = seq(30, 70, 1),
                     expand = expansion(mult = c(0.05, 0.25))) +
  scale_x_date(date_breaks = "6 months", date_labels = "%b\n%Y",
               limits = as.Date(c("2023-01-01", "2026-08-01")), expand = expansion(mult = 0.01)) +
  labs(x = NULL, y = "Informales (% de los ocupados)",
       caption = paste0(fuente, " Informalidad según la definición del DANE.\n",
                        "Líneas verticales: alza del mínimo cada enero. Cada panel tiene su propio eje vertical.")) +
  tema +
  theme(strip.text = element_text(face = "bold", hjust = 0))

guardar(g1, "07_tasa_informalidad_nacional_32_areas.png", alto = 8.5)

#===== FIGURA 2: DISTRIBUCIÓN DEL INGRESO EN MÚLTIPLOS DEL MÍNIMO, 32 ÁREAS ====#

# Ajustes frente a la primera entrega: solo las 32 áreas (la muestra), un panel
# por año en lugar de barras superpuestas, y se marcan el mínimo y los
# $2.000.000 (mínimo más auxilio de transporte en 2026)
histo <- ocupados |>
  filter(en_areas, ANIO %in% c(2025, 2026), MES %in% meses_comparables,
         con_ingreso, n_minimos <= 3) |>
  mutate(anio = factor(ANIO))

marcas <- tibble(anio = factor(c(2025, 2026, 2026)),
                 x = c(1, 1, 2000000 / smmlv[["2026"]]),
                 etiqueta = c("1 mínimo ($1.423.500)", "1 mínimo ($1.750.905)",
                              "$2.000.000 (mínimo + auxilio)"),
                 hjust = c(1.05, 1.05, -0.05))   # texto a la izquierda o a la derecha de la línea

g2 <- ggplot(histo, aes(x = n_minimos, weight = FEX_C18, fill = anio)) +
  # density * width es la proporción de cada barra dentro de su panel (cada
  # año suma 100 %); count / sum(count) dividiría por el total de los dos años
  geom_histogram(aes(y = after_stat(100 * density * width)), binwidth = 0.05,
                 center = 0, show.legend = FALSE) +
  geom_vline(data = marcas, aes(xintercept = x), linetype = "dashed", color = "grey30") +
  geom_text(data = marcas, aes(x = x, y = Inf, label = etiqueta, hjust = hjust),
            inherit.aes = FALSE, vjust = 1.5, size = 2.7, color = "grey20") +
  facet_wrap(~ anio, ncol = 1) +
  scale_fill_manual(values = colores_anio) +
  scale_x_continuous(breaks = seq(0, 3, 0.5), labels = number_format(accuracy = 0.1, decimal.mark = ",")) +
  scale_y_continuous(labels = function(x) paste0(number(x, accuracy = 0.1, decimal.mark = ","), " %"),
                     expand = expansion(mult = c(0, 0.15))) +
  labs(x = "Ingreso laboral mensual (múltiplos del salario mínimo de cada año)",
       y = "Ocupados (%)",
       caption = paste0(fuente, " Ocupados de las 32 áreas con ingreso laboral positivo,\n",
                        "enero-agosto, hasta 3 mínimos. Barras de 0,05 mínimos; cada panel suma 100 %.")) +
  tema +
  theme(strip.text = element_text(face = "bold", hjust = 0))

guardar(g2, "07_histograma_ingreso_minimos.png", alto = 8.5)
