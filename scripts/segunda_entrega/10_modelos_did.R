# =============================================================================

# Trabajo final - Diferencias en diferencias con intensidad continua #

# Angel David Ramirez Torres - 202112704
# Juan Mario Marengo Orozco - 200615120
# Aldemar Figueroa - 202021091

# Estima, con el panel de área y mes del script 09, el modelo
#   Y_ct = a_c + g_t + b * (FA_c x Post_t) + (Z_c,2025 x Post_t)'d + e_ct
# donde FA_c es la fracción afectada de 2025 (script 08), Post_t = 1 desde
# enero de 2026 y Z_c,2025 son los controles de la PET de 2025 (script 09).
# Efectos fijos de área y de año-mes, ponderado por los ocupados del área en
# 2025 y errores agrupados por área. Incluye:
#   - Las tres medidas del resultado (tasa, logaritmos y tasas sobre la PET),
#     con y sin controles, y su p-valor con wild cluster bootstrap.
#   - Efecto mínimo detectable.
#   - Gráfica de tendencias (fracción afectada alta frente a baja).
#   - Estudio de eventos por trimestre (cuerpo) y por mes (anexo).
#   - Placebos de 2024 y 2025.
#   - Sensibilidades: Kaitz, sin ponderar, colapsado a antes y después,
#     departamentos y microdatos.
#   - Alternativas descartadas: Kaitz con la media (y su placebo de 2024) y
#     panel trimestral.
# El efecto se reporta para una diferencia de un rango intercuartil de la
# intensidad: lo que cambió de más un área del percentil 75 frente a una del
# percentil 25.
# Produce:
#   - outputs/tablas/10_resultados_principales.csv
#   - outputs/tablas/10_robustez.csv
#   - outputs/tablas/10_kaitz_media.csv
#   - outputs/tablas/10_estudio_eventos.csv
#   - outputs/tablas/10_cambio_por_area.csv
#   - outputs/modelos/10_modelos_principales.rds
#   - outputs/figuras/10_tendencias_fa_alta_baja.png
#   - outputs/figuras/10_estudio_eventos_trimestral.png
#   - outputs/figuras/10_estudio_eventos_mensual.png
#   - outputs/figuras/10_contribuciones.png
#   - outputs/figuras/10_dispersion_fa_cambio.png
#   - outputs/figuras/10_mapa_cambio_informalidad.png
# Debe correrse después de los scripts 08 y 09. El wild bootstrap hace que
# tarde unos 6 minutos.

# Preparación

library(dplyr)         # Manejo de bases
library(tidyr)         # Formato largo de las gráficas
library(fixest)        # Modelos con efectos fijos
library(ggplot2)       # Gráficos
library(ggrepel)       # Etiquetas de la dispersión
library(scales)        # Formato de ejes
library(sf)            # Mapa del cambio (funciones_mapa.R)
library(BAMMtools)     # Requerido por funciones_mapa.R
library(arrow)         # Leer parquet (microdatos)
library(here)          # Rutas relativas a la raíz del repositorio

ruta <- here()

dir.create(file.path(ruta, "outputs", "figuras"), recursive = TRUE, showWarnings = FALSE)
dir.create(file.path(ruta, "outputs", "tablas"), recursive = TRUE, showWarnings = FALSE)
dir.create(file.path(ruta, "outputs", "modelos"), recursive = TRUE, showWarnings = FALSE)

#============================== PARÁMETROS ===================================#

repeticiones_bootstrap <- 999      # wild cluster bootstrap (pesos de Rademacher)
set.seed(2026)

fuente <- "Fuente: elaboración propia con datos de la GEIH (DANE)."

controles <- c("informalidad_2025", "edad_media_pet", "prop_hombres_pet",
               "prop_media_pet", "prop_superior_pet")

