# =============================================================================

# Trabajo final - Gráficos descriptivos de la propuesta #

# Angel David Ramirez Torres - 202112704
# Juan Mario Marengo Orozco - 200615120
# Aldemar Figueroa - 202021091

# Gráficos de la primera entrega:
#   1. Histograma del ingreso laboral en número de mínimos (2025 vs 2026)
#   2. El mismo histograma con barras más anchas
#   3. Box plot del ingreso en número de mínimos por año (2023-2026)
#   4. Tasa de informalidad mensual (2023-2026)
#   5. Ingreso laboral promedio de formales e informales por año (2023-2026)

# Preparación

library(dplyr)         # Manejo de bases
library(ggplot2)       # Gráficos
library(scales)        # Formato de ejes (porcentajes, miles)
library(arrow)         # Leer parquet
library(here)          # Rutas relativas a la raíz del repositorio

# Ruta del trabajo: la raíz del repositorio (abran el RProject o hagan setwd)
ruta <- here()   # Raíz del repositorio (here la detecta con la carpeta .git)

dir.create(file.path(ruta, "outputs", "figuras"), recursive = TRUE, showWarnings = FALSE)
dir.create(file.path(ruta, "outputs", "tablas"), recursive = TRUE, showWarnings = FALSE)

#============================== PARÁMETROS ===================================#

# Salario mínimo mensual legal vigente (coincide con la moda de INGLABO)
smmlv <- c("2023" = 1160000, "2024" = 1300000, "2025" = 1423500, "2026" = 1750905)

# Para comparar periodos iguales usamos enero-agosto de cada año
meses_comparables <- 1:8

fuente <- "Fuente: Elaboración propia con datos de la GEIH (DANE)."

# Tema común para todos los gráficos
tema <- theme_minimal(base_size = 11) +
  theme(plot.title = element_text(face = "bold"),
        plot.caption = element_text(hjust = 0, color = "grey40"),
        legend.position = "bottom",
        panel.grid.minor = element_blank())

colores_anio <- c("2025" = "#1f77b4", "2026" = "#d62728")

#============================ FUNCIONES ======================================#

# Cuantil ponderado (los factores de expansión cambian por persona)
cuantil_p <- function(x, w, p = 0.5) {
  o  <- order(x)
  x  <- x[o]
  cw <- cumsum(w[o]) / sum(w)
  sapply(p, function(q) x[which(cw >= q)[1]])
}

guardar <- function(grafico, nombre, ancho = 8, alto = 5) {
  ggsave(file.path(ruta, "outputs", "figuras", nombre), grafico,
         width = ancho, height = alto, dpi = 300, bg = "white")
}

#========================= CARGA Y VARIABLES =================================#

GEIH <- read_parquet(
  file.path(ruta, "data", "procesada", "geih_panel_2022_2026_clean.parquet"),
  col_select = c("ANIO", "MES", "DIRECTORIO", "SECUENCIA_P", "ORDEN", "FEX_C18",
                 "OCI", "INGLABO")) |>
  filter(ANIO >= 2023)   # El panel trae desde 2022; los gráficos usan 2023-2026

# Informalidad: definición oficial del DANE (GEIH Marco 2018, CIET 17), construida
# en el script 02 (variable EI: 1 formal, 0 informal) y guardada por persona y
# mes en geih_informalidad_2022_2026.parquet. Se une con la llave de la persona
EI <- read_parquet(file.path(ruta, "data", "procesada", "geih_informalidad_2022_2026.parquet"))

GEIH <- GEIH |>
  left_join(EI, by = c("DIRECTORIO", "SECUENCIA_P", "ORDEN", "ANIO", "MES"),
            relationship = "one-to-one")
rm(EI)

# Ocupados de 2023 a 2026
ocupados <- GEIH |>
  filter(OCI %in% "Ocupado") |>
  mutate(anio       = factor(ANIO),
         fecha      = as.Date(paste(ANIO, MES, 1, sep = "-")),
         informal   = EI == 0,                   # informal según el DANE
         smmlv_anio = smmlv[as.character(ANIO)],
         n_minimos  = INGLABO / smmlv_anio)      # en mínimos del propio año