# Resultados de las tres medidas (sección 1.3 del plan)
resultados <- tibble::tribble(
  ~resultado,          ~medida,                     ~etiqueta,
  "tasa_informalidad", "1. Tasa de informalidad",   "Tasa de informalidad (pp)",
  "ln_i_f",            "2. Logaritmos",             "ln(informales / formales)",
  "ln_formales",       "2. Logaritmos",             "ln(formales)",
  "ln_informales",     "2. Logaritmos",             "ln(informales)",
  "tasa_ocupacion",    "3. Tasas sobre la PET",     "Tasa de ocupación (pp)",
  "tasa_formal_pet",   "3. Tasas sobre la PET",     "Tasa de empleo formal (pp)",
  "tasa_informal_pet", "3. Tasas sobre la PET",     "Tasa de empleo informal (pp)")

tema <- theme_minimal(base_size = 10) +
  theme(plot.caption = element_text(hjust = 0, color = "grey40", size = 8),
        legend.position = "bottom",
        panel.grid.minor = element_blank())

guardar_figura <- function(grafico, nombre, ancho = 16, alto = 8.5) {
  ggsave(file.path(ruta, "outputs", "figuras", nombre), grafico,
         width = ancho, height = alto, units = "cm", dpi = 300, bg = "white")
}

guardar_tabla <- function(tabla, nombre) {
  write.csv(tabla, file.path(ruta, "outputs", "tablas", nombre), row.names = FALSE)
}

#=============================== CARGA =======================================#

caract <- read.csv(file.path(ruta, "outputs", "tablas", "09_controles_pet_2025.csv"))
nombres <- read.csv(file.path(ruta, "outputs", "tablas", "08_intensidad_por_area.csv")) |>
  select(AREA, area)

# Rango intercuartil de cada intensidad entre las 32 áreas: escala del efecto
riq_fa    <- unname(diff(quantile(caract$fraccion_afectada, c(0.25, 0.75))))
riq_kaitz <- unname(diff(quantile(caract$kaitz, c(0.25, 0.75))))
de_fa     <- sd(caract$fraccion_afectada)
cat("Rango intercuartil de la fracción afectada:", round(riq_fa, 2), "pp\n")

# Variables del modelo: intensidad x Post y cada control x Post
preparar <- function(panel, caracteristicas) {
  panel |>
    inner_join(caracteristicas, by = intersect(names(panel), names(caracteristicas))) |>
    mutate(fecha     = as.Date(fecha),
           periodo   = format(fecha, "%Y-%m"),
           trimestre = paste0(ANIO, "T", (MES - 1) %/% 3 + 1),
           fa_post    = fraccion_afectada * post,
           kaitz_post = kaitz * post,
           across(all_of(controles), ~ .x * post, .names = "{.col}_post"))
}

panel <- read.csv(file.path(ruta, "outputs", "tablas", "09_panel_area_mes.csv")) |>
  preparar(caract)
stopifnot(nrow(panel) == 1408)

controles_post <- paste0(controles, "_post")

#============================= FUNCIONES =====================================#

formula_did <- function(y, intensidad = "fa_post", con_controles = FALSE, fe = "AREA + fecha") {
  derecha <- c(intensidad, if (con_controles) controles_post)
  as.formula(paste(y, "~", paste(derecha, collapse = " + "), "|", fe))
}

# Wild cluster bootstrap con la hipótesis nula impuesta (b = 0) y pesos de
# Rademacher por área: se estima el modelo sin la intensidad, se cambia al azar
# el signo de los residuos de cada área y se reestima el modelo completo. El
# p-valor es la proporción de t simulados mayores en valor absoluto que el t
# observado. Reemplaza a fwildclusterboot, que no está en los paquetes de clase
wild_bootstrap <- function(modelo, datos, y, intensidad, con_controles, pesos, cluster = "AREA",
                           fe = "AREA + fecha", B = repeticiones_bootstrap) {
  t_obs <- tstat(modelo)[[intensidad]]
  formula_nula <- if (con_controles) {
    as.formula(paste(y, "~", paste(controles_post, collapse = " + "), "|", fe))
  } else {
    as.formula(paste(y, "~ 1 |", fe))
  }
  nula    <- feols(formula_nula, data = datos, weights = pesos)
  ajuste  <- fitted(nula)
  residuo <- resid(nula)
  grupos  <- datos[[cluster]]
  ids     <- unique(grupos)

  t_sim <- vapply(seq_len(B), function(b) {
    signo <- sample(c(-1, 1), length(ids), replace = TRUE)
    datos$y_sim <- ajuste + residuo * signo[match(grupos, ids)]
    m <- feols(formula_did("y_sim", intensidad, con_controles, fe), data = datos,
               weights = pesos, vcov = as.formula(paste("~", cluster)))
    tstat(m)[[intensidad]]
  }, numeric(1))
  mean(abs(t_sim) >= abs(t_obs))
}

# Estima un modelo y devuelve una fila con el efecto escalado y su inferencia
estimar <- function(datos, y, intensidad = "fa_post", con_controles = FALSE,
                    pesos = ~ocupados_2025, escala = riq_fa, fe = "AREA + fecha",
                    cluster = "AREA", bootstrap = TRUE) {
  m <- feols(formula_did(y, intensidad, con_controles, fe), data = datos, weights = pesos,
             vcov = as.formula(paste("~", cluster)))
  b  <- coef(m)[[intensidad]]
  se <- se(m)[[intensidad]]
  list(modelo = m,
       fila = tibble::tibble(
         resultado     = y,
         controles     = con_controles,
         beta          = b,
         error         = se,
         efecto        = b * escala,
         ic_inferior   = (b - qt(0.975, fitstat(m, "g")[[1]] - 1) * se) * escala,
         ic_superior   = (b + qt(0.975, fitstat(m, "g")[[1]] - 1) * se) * escala,
         p_cluster     = fixest::pvalue(m)[[intensidad]],
         p_wild        = if (bootstrap) wild_bootstrap(m, datos, y, intensidad, con_controles,
                                                       pesos, cluster, fe) else NA_real_,
         # Efecto mínimo detectable con 80 % de poder y 5 % de significancia
         efecto_minimo = (qnorm(0.975) + qnorm(0.80)) * se * escala,
         observaciones = nobs(m),
         grupos        = fitstat(m, "g")[[1]]))
}

#===================== RESULTADOS PRINCIPALES (3 MEDIDAS) ====================#

principales <- list()
filas <- list()
for (y in resultados$resultado) {
  for (cc in c(FALSE, TRUE)) {
    message("Modelo: ", y, if (cc) " con controles" else " sin controles")
    e <- estimar(panel, y, con_controles = cc)
    principales[[paste(y, if (cc) "con" else "sin", sep = "_")]] <- e$modelo
    filas[[length(filas) + 1]] <- e$fila
  }
}

tabla_principal <- bind_rows(filas) |>
  left_join(resultados, by = "resultado") |>
  relocate(medida, etiqueta, .after = resultado)
print(tabla_principal |> select(etiqueta, controles, efecto, p_cluster, p_wild, efecto_minimo),
      n = Inf, width = Inf)

guardar_tabla(tabla_principal, "10_resultados_principales.csv")
saveRDS(principales, file.path(ruta, "outputs", "modelos", "10_modelos_principales.rds"))

# Identidades exactas de la descomposición (sección 1.3 del plan)
chequeo <- tabla_principal |> select(resultado, controles, beta) |>
  pivot_wider(names_from = resultado, values_from = beta)
stopifnot(all(abs(chequeo$ln_i_f - (chequeo$ln_informales - chequeo$ln_formales)) < 1e-8),
          all(abs(chequeo$tasa_ocupacion - (chequeo$tasa_formal_pet + chequeo$tasa_informal_pet)) < 1e-8))