# Tamaño promedio del hogar de cada año (personas por hogar). Hogar =
# DIRECTORIO + SECUENCIA_P dentro de cada mes; todos sus miembros tienen el
# mismo factor de expansión, que se usa como peso del hogar
tamano_hogar <- GEIH |>
  group_by(ANIO, MES, DIRECTORIO, SECUENCIA_P) |>
  summarise(personas = n(), fex = first(FEX_C18), .groups = "drop") |>
  group_by(ANIO) |>
  summarise(personas = weighted.mean(personas, fex), .groups = "drop")

tamano_hogar <- setNames(tamano_hogar$personas, tamano_hogar$ANIO)
print(tamano_hogar)

rm(GEIH)

# Periodo comparable (enero-agosto) y ocupados con ingreso laboral positivo
comparable  <- ocupados |> filter(MES %in% meses_comparables)
con_ingreso <- comparable |> filter(INGLABO > 0)

#=============== GRÁFICO 1: HISTOGRAMA EN NÚMERO DE MÍNIMOS ==================#

# El ingreso de cada año se divide por el mínimo de ese mismo año, así el pico
# en 1 muestra cuántos ganan justo el mínimo vigente. Las barras se centran en
# los múltiplos del ancho para que el mínimo exacto quede en la barra de 1
histograma <- function(ancho_barra, subtitulo) {
  con_ingreso |>
    filter(ANIO %in% c(2025, 2026), n_minimos <= 4) |>
    ggplot(aes(x = n_minimos, weight = FEX_C18, fill = anio)) +
    geom_histogram(aes(y = after_stat(density)), binwidth = ancho_barra, center = 0,
                   position = "identity", alpha = 0.5) +
    geom_vline(xintercept = 1, linetype = "dashed", color = "grey30") +
    annotate("text", x = 1, y = Inf, vjust = 1.5, hjust = -0.05, size = 3,
             label = "1 SMMLV del año", color = "grey30") +
    scale_fill_manual(values = colores_anio) +
    scale_x_continuous(breaks = 0:4) +
    labs(title = "Distribución del ingreso laboral mensual de los ocupados",
         subtitle = subtitulo,
         x = "Ingreso laboral mensual (número de salarios mínimos del año)",
         y = "Densidad", fill = "Año",
         caption = paste(fuente, "Ocupados con ingreso laboral positivo, hasta 4 mínimos.")) +
    tema
}

g1 <- histograma(0.05, "Ingreso en múltiplos del salario mínimo de cada año (2025: $1.423.500; 2026: $1.750.905). Enero-agosto")
guardar(g1, "01_histograma_ingreso_minimos.png")

#============= GRÁFICO 2: HISTOGRAMA CON BARRAS MÁS ANCHAS ===================#

# Barras de 0.25 mínimos: se pierde el detalle de los valores redondos y queda
# la forma general de la distribución
g2 <- histograma(0.25, "Ingreso en múltiplos del salario mínimo de cada año. Barras de 0,25 mínimos. Enero-agosto")
guardar(g2, "02_histograma_bins_anchos.png")

#=============== GRÁFICO 3: BOX PLOT DEL INGRESO POR AÑO =====================#

# Como hay factores de expansión, los cuantiles se calculan a mano (ponderados)
# y se dibujan con stat = "identity". Bigotes: percentiles 5 y 95; no se
# dibujan atípicos
cajas <- con_ingreso |>
  group_by(anio) |>
  summarise(q = list(cuantil_p(n_minimos, FEX_C18, c(0.05, 0.25, 0.5, 0.75, 0.95))),
            media = weighted.mean(n_minimos, FEX_C18), .groups = "drop") |>
  mutate(p05 = sapply(q, `[`, 1), p25 = sapply(q, `[`, 2), p50 = sapply(q, `[`, 3),
         p75 = sapply(q, `[`, 4), p95 = sapply(q, `[`, 5)) |>
  select(-q)

print(cajas)

g3 <- ggplot(cajas, aes(x = anio)) +
  geom_hline(yintercept = 1, linetype = "dashed", color = "grey30") +
  geom_boxplot(aes(ymin = p05, lower = p25, middle = p50, upper = p75, ymax = p95,
                   fill = anio == "2026"),
               stat = "identity", width = 0.55, alpha = 0.7) +
  geom_point(aes(y = media), shape = 23, size = 2.5, fill = "white") +
  geom_text(aes(y = media, label = paste("Media:", number(media, accuracy = 0.01, decimal.mark = ","))),
            hjust = -0.25, size = 3) +
  scale_fill_manual(values = c("FALSE" = "grey70", "TRUE" = "#d62728"), guide = "none") +
  scale_y_continuous(breaks = seq(0, 6, 0.5)) +
  labs(title = "Ingreso laboral mensual por año, en salarios mínimos",
       subtitle = "Ocupados con ingreso positivo, enero-agosto de cada año. Línea punteada: 1 SMMLV del año",
       x = NULL, y = "Ingreso laboral mensual (número de salarios mínimos del año)",
       caption = paste0(fuente, "\nCaja: percentiles 25-75; línea: mediana; rombo: media; ",
                        "bigotes: percentiles 5 y 95. Cálculos ponderados con factor de expansión.")) +
  tema

guardar(g3, "03_boxplot_ingreso_anios.png")

#============ GRÁFICO 4: TASA DE INFORMALIDAD MENSUAL DESDE 2023 =============#

# Informales como % del total de ocupados, mes a mes desde enero de 2023
serie <- ocupados |>
  group_by(fecha) |>
  summarise(tasa_inf = weighted.mean(informal, FEX_C18), .groups = "drop")

# Alzas del mínimo de cada enero, para marcarlas en el gráfico
alzas <- tibble(fecha = as.Date(paste0(names(smmlv), "-01-01")),
                alza  = smmlv / lag(smmlv) - 1) |>
  mutate(alza = if_else(is.na(alza), 0.16, alza),   # 2023: 1.000.000 -> 1.160.000
         etiqueta = paste0("Alza SMMLV\n", percent(alza, accuracy = 0.1)))

g4 <- ggplot(serie, aes(x = fecha, y = tasa_inf)) +
  geom_vline(data = alzas, aes(xintercept = fecha,
                               linetype = fecha == as.Date("2026-01-01")),
             color = "grey40", show.legend = FALSE) +
  geom_text(data = alzas, aes(x = fecha, y = Inf, label = etiqueta),
            vjust = 1.2, hjust = -0.05, size = 2.8, color = "grey30",
            lineheight = 0.9) +
  geom_line(linewidth = 0.9, color = "#ff7f0e") +
  geom_point(size = 1.5, color = "#ff7f0e") +
  scale_linetype_manual(values = c("FALSE" = "dotted", "TRUE" = "dashed")) +
  scale_y_continuous(labels = percent_format(accuracy = 1), limits = c(0, 1),
                     breaks = seq(0, 1, 0.1), expand = expansion(mult = c(0, 0.08))) +
  scale_x_date(breaks = seq(min(serie$fecha), max(serie$fecha), by = "3 months"),
               date_labels = "%b\n%Y") +
  labs(title = "Evolución de la tasa de informalidad laboral",
       subtitle = "Ocupados informales como porcentaje del total de ocupados, enero 2023 - agosto 2026",
       x = NULL, y = "Informales (% del total de ocupados)",
       caption = paste(fuente, "Informalidad según la definición del DANE (GEIH Marco 2018).")) +
  tema

guardar(g4, "04_tasa_informalidad.png")

#========== GRÁFICO 5: INGRESO PROMEDIO DE FORMALES E INFORMALES =============#