#========================= TENDENCIAS (ALTA Y BAJA) ==========================#

# Áreas por encima y por debajo de la mediana de la fracción afectada. La tasa
# de cada grupo se calcula con los totales ponderados (informales / ocupados)
mediana_fa <- median(caract$fraccion_afectada)
tendencias <- panel |>
  mutate(grupo = if_else(fraccion_afectada > mediana_fa,
                         "Fracción afectada alta", "Fracción afectada baja")) |>
  group_by(grupo, fecha) |>
  summarise(tasa = 100 * sum(informales) / sum(informales + formales), .groups = "drop")

g_tendencias <- ggplot(tendencias, aes(fecha, tasa, color = grupo)) +
  geom_vline(xintercept = as.Date("2026-01-01"), linetype = "dashed", color = "grey40") +
  annotate("text", x = as.Date("2026-01-01"), y = max(tendencias$tasa), label = "Alza de 23 %",
           hjust = 1.05, vjust = 1, size = 3, color = "grey30") +
  geom_line(linewidth = 0.6) +
  geom_point(size = 0.8) +
  scale_color_manual(values = c("Fracción afectada alta" = "#d62728",
                                "Fracción afectada baja" = "#1f77b4")) +
  scale_x_date(date_breaks = "6 months", date_labels = "%b\n%Y",
               limits = as.Date(c("2023-01-01", "2026-08-01")), expand = expansion(mult = 0.01)) +
  scale_y_continuous(labels = label_number(suffix = " %", decimal.mark = ",")) +
  labs(x = NULL, y = "Tasa de informalidad", color = NULL,
       caption = paste0(fuente, "\nCada grupo reúne 16 áreas (corte en la mediana de la fracción ",
                        "afectada de 2025). Ponderado con FEX_C18.")) +
  tema
guardar_figura(g_tendencias, "10_tendencias_fa_alta_baja.png")

#============================ ESTUDIO DE EVENTOS =============================#

# Coeficientes de la fracción afectada en cada periodo, relativos al último
# trimestre de 2025 (por trimestre) o a noviembre de 2025 (por mes, para ver
# si diciembre, cuando se anunció el alza, ya se movió). Sin controles
eventos <- function(variable, referencia) {
  m <- feols(as.formula(paste0("tasa_informalidad ~ i(", variable, ", fraccion_afectada, ref = '",
                               referencia, "') | AREA + fecha")),
             data = panel, weights = ~ocupados_2025, vcov = ~AREA)
  g <- fitstat(m, "g")[[1]]
  tibble::tibble(nombre = names(coef(m)), b = coef(m), se = se(m)) |>
    mutate(periodo = sub(paste0("^", variable, "::(.*):fraccion_afectada$"), "\\1", nombre)) |>
    bind_rows(tibble::tibble(periodo = referencia, b = 0, se = 0)) |>
    transmute(frecuencia  = if (variable == "trimestre") "Trimestre" else "Mes",
              periodo,
              efecto      = b * riq_fa,
              ic_inferior = (b - qt(0.975, g - 1) * se) * riq_fa,
              ic_superior = (b + qt(0.975, g - 1) * se) * riq_fa) |>
    arrange(periodo)
}

ev_trim <- eventos("trimestre", "2025T4")
ev_mes  <- eventos("periodo", "2025-11")
guardar_tabla(bind_rows(ev_trim, ev_mes), "10_estudio_eventos.csv")

grafico_eventos <- function(tabla, eje_x, nota) {
  tabla |>
    mutate(despues = if_else(substr(periodo, 1, 4) == "2026", "Después del alza", "Antes del alza")) |>
    ggplot(aes({{ eje_x }}, efecto, color = despues)) +
    geom_hline(yintercept = 0, color = "grey50") +
    geom_errorbar(aes(ymin = ic_inferior, ymax = ic_superior), width = 0.2, linewidth = 0.4) +
    geom_point(size = 1.5) +
    scale_color_manual(values = c("Antes del alza" = "#1f77b4", "Después del alza" = "#d62728")) +
    scale_y_continuous(labels = label_number(decimal.mark = ",")) +
    labs(x = NULL, y = "Puntos de informalidad", color = NULL,
         caption = paste0(fuente, "\n", nota)) +
    tema
}