# Referencia: costo de la canasta básica de un hogar de tamaño promedio, medido
# con la línea de pobreza monetaria del DANE (valor mensual por persona,
# nacional) multiplicada por las personas por hogar de cada año en la GEIH.
# El DANE la publica una vez al año, así que la mensualizamos nosotros:
#   - 2023-2025: el valor anual se reparte mes a mes según el IPC del mes
#     frente al IPC promedio del año (el promedio anual queda igual al oficial)
#   - 2026 (aún no publicada): se extiende la línea de 2025 con el IPC
# OJO: es una estimación propia, no un dato oficial mensual. Se usa el IPC total
# (el DANE actualiza sus líneas con el IPC de los hogares de menores ingresos)
linea_pobreza <- c("2023" = 435375, "2024" = 460198, "2025" = 482041)   # DANE, boletines de pobreza monetaria

# Índice total del IPC del DANE (serie de empalme, base dic 2018 = 100),
# descargado de dane.gov.co (anex-IPC-Indices-sep2026.xlsx). La hoja tiene los
# meses en filas y los años en columnas; la fila "Mes" trae los años
hoja_ipc <- openxlsx::read.xlsx(file.path(ruta, "data", "externos", "anex-IPC-Indices-sep2026.xlsx"),
                                sheet = 1, colNames = FALSE)
fila_anios <- which(hoja_ipc$X1 == "Mes")
anios_ipc  <- as.numeric(unlist(hoja_ipc[fila_anios, -1]))

ipc <- lapply(seq_along(anios_ipc), function(j) {
  tibble(fecha  = as.Date(paste(anios_ipc[j], 1:12, 1, sep = "-")),
         indice = as.numeric(hoja_ipc[fila_anios + 1:12, j + 1]))
}) |>
  bind_rows() |>
  filter(!is.na(indice)) |>
  mutate(anio = format(fecha, "%Y"))

# IPC promedio de cada año con línea oficial (base de la mensualización)
ipc_promedio <- ipc |>
  filter(anio %in% names(linea_pobreza)) |>
  group_by(anio) |>
  summarise(ipc_medio = mean(indice), .groups = "drop")

# Para 2026 se toma como base la línea y el IPC promedio de 2025
canasta <- ipc |>
  filter(anio >= "2023", fecha <= max(ocupados$fecha)) |>
  mutate(anio_base = if_else(anio %in% names(linea_pobreza), anio, "2025")) |>
  left_join(ipc_promedio, by = c("anio_base" = "anio")) |>
  mutate(valor = tamano_hogar[anio] * linea_pobreza[anio_base] * indice / ipc_medio / 1e6,
         proyectado = !(anio %in% names(linea_pobreza)))

print(canasta |> group_by(anio) |> summarise(promedio_millones = mean(valor)))

# Ingreso laboral mensual promedio (pesos corrientes) de formales e informales,
# mes a mes, y salario mínimo vigente
ingreso_tipo <- ocupados |>
  filter(INGLABO > 0) |>
  mutate(tipo = if_else(informal, "Ingreso promedio informales", "Ingreso promedio formales")) |>
  group_by(fecha, tipo) |>
  summarise(valor = weighted.mean(INGLABO, FEX_C18) / 1e6, .groups = "drop")

minimo_mensual <- ingreso_tipo |>
  distinct(fecha) |>
  mutate(tipo = "Salario mínimo", valor = smmlv[format(fecha, "%Y")] / 1e6)

etiqueta_canasta <- "Canasta básica del hogar promedio (línea de pobreza, estimación propia)"
etiqueta_proyeccion <- "Canasta básica 2026 (proyectada con IPC)"

# La parte proyectada arranca en diciembre de 2025 para que la línea sea continua
canasta_g5 <- bind_rows(
  canasta |> filter(!proyectado) |> transmute(fecha, valor, tipo = etiqueta_canasta),
  canasta |> filter(proyectado | fecha == as.Date("2025-12-01")) |>
    transmute(fecha, valor, tipo = etiqueta_proyeccion))

orden_tipos <- c("Ingreso promedio formales", "Ingreso promedio informales", "Salario mínimo",
                 etiqueta_canasta, etiqueta_proyeccion)

datos_g5 <- bind_rows(ingreso_tipo, canasta_g5) |>
  mutate(tipo = factor(tipo, levels = orden_tipos))