nota_eventos <- paste0("Diferencia entre un área del percentil 75 y una del percentil 25 de la ",
                       "fracción afectada, con intervalos de 95 %\n(errores agrupados por área). ")

g_ev_trim <- grafico_eventos(ev_trim, periodo,
                             paste0(nota_eventos, "Referencia: cuarto trimestre de 2025. ",
                                    "El tercer trimestre de 2026 solo tiene julio y agosto.")) +
  scale_x_discrete(labels = function(x) sub("^(\\d{4})T(\\d)$", "T\\2\n\\1", x)) +
  theme(axis.text.x = element_text(size = 7))
guardar_figura(g_ev_trim, "10_estudio_eventos_trimestral.png")

g_ev_mes <- grafico_eventos(mutate(ev_mes, fecha = as.Date(paste0(periodo, "-01"))), fecha,
                            paste0(nota_eventos, "Referencia: noviembre de 2025.")) +
  scale_x_date(date_breaks = "6 months", date_labels = "%b\n%Y",
               limits = as.Date(c("2023-01-01", "2026-08-01")), expand = expansion(mult = 0.01))
guardar_figura(g_ev_mes, "10_estudio_eventos_mensual.png")

#========================= CONTRIBUCIONES (BARRAS) ===========================#

contribuciones <- tabla_principal |>
  filter(controles, resultado != "tasa_informalidad") |>
  mutate(panel = if_else(medida == "2. Logaritmos",
                         "Logaritmos (efecto x 100 ≈ %)", "Tasas sobre la PET (pp)"),
         escala = if_else(medida == "2. Logaritmos", 100, 1),
         across(c(efecto, ic_inferior, ic_superior), ~ .x * escala),
         etiqueta = factor(etiqueta, levels = rev(resultados$etiqueta)))

g_contrib <- ggplot(contribuciones, aes(efecto, etiqueta)) +
  geom_vline(xintercept = 0, color = "grey50") +
  geom_col(fill = "#1f77b4", width = 0.6) +
  geom_errorbar(aes(xmin = ic_inferior, xmax = ic_superior), width = 0.2, linewidth = 0.4,
                orientation = "y") +
  facet_wrap(~panel, scales = "free") +
  scale_x_continuous(labels = label_number(decimal.mark = ",")) +
  labs(x = NULL, y = NULL,
       caption = paste0(fuente, "\nEfecto de un rango intercuartil más de fracción afectada, ",
                        "con controles e intervalos de 95 %.")) +
  tema
guardar_figura(g_contrib, "10_contribuciones.png")

#===================== CAMBIO DE LA INFORMALIDAD POR ÁREA ====================#

# Enero-agosto de 2026 frente a enero-agosto de 2025, con los totales del
# periodo. Sirve para la dispersión, el mapa de resultados y el colapsado
colapsado <- panel |>
  filter(ANIO %in% c(2025, 2026), MES <= 8) |>
  group_by(AREA, ANIO) |>
  summarise(tasa_informalidad = 100 * sum(informales) / sum(informales + formales),
            .groups = "drop")

cambio <- colapsado |>
  pivot_wider(names_from = ANIO, values_from = tasa_informalidad, names_prefix = "inf_") |>
  mutate(cambio_informalidad = inf_2026 - inf_2025) |>
  left_join(caract, by = "AREA") |>
  left_join(nombres, by = "AREA")
guardar_tabla(cambio |> select(AREA, area, fraccion_afectada, kaitz, inf_2025, inf_2026,
                               cambio_informalidad, ocupados_2025),
              "10_cambio_por_area.csv")

g_dispersion <- ggplot(cambio, aes(fraccion_afectada, cambio_informalidad)) +
  geom_hline(yintercept = 0, color = "grey50") +
  geom_smooth(aes(weight = ocupados_2025), method = "lm", formula = y ~ x,
              color = "#d62728", fill = "grey85", linewidth = 0.6) +
  geom_point(aes(size = ocupados_2025), color = "#1f77b4", alpha = 0.7) +
  geom_text_repel(aes(label = area), size = 2.2, seed = 2026, max.overlaps = Inf,
                  segment.size = 0.2, segment.color = "grey50") +
  scale_size_area(max_size = 6, guide = "none") +
  scale_x_continuous(labels = label_number(suffix = " %", decimal.mark = ",")) +
  scale_y_continuous(labels = label_number(decimal.mark = ",")) +
  labs(x = "Fracción afectada (2025)", y = "Cambio de la informalidad (pp)",
       caption = paste0(fuente, "\nEnero-agosto de 2026 frente a enero-agosto de 2025. ",
                        "El tamaño del punto y la recta usan los ocupados de 2025.")) +
  tema
guardar_figura(g_dispersion, "10_dispersion_fa_cambio.png", alto = 10)

# Mapa del cambio (comentario E1), con el mismo formato de los mapas del
# script 08. Cortes fijos y simétricos alrededor de cero: rojo donde la
# informalidad subió y azul donde bajó
source(file.path(ruta, "scripts", "segunda_entrega", "funciones_mapa.R"), local = TRUE,
       encoding = "UTF-8")
# Con signo, y sin "-0,0" ni "+0,0" para los valores que redondean a cero
formato_pp <- function(x) {
  x <- round(x, 1)
  ifelse(x == 0, "0,0", formatC(x, format = "f", digits = 1, decimal.mark = ",", flag = "+"))
}
cortes_cambio <- c(floor(min(cambio$cambio_informalidad)), -4, -2, 0, 2, 5,
                   ceiling(max(cambio$cambio_informalidad)))
g_mapa_cambio <- mapa_areas(
  cambio, "cambio_informalidad", "Cambio de la\ninformalidad\n(pp)", formato_pp,
  paste0("Enero-agosto de 2026 frente a enero-agosto de 2025.\n",
         "Cundinamarca (gris) no tiene área propia. San Andrés, en el recuadro."),
  "Fuente: elaboración propia con datos de la GEIH (DANE) y el MGN (DANE).",
  cortes = cortes_cambio, paleta = "RdBu", invertir = TRUE)
ggsave(file.path(ruta, "outputs", "figuras", "10_mapa_cambio_informalidad.png"), g_mapa_cambio,
       width = 13, height = 12, units = "cm", dpi = 300, bg = "white")

#========================= PLACEBOS Y SENSIBILIDADES =========================#

# Ocupados de las 32 áreas desde 2023 (microdatos): sirven para el Kaitz con
# la media y para la versión con microdatos
GEIH <- read_parquet(
  file.path(ruta, "data", "procesada", "geih_panel_2022_2026_clean.parquet"),
  col_select = c("ANIO", "MES", "DIRECTORIO", "SECUENCIA_P", "ORDEN", "FEX_C18",
                 "AREA", "OCI", "P3271", "P6040", "P3042", "INGLABO")) |>
  filter(ANIO >= 2023, !is.na(AREA), OCI %in% "Ocupado")
EI <- read_parquet(file.path(ruta, "data", "procesada", "geih_informalidad_2022_2026.parquet")) |>
  filter(ANIO >= 2023)

# Kaitz con la media (alternativa descartada, tabla 8 del documento): mínimo
# de 2025 sobre el ingreso laboral medio de 2025 de los ocupados con ingreso
# positivo. La media usa todos los ingresos, sin tratar atípicos
kaitz_media <- GEIH |>
  filter(ANIO == 2025, !is.na(INGLABO), INGLABO > 0) |>
  group_by(AREA) |>
  summarise(kaitz_media = 1423500 / weighted.mean(INGLABO, FEX_C18), .groups = "drop")