minimo_mensual <- minimo_mensual |> mutate(tipo = factor(tipo, levels = orden_tipos))

g5 <- ggplot(datos_g5, aes(x = fecha, y = valor, color = tipo, linetype = tipo)) +
  geom_vline(xintercept = as.Date(paste0(names(smmlv), "-01-01")),
             linetype = "dotted", color = "grey70") +
  geom_step(data = minimo_mensual, linewidth = 0.8) +   # el mínimo sube de golpe en enero
  geom_line(linewidth = 0.9) +
  geom_point(data = filter(datos_g5, grepl("Ingreso", tipo)), size = 1.2) +
  scale_color_manual(values = setNames(c("#2ca02c", "#ff7f0e", "grey30", "#9467bd", "#9467bd"),
                                       orden_tipos), drop = FALSE) +
  scale_linetype_manual(values = setNames(c("solid", "solid", "dashed", "solid", "dotted"),
                                          orden_tipos), drop = FALSE) +
  scale_y_continuous(labels = number_format(accuracy = 0.5, decimal.mark = ","),
                     limits = c(0, NA), breaks = seq(0, 4, 0.5),
                     expand = expansion(mult = c(0, 0.05))) +
  scale_x_date(breaks = seq(min(datos_g5$fecha), max(datos_g5$fecha), by = "3 months"),
               date_labels = "%b\n%Y") +
  guides(color = guide_legend(ncol = 2), linetype = guide_legend(ncol = 2)) +
  labs(title = "Ingreso laboral de formales e informales frente al costo de la canasta básica",
       subtitle = "Mensual, enero 2023 - agosto 2026, millones de pesos corrientes. Líneas punteadas verticales: alza del mínimo cada enero",
       x = NULL, y = "Millones de pesos corrientes al mes", color = NULL, linetype = NULL,
       caption = paste0(fuente, " Informalidad según la definición del DANE (GEIH Marco 2018).\n",
                        "Canasta básica: línea de pobreza monetaria nacional del DANE (2023-2025) por personas por hogar en la GEIH\n(",
                        paste(names(tamano_hogar), number(tamano_hogar, accuracy = 0.01, decimal.mark = ","),
                              sep = ": ", collapse = "; "), ").\n",
                        "Mensualizada con el IPC; 2026 proyectada con el IPC a partir de 2025. ",
                        "Estimación propia, no es un dato mensual oficial.")) +
  tema

guardar(g5, "05_ingreso_formal_informal.png", ancho = 9, alto = 6)

#===================== ESTADÍSTICAS PARA LA NARRATIVA ========================#

# Cifras de apoyo por año (enero-agosto): ocupados, informalidad, ingreso
# mediano y medio, ingreso medio de formales e informales y porcentaje de
# ocupados que gana alrededor de un mínimo (entre 0.95 y 1.05 del mínimo del año)
estadisticas <- con_ingreso |>
  group_by(ANIO) |>
  summarise(ingreso_mediano     = cuantil_p(INGLABO, FEX_C18),
            ingreso_medio       = weighted.mean(INGLABO, FEX_C18),
            ingreso_medio_formal   = weighted.mean(INGLABO[!informal], FEX_C18[!informal]),
            ingreso_medio_informal = weighted.mean(INGLABO[informal], FEX_C18[informal]),
            pct_en_el_minimo    = 100 * weighted.mean(abs(n_minimos - 1) <= 0.05, FEX_C18),
            pct_bajo_el_minimo  = 100 * weighted.mean(n_minimos < 0.95, FEX_C18),
            .groups = "drop") |>
  left_join(comparable |>
              group_by(ANIO) |>
              summarise(ocupados_millones = sum(FEX_C18) / length(meses_comparables) / 1e6,  # promedio mensual
                        tasa_informalidad = 100 * weighted.mean(informal, FEX_C18)),
            by = "ANIO")

print(estadisticas)

write.csv(estadisticas, file.path(ruta, "outputs", "tablas", "estadisticas_descriptivas.csv"),
          row.names = FALSE)

#===============================================================================