riq_kaitz_media <- unname(diff(quantile(kaitz_media$kaitz_media, c(0.25, 0.75))))
panel <- panel |>
  left_join(kaitz_media, by = "AREA") |>
  mutate(kaitz_media_post = kaitz_media * post)

# Comparación de los dos Kaitz: cuánto varían entre áreas y cuánto se
# correlacionan con la informalidad de 2025
caract_kaitz <- left_join(caract, kaitz_media, by = "AREA")
describir_kaitz <- function(x, medida) {
  tibble(medida, minimo = min(x), maximo = max(x), coef_variacion = sd(x) / mean(x),
         areas_igual_a_1 = sum(x == 1),
         rango_intercuartil = unname(diff(quantile(x, c(0.25, 0.75)))),
         correlacion_informalidad_2025 = cor(x, caract_kaitz$informalidad_2025))
}
comparacion_kaitz <- bind_rows(describir_kaitz(caract_kaitz$kaitz, "Mínimo / mediana"),
                               describir_kaitz(caract_kaitz$kaitz_media, "Mínimo / media"))
print(comparacion_kaitz, width = Inf)
guardar_tabla(comparacion_kaitz, "10_kaitz_media.csv")

# Placebo: se finge que el alza fue en enero de 2024 o de 2025. Se usan los
# meses antes del año placebo y enero-agosto de ese año, igual que en 2026
placebo <- function(anio) {
  panel |>
    filter(ANIO < anio | (ANIO == anio & MES <= 8)) |>
    mutate(post = as.integer(ANIO == anio),
           fa_post    = fraccion_afectada * post,
           kaitz_post = kaitz * post,
           kaitz_media_post = kaitz_media * post,
           across(all_of(controles), ~ .x * post, .names = "{.col}_post"))
}

robustez <- list()
agregar_fila <- function(especificacion, e) {
  robustez[[length(robustez) + 1]] <<- mutate(e$fila, especificacion = especificacion,
                                              .before = 1)
}

for (cc in c(FALSE, TRUE)) {
  # Principal (para comparar en la misma tabla)
  agregar_fila("Principal", estimar(panel, "tasa_informalidad", con_controles = cc,
                                    bootstrap = FALSE))
  # Kaitz como intensidad
  agregar_fila("Kaitz", estimar(panel, "tasa_informalidad", "kaitz_post", cc,
                                escala = riq_kaitz, bootstrap = FALSE))
  # Sin ponderar
  agregar_fila("Sin ponderar", estimar(panel, "tasa_informalidad", con_controles = cc,
                                       pesos = NULL, bootstrap = FALSE))
  # Placebos con la fracción afectada y con el Kaitz
  for (anio in c(2024, 2025)) {
    agregar_fila(paste("Placebo", anio), estimar(placebo(anio), "tasa_informalidad",
                                                 con_controles = cc, bootstrap = FALSE))
    agregar_fila(paste("Placebo", anio, "(Kaitz)"),
                 estimar(placebo(anio), "tasa_informalidad", "kaitz_post", cc,
                         escala = riq_kaitz, bootstrap = FALSE))
  }
}

# Colapsado a antes y después: 32 áreas x 2 periodos (enero-agosto de 2025 y
# 2026). Robusto a la correlación serial (Bertrand, Duflo y Mullainathan, 2004)
datos_colapsados <- colapsado |>
  left_join(caract, by = "AREA") |>
  mutate(post = as.integer(ANIO == 2026),
         fa_post = fraccion_afectada * post,
         across(all_of(controles), ~ .x * post, .names = "{.col}_post"))
for (cc in c(FALSE, TRUE)) {
  agregar_fila("Colapsado (2 periodos)",
               estimar(datos_colapsados, "tasa_informalidad", con_controles = cc,
                       fe = "AREA + ANIO", bootstrap = FALSE))
}

# Departamentos: cabeceras y zona rural, 33 departamentos. La escala es la
# misma de las áreas (un rango intercuartil de las 32 áreas)
caract_dpto <- read.csv(file.path(ruta, "outputs", "tablas", "09_departamentos_2025.csv"))
panel_dpto <- read.csv(file.path(ruta, "outputs", "tablas", "09_panel_departamento_mes.csv")) |>
  preparar(select(caract_dpto, DPTO, fraccion_afectada, kaitz, all_of(controles), ocupados_2025))
for (cc in c(FALSE, TRUE)) {
  agregar_fila("Departamentos", estimar(panel_dpto, "tasa_informalidad", con_controles = cc,
                                        fe = "DPTO + fecha", cluster = "DPTO", bootstrap = FALSE))
}

# Microdatos: probabilidad de ser informal (x 100) de cada ocupado de las 32
# áreas, ponderada con FEX_C18, con controles individuales (sexo, edad y
# educación) como efectos fijos. La intensidad sigue variando en 32 áreas
micro <- GEIH |>
  left_join(EI, by = c("DIRECTORIO", "SECUENCIA_P", "ORDEN", "ANIO", "MES"),
            relationship = "one-to-one") |>
  mutate(informal = 100 * (EI == 0),
         fecha    = as.Date(paste(ANIO, MES, 1, sep = "-")),
         post     = as.integer(ANIO >= 2026),
         edad     = pmin(P6040, 80),
         educ     = coalesce(as.character(P3042), "Sin dato")) |>
  left_join(caract, by = "AREA") |>
  mutate(fa_post = fraccion_afectada * post,
         across(all_of(controles), ~ .x * post, .names = "{.col}_post"))
rm(GEIH, EI)
for (cc in c(FALSE, TRUE)) {
  agregar_fila("Microdatos (individuos)",
               estimar(micro, "informal", con_controles = cc, pesos = ~FEX_C18,
                       fe = "AREA + fecha + P3271 + edad + educ", bootstrap = FALSE))
}
rm(micro)

# Alternativas descartadas (tabla 8 del documento): el Kaitz con la media y su
# placebo de 2024, y el panel trimestral
for (cc in c(FALSE, TRUE)) {
  agregar_fila("Kaitz con la media", estimar(panel, "tasa_informalidad", "kaitz_media_post", cc,
                                             escala = riq_kaitz_media, bootstrap = FALSE))
  agregar_fila("Placebo 2024 (Kaitz con la media)",
               estimar(placebo(2024), "tasa_informalidad", "kaitz_media_post", cc,
                       escala = riq_kaitz_media, bootstrap = FALSE))
}

# Panel trimestral: totales de cada área y trimestre, 32 áreas x 15 trimestres
# (el tercero de 2026 solo tiene julio y agosto)
panel_trimestral <- panel |>
  group_by(AREA, ANIO, trimestre) |>
  summarise(informales = sum(informales), formales = sum(formales), .groups = "drop") |>
  mutate(tasa_informalidad = 100 * informales / (informales + formales),
         post = as.integer(ANIO >= 2026)) |>
  left_join(caract, by = "AREA") |>
  mutate(fa_post = fraccion_afectada * post,
         across(all_of(controles), ~ .x * post, .names = "{.col}_post"))
for (cc in c(FALSE, TRUE)) {
  agregar_fila("Panel trimestral", estimar(panel_trimestral, "tasa_informalidad", con_controles = cc,
                                           fe = "AREA + trimestre", bootstrap = FALSE))
}

tabla_robustez <- bind_rows(robustez)
print(tabla_robustez |> select(especificacion, controles, efecto, error, p_cluster, observaciones),
      n = Inf, width = Inf)
guardar_tabla(tabla_robustez, "10_robustez.csv")

#===============================================================================
