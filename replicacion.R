# =============================================================================

# Trabajo final - Script de replicación #
# El alza de 23 % del salario mínimo de 2026 y la informalidad en las
# ciudades de Colombia (Grupo 8)

# Alejandra Zakzuk
# David Grijalba
# Angel Ramírez
# Aldemar Figueroa
# Juan Marengo

# Este script contiene todo el tratamiento de los datos del trabajo, desde los
# microdatos mensuales de la GEIH hasta los modelos, y reproduce todas las
# figuras y las tablas de datos de las que salen las cifras del documento
# (Entrega_final.pdf). No necesita ningún otro archivo de código.
#
# Datos: no se incluyen en la entrega (los microdatos pesan 360 MB). Las rutas
# se arman con here(), desde la raíz del proyecto, que está organizado así:
#   data/raw/<año>/<mes>/: microdatos mensuales de la Gran Encuesta Integrada
#     de Hogares (GEIH, DANE), de 2022/enero a 2026/agosto (56 meses). Cada
#     mes trae cuatro módulos (ver la sección 1).
#   data/raw/shapefiles/MGN_DPTO_POLITICO.*: departamentos del Marco
#     Geoestadístico Nacional (DANE), para los mapas.
#   data/externos/anex-IPC-Indices-sep2026.xlsx: índice de precios al
#     consumidor (DANE).
#
# El análisis usa de enero de 2023 a agosto de 2026: en 2022, ocho de las 32
# áreas no traen la variable AREA. 2022 solo se usa en la validación contra
# las cifras del DANE (sección 2) y en el flujo de los datos (sección 6).
#
# Resultados: el script crea la carpeta entregables/outputs/ (en adelante,
# outputs/) con las dos bases que producen las secciones 1 y 2, las tablas
# (CSV), las figuras (PNG) y los modelos (objetos de fixest) del documento. Al
# inicio de cada sección se indica qué archivos produce y a qué tabla o figura
# del documento corresponden.
#
# Secciones:
#   0. Parámetros, paquetes y elementos comunes
#   1. Importación y apilamiento de los microdatos de la GEIH
#   2. Informalidad según el DANE y validación contra las cifras oficiales
#   3. Alza nominal y real del salario mínimo, 2023-2026
#   4. Estadísticas descriptivas (nacional y 32 áreas)
#   5. Intensidad del tratamiento por área (fracción afectada y Kaitz) y mapas
#   6. Panel de área y mes para los modelos
#   7. Diferencias en diferencias, estudio de eventos, robustez y alternativas
#   8. Shiny App: resume la historia, los resultados y las pruebas. Se abre
#      al final si abrir_app es TRUE, y también se puede abrir sola (secciones
#      0 y 8) cuando outputs/ ya existe

#============================== PARÁMETROS ===================================#

# Repeticiones del wild cluster bootstrap. Con 999 se obtienen exactamente los
# p-valores del documento; con menos el script es más rápido
repeticiones_bootstrap <- 999

# Abrir la Shiny App al terminar (sección 8). Solo se abre en una sesión
# interactiva, por ejemplo al correr el script en RStudio
abrir_app <- TRUE

#============================ PAQUETES ======================================#

library(here)          # Rutas desde la raíz del proyecto
library(dplyr)         # Manejo de bases
library(tidyr)         # Formato ancho y largo
library(readr)         # Leer los microdatos en CSV (sección 1)
library(readxl)        # Leer el anexo del IPC (xlsx)
library(arrow)         # Leer parquet
library(ggplot2)       # Gráficos y mapas (geom_sf)
library(scales)        # Formato de ejes
library(ggrepel)       # Etiquetas que no se superponen
library(sf)            # Shapefile de departamentos
library(BAMMtools)     # Cortes naturales de Jenks
library(fixest)        # Modelos con efectos fijos
library(shiny)         # Shiny App (sección 8)
library(shinydashboard) # Diseño de tablero de la app (menú lateral y cajas)
library(plotly)        # Gráficos interactivos de la app (ggplotly)
library(DT)            # Tablas interactivas de la app

# Carpetas de resultados
for (sub_carpeta in c("tablas", "figuras", "modelos", "bases")) {
  dir.create(here("entregables", "outputs", sub_carpeta), recursive = TRUE, showWarnings = FALSE)
}

#========================= ELEMENTOS COMUNES =================================#

# Salario mínimo mensual (pesos corrientes) y decreto que lo fijó. El de 2022
# solo sirve para calcular el alza de 2023
smmlv <- c("2022" = 1000000, "2023" = 1160000, "2024" = 1300000,
           "2025" = 1423500, "2026" = 1750905)
decretos <- c("2023" = "Decreto 2613 de 2022", "2024" = "Decreto 2292 de 2023",
              "2025" = "Decreto 1572 de 2024", "2026" = "Decreto 1469 de 2025")
minimo_2025 <- smmlv[["2025"]]
minimo_2026 <- smmlv[["2026"]]

# Periodo comparable: enero-agosto de cada año (agosto de 2026 es el último mes)
meses_comparables <- 1:8

# Nombre de cada una de las 32 áreas. El código (AREA) es el código DANE del
# departamento de la capital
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

fuente      <- "Fuente: elaboración propia con datos de la GEIH (DANE)."
fuente_mapa <- "Fuente: elaboración propia con datos de la GEIH (DANE) y el MGN (DANE)."

# Tema común. Las figuras se guardan al ancho del texto del documento
# (16 cm), así que el tamaño de letra del gráfico es el que se ve impreso
tema <- theme_minimal(base_size = 10) +
  theme(plot.caption = element_text(hjust = 0, color = "grey40", size = 8),
        legend.position = "bottom",
        panel.grid.minor = element_blank())

guardar_figura <- function(grafico, nombre, ancho = 16, alto = 8.5) {
  ggsave(here("entregables", "outputs", "figuras", nombre), grafico,
         width = ancho, height = alto, units = "cm", dpi = 300, bg = "white")
}

guardar_tabla <- function(tabla, nombre, ...) {
  write.csv(tabla, here("entregables", "outputs", "tablas", nombre), row.names = FALSE, ...)
}

leer_tabla <- function(nombre) read.csv(here("entregables", "outputs", "tablas", nombre))

# Mediana ponderada (los factores de expansión cambian por persona)
mediana_p <- function(x, w) {
  o  <- order(x)
  cw <- cumsum(w[o]) / sum(w)
  x[o][which(cw >= 0.5)[1]]
}

# Llaves: una persona es DIRECTORIO (vivienda), SECUENCIA_P (hogar) y ORDEN;
# una persona en un mes agrega ANIO y MES
llave         <- c("DIRECTORIO", "SECUENCIA_P", "ORDEN")
llave_mes     <- c(llave, "ANIO", "MES")

# Las 15 variables que usan las secciones 2 a 7 (las que guarda la sección 2)
variables_analisis <- c("ANIO", "MES", "DIRECTORIO", "SECUENCIA_P", "ORDEN", "FEX_C18",
                        "AREA", "DPTO", "PET", "OCI", "DSI", "P3271", "P6040", "P3042",
                        "INGLABO")


#========= 1. IMPORTACIÓN Y APILAMIENTO DE LOS MICRODATOS DE LA GEIH =========#

# Cada mes de la GEIH viene en varios módulos; se usan cuatro, que se unen por
# persona (llave) y luego se apilan los 56 meses (enero de 2022 a agosto de
# 2026). Los microdatos se descargan del catálogo de microdatos del DANE
# (GEIH, marco 2018) y quedan así, con el nombre de cada módulo tal como lo
# publica el DANE, en parquet o CSV (separado por ;):
#   data/raw/2022/enero/Características generales, seguridad social en salud y educación.parquet
#   data/raw/2022/enero/Fuerza de trabajo.parquet
#   data/raw/2022/enero/Ocupados.parquet
#   data/raw/2022/enero/No ocupados.parquet
#   ... hasta data/raw/2026/agosto/
# Verifica en cada mes que no haya personas duplicadas, que ninguna unión
# aumente las filas y que los módulos cuadren entre sí (la PET es la suma de
# ocupados y no ocupados, y la fuerza de trabajo la de ocupados y
# desocupados). Produce outputs/bases/geih_panel_2022_2026.parquet, con las
# 15 variables del análisis (se guarda en la sección 2).

meses_nombre <- c("enero", "febrero", "marzo", "abril", "mayo", "junio", "julio",
                  "agosto", "septiembre", "octubre", "noviembre", "diciembre")

# Variables que se conservan de cada módulo. Además de las del análisis, las
# que usa el algoritmo de informalidad del DANE (sección 2)
vars_caracteristicas <- c(llave, "PERIODO", "MES", "P3271", "P3042", "P6090",
                          "P6040", "P6160", "DPTO", "AREA", "CLASE", "FEX_C18",
                          "PER", "P6100", "P6110")
vars_fuerza      <- c(llave, "PET", "FT", "FFT", "P6240")
vars_ocupados    <- c(llave, "OCI", "RAMA2D_R4", "P6430", "INGLABO",
                      "OFICIO_C8", "P3045S1", "P3046", "P3069", "P6765",
                      "P3065", "P3066", "P3067", "P3067S1", "P3067S2",
                      "P6775", "P3068", "P6450", "P6920", "P6930", "P6940")
vars_no_ocupados <- c(llave, "DSI")

# Lee un módulo (parquet o CSV) con las columnas indicadas. Todo pasa a
# número, salvo las columnas de texto (códigos con ceros a la izquierda)
leer_modulo <- function(carpeta, nombre, vars, texto = character()) {
  opciones <- file.path(carpeta, paste0(nombre, c(".parquet", ".csv", ".CSV")))
  archivo  <- opciones[file.exists(opciones)][1]
  if (is.na(archivo)) stop("No existe el módulo: ", file.path(carpeta, nombre))

  if (grepl("\\.parquet$", archivo)) {
    if (ncol(read_parquet(archivo, as_data_frame = FALSE)) == 1) {
      # Un parquet convertido con el delimitador equivocado deja todo el módulo
      # en una sola columna separada por comas (pasó con enero de 2022): se
      # vuelve a separar. Algunas líneas vienen en latin1 y se pasan a UTF-8
      crudo  <- read_parquet(archivo)
      lineas <- c(names(crudo), crudo[[1]])
      malas  <- !validUTF8(lineas)
      lineas[malas] <- iconv(lineas[malas], from = "latin1", to = "UTF-8")
      datos <- read_csv(I(lineas), col_types = cols(.default = col_character()),
                        progress = FALSE)[vars]
    } else {
      datos <- read_parquet(archivo, col_select = all_of(vars))
    }
  } else {
    # Todo se lee como texto para no perder ceros a la izquierda
    datos <- read_delim(archivo, delim = ";", col_select = all_of(vars),
                        col_types = cols(.default = col_character()), progress = FALSE)
  }

  num <- setdiff(vars, texto)
  datos[num] <- lapply(datos[num], function(x) as.numeric(gsub(",", ".", x)))
  datos
}

# Etiquetas de la posición ocupacional y del nivel educativo (códigos del DANE)
etiquetas_P6430 <- c("Obrero o empleado de empresa particular", "Obrero o empleado del gobierno",
                     "Empleado doméstico", "Trabajador por cuenta propia", "Patrón o empleador",
                     "Trabajador familiar sin remuneración", "Jornalero o peón", "Otro")
etiquetas_P3042 <- c("Ninguno", "Preescolar", "Básica primaria (1o - 5o)",
                     "Básica secundaria (6o - 9o)", "Media académica (10o - 13o)",
                     "Media técnica (10o - 13o)", "Normalista (10o - 13o)",
                     "Técnica profesional", "Tecnológica", "Universitaria",
                     "Especialización", "Maestría", "Doctorado", "No sabe, no informa")

# Une los cuatro módulos de un mes y verifica la unión
unir_mes <- function(anio, mes) {
  carpeta <- here("data", "raw", anio, mes)

  caracteristicas <- leer_modulo(carpeta,
                                 "Características generales, seguridad social en salud y educación",
                                 vars_caracteristicas) |>
    mutate(ANIO  = as.numeric(substr(PERIODO, 1, 4)),     # PERIODO viene como 20240101
           P3271 = case_when(P3271 == 1 ~ "Hombre", P3271 == 2 ~ "Mujer"),
           P3042 = factor(P3042, levels = c(1:13, 99), labels = etiquetas_P3042),
           P6090 = case_when(P6090 == 1 ~ "Si", P6090 == 2 ~ "No",
                             P6090 == 9 ~ "No sabe, no informa"),
           P6160 = case_when(P6160 == 1 ~ "Si", P6160 == 2 ~ "No"),
           CLASE = case_when(CLASE == 1 ~ "Cabecera",
                             CLASE == 2 ~ "Centros poblados y rural disperso"))
  fuerza <- leer_modulo(carpeta, "Fuerza de trabajo", vars_fuerza) |>
    mutate(P6240 = case_when(P6240 == 1 ~ "Trabajando", P6240 == 2 ~ "Buscando trabajo",
                             P6240 == 3 ~ "Estudiando", P6240 == 4 ~ "Oficios del hogar",
                             P6240 == 5 ~ "Incapacitado permanente para trabajar",
                             P6240 == 6 ~ "Otra actividad"))
  no_ocupados <- leer_modulo(carpeta, "No ocupados", vars_no_ocupados) |>
    mutate(DSI = case_when(DSI == 1 ~ "Desocupado"))
  ocupados <- leer_modulo(carpeta, "Ocupados", vars_ocupados,
                          texto = c("OFICIO_C8", "RAMA2D_R4")) |>
    mutate(OCI   = case_when(OCI == 1 ~ "Ocupado"),
           P6430 = factor(P6430, levels = 1:8, labels = etiquetas_P6430))

  # Verificación 1: ninguna persona aparece dos veces en un módulo
  modulos <- list(caracteristicas = caracteristicas, fuerza = fuerza,
                  no_ocupados = no_ocupados, ocupados = ocupados)
  for (modulo in names(modulos)) {
    if (anyDuplicated(modulos[[modulo]][llave]) > 0) {
      stop("Personas duplicadas en el módulo ", modulo, " (", mes, " ", anio, ")")
    }
  }

  # Unión por persona: relación = "uno a uno" detiene R si se repite alguien
  mes_unido <- caracteristicas |>
    left_join(fuerza, by = llave, relationship = "one-to-one") |>
    left_join(no_ocupados, by = llave, relationship = "one-to-one") |>
    left_join(ocupados, by = llave, relationship = "one-to-one")

  # Verificación 2: la unión no aumenta las filas del módulo de características
  if (nrow(caracteristicas) != nrow(mes_unido)) {
    stop("Una unión aumentó el número de registros (", mes, " ", anio, ")")
  }
  # Verificación 3: PET = ocupados + no ocupados (15 años y más) y fuerza de
  # trabajo = ocupados + desocupados
  if (nrow(fuerza) != nrow(ocupados) + nrow(no_ocupados) ||
      any(mes_unido$P6040[mes_unido$PET %in% 1] < 15) ||
      sum(mes_unido$FT %in% 1) != sum(mes_unido$OCI %in% "Ocupado") +
                                  sum(mes_unido$DSI %in% "Desocupado")) {
    stop("La relación entre módulos no es la esperada (", mes, " ", anio, ")")
  }
  mes_unido
}

lista_meses <- list()
for (anio in 2022:2026) {
  for (mes in meses_nombre) {
    if (anio == 2026 && match(mes, meses_nombre) > 8) next   # último mes: agosto de 2026
    lista_meses[[paste(anio, mes)]] <- unir_mes(anio, mes)
  }
}
message("Verificaciones de los ", length(lista_meses), " meses: sin duplicados, ninguna ",
        "unión aumentó los registros y los módulos cuadran")
GEIH_completo <- bind_rows(lista_meses)                     # apilamiento vertical
rm(lista_meses)


#===== 2. INFORMALIDAD SEGÚN EL DANE Y VALIDACIÓN CONTRA LAS CIFRAS OFICIALES ====#

# La informalidad sigue la definición oficial del DANE (CIET 17 de la OIT):
# es una traducción a R, línea por línea, del código en Stata que publica el
# DANE. Un asalariado es formal si cotiza a salud y a pensión; un cuenta
# propia o patrón, según el registro mercantil, la contabilidad y el tamaño de
# la empresa; el gobierno y las ramas 84 y 99 son formales. En Stata un valor
# perdido es mayor que cualquier número, así que los NA de las variables del
# algoritmo pasan a Inf (variables s_*). EI = 1 formal, 0 informal y NA para
# quien no está ocupado.
# Produce:
#   - outputs/bases/geih_panel_2022_2026.parquet
#   - outputs/bases/geih_informalidad_2022_2026.parquet
#   - outputs/tablas/02_serie_nacional_mensual.csv
#   - outputs/tablas/02_validacion_dane.csv

informalidad_dane <- function(datos) {
  datos |>
    mutate(
      ocupado      = ifelse(OCI == "Ocupado", 1, 0),
      pos          = as.integer(P6430),                        # posición ocupacional
      OFICIO_C8_2D = as.numeric(substr(OFICIO_C8, 1, 2)),
      ANIOS        = ANIO - 1,
      # Valores perdidos a infinito, como en Stata
      s_OFICIO  = ifelse(is.na(OFICIO_C8_2D), Inf, OFICIO_C8_2D),
      s_P3045S1 = ifelse(is.na(P3045S1), Inf, as.numeric(P3045S1)),
      s_P3046   = ifelse(is.na(P3046), Inf, as.numeric(P3046)),
      s_P3069   = ifelse(is.na(P3069), Inf, as.numeric(P3069)),
      s_P6765   = ifelse(is.na(P6765), Inf, as.numeric(P6765)),
      s_P3065   = ifelse(is.na(P3065), Inf, as.numeric(P3065)),
      s_P3066   = ifelse(is.na(P3066), Inf, as.numeric(P3066)),
      s_P3067   = ifelse(is.na(P3067), Inf, as.numeric(P3067)),
      s_P3067S1 = ifelse(is.na(P3067S1), Inf, as.numeric(P3067S1)),
      s_P3067S2 = ifelse(is.na(P3067S2), Inf, as.numeric(P3067S2)),
      s_P6775   = ifelse(is.na(P6775), Inf, as.numeric(P6775)),
      s_P3068   = ifelse(is.na(P3068), Inf, as.numeric(P3068)),
      s_P6100   = ifelse(is.na(P6100), Inf, as.numeric(P6100)),
      s_P6110   = ifelse(is.na(P6110), Inf, as.numeric(P6110)),
      s_P6450   = ifelse(is.na(P6450), Inf, as.numeric(P6450)),
      s_P6920   = ifelse(is.na(P6920), Inf, as.numeric(P6920)),
      s_P6930   = ifelse(is.na(P6930), Inf, as.numeric(P6930)),
      s_P6940   = ifelse(is.na(P6940), Inf, as.numeric(P6940)),
      rama_84_99 = RAMA2D_R4 %in% c("84", "99"),
      ind        = pos %in% c(4, 5),                           # cuenta propia y patrón
      asal       = pos %in% c(1, 7),                           # asalariados particulares y jornaleros
      sin_neg    = s_P6765 %in% c(1, 2, 3, 4, 5, 6, 8),
      con_neg    = s_P6765 == 7) |>
    mutate(
      # Sector y formalidad de la unidad de producción (en el orden del DANE:
      # cada línea puede reescribir la anterior)
      FORMAL = NA_real_,
      FORMAL = ifelse(pos %in% 6, 0, FORMAL),
      FORMAL = ifelse(rama_84_99, 1, FORMAL),
      FORMAL = ifelse(pos %in% 8, 0, FORMAL),
      FORMAL = ifelse(pos %in% 2, 1, FORMAL),
      FORMAL = ifelse(asal & s_P3045S1 == 1, 1, FORMAL),
      FORMAL = ifelse(asal & s_P3045S1 %in% c(2, 9) & s_P3046 == 1, 1, FORMAL),
      FORMAL = ifelse(asal & s_P3045S1 %in% c(2, 9) & s_P3046 == 2, 0, FORMAL),
      FORMAL = ifelse(asal & s_P3045S1 %in% c(2, 9) & s_P3046 == 9 & s_P3069 >= 4, 1, FORMAL),
      FORMAL = ifelse(asal & s_P3045S1 %in% c(2, 9) & s_P3046 == 9 & s_P3069 <= 3, 0, FORMAL),
      FORMAL = ifelse(ind & sin_neg & s_P3065 == 1, 1, FORMAL),
      FORMAL = ifelse(ind & sin_neg & s_P3065 %in% c(2, 9) & s_P3066 == 1, 1, FORMAL),
      FORMAL = ifelse(ind & sin_neg & s_P3065 %in% c(2, 9) & s_P3066 == 2, 0, FORMAL),
      FORMAL = ifelse(pos %in% 5 & sin_neg & s_P3065 %in% c(2, 9) & s_P3066 == 9 & s_P3069 >= 4, 1, FORMAL),
      FORMAL = ifelse(pos %in% 5 & sin_neg & s_P3065 %in% c(2, 9) & s_P3066 == 9 & s_P3069 <= 3, 0, FORMAL),
      FORMAL = ifelse(pos %in% 4 & sin_neg & s_P3065 %in% c(2, 9) & s_P3066 == 9 & s_OFICIO >= 0 & s_OFICIO <= 20, 1, FORMAL),
      FORMAL = ifelse(pos %in% 4 & sin_neg & s_P3065 %in% c(2, 9) & s_P3066 == 9 & s_OFICIO >= 21, 0, FORMAL),
      FORMAL = ifelse(ind & con_neg & s_P3067 == 1 & s_P3067S1 == 1 & s_P3067S2 >= ANIOS, 1, FORMAL),
      FORMAL = ifelse(ind & con_neg & s_P3067 == 1 & s_P3067S1 == 1 & s_P3067S2 < ANIOS, 0, FORMAL),
      FORMAL = ifelse(ind & con_neg & s_P3067 == 1 & s_P3067S1 == 2 & s_P6775 == 1, 1, FORMAL),
      FORMAL = ifelse(ind & con_neg & s_P3067 == 1 & s_P3067S1 == 2 & s_P6775 == 3 & s_OFICIO >= 0 & s_OFICIO <= 20, 1, FORMAL),
      FORMAL = ifelse(ind & con_neg & s_P3067 == 1 & s_P3067S1 == 2 & s_P6775 == 3 & s_OFICIO >= 21, 0, FORMAL),
      FORMAL = ifelse(ind & con_neg & s_P3067 == 1 & s_P3067S1 == 2 & s_P6775 == 2, 0, FORMAL),
      FORMAL = ifelse(pos %in% 4 & con_neg & s_P3067 == 1 & s_P3067S1 == 2 & s_P6775 == 9 & s_OFICIO >= 0 & s_OFICIO <= 20, 1, FORMAL),
      FORMAL = ifelse(pos %in% 4 & con_neg & s_P3067 == 1 & s_P3067S1 == 2 & s_P6775 == 9 & s_OFICIO >= 21, 0, FORMAL),
      FORMAL = ifelse(pos %in% 5 & con_neg & s_P3067 == 1 & s_P3067S1 == 2 & s_P6775 == 9 & s_P3069 >= 4, 1, FORMAL),
      FORMAL = ifelse(pos %in% 5 & con_neg & s_P3067 == 1 & s_P3067S1 == 2 & s_P6775 == 9 & s_P3069 <= 3, 0, FORMAL),
      FORMAL = ifelse(ind & con_neg & s_P3067 == 2 & s_P6775 == 1 & s_P3068 == 1, 1, FORMAL),
      FORMAL = ifelse(ind & con_neg & s_P3067 == 2 & s_P6775 == 1 & s_P3068 == 2, 0, FORMAL),
      FORMAL = ifelse(ind & con_neg & s_P3067 == 2 & s_P6775 == 3 & s_OFICIO >= 0 & s_OFICIO <= 20, 1, FORMAL),
      FORMAL = ifelse(ind & con_neg & s_P3067 == 2 & s_P6775 == 3 & s_OFICIO >= 21, 0, FORMAL),
      FORMAL = ifelse(ind & con_neg & s_P3067 == 2 & s_P6775 == 1 & s_P3068 %in% c(9, 3), 0, FORMAL),
      FORMAL = ifelse(ind & con_neg & s_P3067 == 2 & s_P6775 == 2, 0, FORMAL),
      FORMAL = ifelse(pos %in% 5 & con_neg & s_P3067 == 2 & s_P6775 == 9 & s_P3069 >= 4, 1, FORMAL),
      FORMAL = ifelse(pos %in% 5 & con_neg & s_P3067 == 2 & s_P6775 == 9 & s_P3069 <= 3, 0, FORMAL),
      FORMAL = ifelse(pos %in% 4 & con_neg & s_P3067 == 2 & s_P6775 == 9 & s_OFICIO >= 0 & s_OFICIO <= 20, 1, FORMAL),
      FORMAL = ifelse(pos %in% 4 & con_neg & s_P3067 == 2 & s_P6775 == 9 & s_OFICIO >= 21, 0, FORMAL),
      # Afiliación a salud y cotización a pensión de los asalariados
      SALUD = 0,
      SALUD = ifelse(pos %in% c(1, 3, 7) & s_P6100 %in% c(1, 2) & s_P6110 %in% c(1, 2, 4), 1, SALUD),
      SALUD = ifelse(pos %in% c(1, 3, 7) & s_P6100 == 9 & s_P6450 == 2, 1, SALUD),
      SALUD = ifelse(pos %in% c(1, 3, 7) & s_P6110 == 9 & s_P6450 == 2, 1, SALUD),
      PENSION = 0,
      PENSION = ifelse(pos %in% c(1, 3, 7) & s_P6920 == 3, 1, PENSION),
      PENSION = ifelse(pos %in% c(1, 3, 7) & s_P6920 == 1 & s_P6930 %in% c(1, 2, 3) &
                         s_P6940 %in% c(1, 3), 1, PENSION),
      # Empleo informal: gobierno formal; cuenta propia y patrones según su
      # unidad; asalariados con salud y pensión; ramas 84 y 99 formales
      EI = 0,
      EI = ifelse(pos %in% 2, 1, EI),
      EI = ifelse(ind, FORMAL, EI),
      EI = ifelse(pos %in% c(1, 2, 3, 7) & SALUD == 1 & PENSION == 1, 1, EI),
      EI = ifelse(pos %in% c(1, 2, 3, 4, 5, 7) & rama_84_99, 1, EI),
      EI = ifelse(ocupado == 1, EI, NA_real_)) |>
    select(all_of(llave_mes), EI)
}

# 2a. Informalidad según el DANE y bases del análisis
EI   <- informalidad_dane(GEIH_completo)
GEIH <- select(GEIH_completo, all_of(variables_analisis))
rm(GEIH_completo)
write_parquet(GEIH, here("entregables", "outputs", "bases", "geih_panel_2022_2026.parquet"))
write_parquet(EI, here("entregables", "outputs", "bases", "geih_informalidad_2022_2026.parquet"))

# 2b. Validación: tasas nacionales (todo el país, con FEX_C18) frente a las
# cifras que publica el DANE. Las anuales usan los totales de los 12 meses
nacional <- GEIH |>
  select(all_of(llave_mes), FEX_C18, PET, OCI, DSI) |>
  left_join(EI, by = llave_mes, relationship = "one-to-one") |>
  mutate(pet        = PET %in% 1,
         ocupado    = OCI %in% "Ocupado",
         desocupado = DSI %in% "Desocupado")

tasas <- function(datos) {
  summarise(datos,
            tgp               = 100 * sum(FEX_C18[ocupado | desocupado]) / sum(FEX_C18[pet]),
            tasa_ocupacion    = 100 * sum(FEX_C18[ocupado]) / sum(FEX_C18[pet]),
            tasa_desocupacion = 100 * sum(FEX_C18[desocupado]) /
                                  sum(FEX_C18[ocupado | desocupado]),
            tasa_informalidad = 100 * sum(FEX_C18[ocupado & EI %in% 0]) / sum(FEX_C18[ocupado]),
            .groups = "drop")
}
mensual <- nacional |> group_by(ANIO, MES) |> tasas()
anual   <- nacional |> filter(ANIO <= 2025) |> group_by(ANIO) |> tasas() |>
  mutate(MES = NA_real_)
guardar_tabla(mensual, "02_serie_nacional_mensual.csv")

# Cifras publicadas por el DANE: boletines de la GEIH (promedios anuales y
# agosto de 2026) y de informalidad (julio, agosto y noviembre de 2025)
oficiales <- tibble::tribble(
  ~indicador,          ~ANIO, ~MES, ~dane,
  "tasa_desocupacion",  2022,   NA,  11.2,
  "tasa_desocupacion",  2023,   NA,  10.2,
  "tasa_desocupacion",  2024,   NA,  10.2,
  "tasa_desocupacion",  2025,   NA,   8.9,
  "tasa_ocupacion",     2025,   NA,  58.6,
  "tgp",                2025,   NA,  64.3,
  "tasa_informalidad",  2025,    7,  54.8,
  "tasa_informalidad",  2025,    8,  55.7,
  "tasa_informalidad",  2025,   11,  55.4,
  "tasa_desocupacion",  2026,    8,   9.4,
  "tasa_ocupacion",     2026,    8,  57.4,
  "tgp",                2026,    8,  63.3)

validacion <- bind_rows(anual, mensual) |>
  pivot_longer(c(tgp, tasa_ocupacion, tasa_desocupacion, tasa_informalidad),
               names_to = "indicador", values_to = "geih") |>
  inner_join(oficiales, by = c("indicador", "ANIO", "MES")) |>
  mutate(diferencia = round(geih, 1) - dane) |>
  arrange(indicador, ANIO, MES)
print(as.data.frame(validacion))
message("Diferencia máxima con el DANE (redondeando a un decimal): ",
        max(abs(validacion$diferencia)), " puntos")
guardar_tabla(validacion, "02_validacion_dane.csv")
rm(nacional)

# Ponderación: toda estimación usa el factor de expansión FEX_C18. El análisis
# empieza en enero de 2023 porque en 2022 ocho áreas no traen la variable AREA
filas_panel <- nrow(GEIH)            # para el flujo de los datos (sección 6)

personas <- GEIH |>
  filter(ANIO >= 2023) |>
  left_join(filter(EI, ANIO >= 2023), by = llave_mes, relationship = "one-to-one")
rm(GEIH, EI)
message("Personas desde enero de 2023: ", format(nrow(personas), big.mark = "."))


#============== 3. ALZA NOMINAL Y REAL DEL SALARIO MÍNIMO ====================#

# Cuánto subió el mínimo cada enero en pesos corrientes (alza nominal) y una
# vez descontada la inflación (alza real), con el IPC total nacional del DANE
# (base diciembre de 2018 = 100). Hay dos formas de descontar la inflación,
# porque el mínimo es fijo desde el 1 de enero y los precios siguen subiendo:
#   - Principal: inflación del año anterior (diciembre a diciembre), la que ya
#     se conocía cuando se fijó el mínimo.
#   - Alternativa: inflación entre el promedio de enero-agosto del año y el del
#     año anterior, que es la ventana de comparación de la GEIH.
# Produce outputs/tablas/alza_minimo_nominal_real.csv (tabla 1 del documento)


# La fila 9 del anexo trae "Mes" y los años; las 12 filas siguientes son los
# meses de enero a diciembre. Las filas posteriores son notas
ipc <- read_excel(here("data", "externos", "anex-IPC-Indices-sep2026.xlsx"),
                  skip = 8, n_max = 12) |>
  mutate(mes = row_number()) |>
  select(-1) |>
  pivot_longer(-mes, names_to = "anio", values_to = "ipc") |>
  mutate(anio = suppressWarnings(as.integer(anio))) |>
  filter(!is.na(anio), !is.na(ipc))

indice <- function(anio, mes) ipc$ipc[ipc$anio == anio & ipc$mes == mes]
promedio_ene_ago <- function(anio) mean(ipc$ipc[ipc$anio == anio & ipc$mes <= 8])

tabla_alza <- tibble(anio = 2023:2026) |>
  rowwise() |>
  mutate(
    salario_minimo   = smmlv[[as.character(anio)]],
    decreto          = decretos[[as.character(anio)]],
    # Alza nominal: de los niveles del decreto (en 2025 el Gobierno anunció
    # 9,54 %, pero 1.300.000 -> 1.423.500 da 9,50 %)
    alza_nominal     = 100 * (salario_minimo / smmlv[[as.character(anio - 1)]] - 1),
    inflacion_previa = 100 * (indice(anio - 1, 12) / indice(anio - 2, 12) - 1),
    alza_real        = 100 * ((1 + alza_nominal / 100) / (1 + inflacion_previa / 100) - 1),
    inflacion_ene_ago = 100 * (promedio_ene_ago(anio) / promedio_ene_ago(anio - 1) - 1),
    alza_real_ene_ago = 100 * ((1 + alza_nominal / 100) / (1 + inflacion_ene_ago / 100) - 1)
  ) |>
  ungroup()

# Acumulado 2023-2025 (los tres años anteriores al alza de 2026)
previos  <- tabla_alza |> filter(anio <= 2025)
acumular <- function(x) 100 * (prod(1 + x / 100) - 1)
acumulado <- tibble(
  anio              = "2023-2025 (acumulado)",
  salario_minimo    = smmlv[["2025"]],
  decreto           = NA_character_,
  alza_nominal      = acumular(previos$alza_nominal),
  inflacion_previa  = acumular(previos$inflacion_previa),
  alza_real         = acumular(previos$alza_real),
  inflacion_ene_ago = acumular(previos$inflacion_ene_ago),
  alza_real_ene_ago = acumular(previos$alza_real_ene_ago))

alza <- bind_rows(tabla_alza |> mutate(anio = as.character(anio)), acumulado) |>
  transmute(anio, salario_minimo, decreto,
            alza_nominal_pct              = round(alza_nominal, 2),
            inflacion_anio_previo_dic_pct = round(inflacion_previa, 2),
            alza_real_pct                 = round(alza_real, 2),
            inflacion_prom_ene_ago_pct    = round(inflacion_ene_ago, 2),
            alza_real_prom_ene_ago_pct    = round(alza_real_ene_ago, 2))
print(as.data.frame(alza))
guardar_tabla(alza, "alza_minimo_nominal_real.csv", na = "")


#===================== 4. ESTADÍSTICAS DESCRIPTIVAS ==========================#

# Tabla de ocupados, informalidad y peso del mínimo (nacional y 32 áreas,
# enero-agosto de 2025 y 2026), serie mensual de la tasa de informalidad e
# histograma del ingreso en múltiplos del mínimo. Las 32 áreas (AREA no es NA)
# son la muestra del análisis; el total nacional incluye además el resto de
# cada departamento. Produce:
#   - outputs/tablas/07_descriptivas_nacional_32_areas.csv
#   - outputs/tablas/07_serie_informalidad_mensual.csv
#   - outputs/figuras/07_tasa_informalidad_nacional_32_areas.png (figura 1)
#   - outputs/figuras/07_histograma_ingreso_minimos.png (figura 4, anexo)


# Ocupados (OCI es NA para quien no está ocupado). Los NA del ingreso laboral
# (INGLABO) no se imputan ni se cuentan como 0: las cifras de ingreso usan
# solo a los ocupados con ingreso positivo
ocupados <- personas |>
  filter(OCI %in% "Ocupado") |>
  mutate(fecha       = as.Date(paste(ANIO, MES, 1, sep = "-")),
         informal    = EI == 0,
         en_areas    = !is.na(AREA),
         con_ingreso = !is.na(INGLABO) & INGLABO > 0,
         n_minimos   = INGLABO / smmlv[as.character(ANIO)])

# Cada ocupado cuenta en el total nacional y, si tiene AREA, también en las 32 áreas
por_ambito <- bind_rows(
  ocupados |> mutate(ambito = "Nacional"),
  ocupados |> filter(en_areas) |> mutate(ambito = "32 áreas"))

# Ocupados en millones (promedio mensual: la suma de factores se divide por
# los 8 meses), tasa de informalidad y peso del mínimo en la distribución.
# "En el mínimo" usa una banda de +-5 % alrededor del mínimo del año porque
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
guardar_tabla(descriptivas, "07_descriptivas_nacional_32_areas.csv")

# Figura 1: tasa de informalidad mensual, nacional y 32 áreas
serie <- por_ambito |>
  group_by(ambito, fecha) |>
  summarise(tasa_informalidad = 100 * weighted.mean(informal, FEX_C18), .groups = "drop")
guardar_tabla(serie, "07_serie_informalidad_mensual.csv")

# Alza del mínimo de cada enero, escrita sobre la línea vertical
anios_alza <- as.character(2023:2026)
alzas <- tibble(fecha = as.Date(paste0(anios_alza, "-01-01")),
                alza  = unname(smmlv[anios_alza] / smmlv[as.character(2022:2025)] - 1)) |>
  mutate(etiqueta = paste0("+", number(100 * alza, accuracy = 0.1, decimal.mark = ","), " %"),
         tipo_linea = if_else(fecha == as.Date("2026-01-01"), "dashed", "dotted"))

g1 <- ggplot(serie, aes(x = fecha, y = tasa_informalidad, color = ambito)) +
  geom_vline(data = alzas, aes(xintercept = fecha, linetype = tipo_linea), color = "grey50") +
  geom_text(data = alzas, aes(x = fecha, y = Inf, label = etiqueta), inherit.aes = FALSE,
            vjust = 1.3, hjust = -0.1, size = 2.8, color = "grey30") +
  geom_line(linewidth = 0.8) +
  geom_point(size = 0.9) +
  # Un panel por ámbito con su propio eje: los niveles difieren en 13 puntos
  # y con un eje común la variación de cada serie se aplana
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
guardar_figura(g1, "07_tasa_informalidad_nacional_32_areas.png")

# Histograma del ingreso en múltiplos del mínimo, 32 áreas. Se marcan el
# mínimo y los $2.000.000 (mínimo más auxilio de transporte en 2026)
histo <- ocupados |>
  filter(en_areas, ANIO %in% c(2025, 2026), MES %in% meses_comparables,
         con_ingreso, n_minimos <= 3) |>
  mutate(anio = factor(ANIO))

marcas <- tibble(anio = factor(c(2025, 2026, 2026)),
                 x = c(1, 1, 2000000 / minimo_2026),
                 etiqueta = c("1 mínimo ($1.423.500)", "1 mínimo ($1.750.905)",
                              "$2.000.000 (mínimo + auxilio)"),
                 hjust = c(1.05, 1.05, -0.05))

g2 <- ggplot(histo, aes(x = n_minimos, weight = FEX_C18, fill = anio)) +
  # density * width es la proporción de cada barra dentro de su panel (cada
  # año suma 100 %); count / sum(count) dividiría por el total de los dos años
  geom_histogram(aes(y = after_stat(100 * density * width)), binwidth = 0.05,
                 center = 0, show.legend = FALSE) +
  geom_vline(data = marcas, aes(xintercept = x), linetype = "dashed", color = "grey30") +
  geom_text(data = marcas, aes(x = x, y = Inf, label = etiqueta, hjust = hjust),
            inherit.aes = FALSE, vjust = 1.5, size = 2.7, color = "grey20") +
  facet_wrap(~ anio, ncol = 1) +
  scale_fill_manual(values = c("2025" = "#1f77b4", "2026" = "#d62728")) +
  scale_x_continuous(breaks = seq(0, 3, 0.5), labels = number_format(accuracy = 0.1, decimal.mark = ",")) +
  scale_y_continuous(labels = function(x) paste0(number(x, accuracy = 0.1, decimal.mark = ","), " %"),
                     expand = expansion(mult = c(0, 0.15))) +
  labs(x = "Ingreso laboral mensual (múltiplos del salario mínimo de cada año)",
       y = "Ocupados (%)",
       caption = paste0(fuente, " Ocupados de las 32 áreas con ingreso laboral positivo,\n",
                        "enero-agosto, hasta 3 mínimos. Barras de 0,05 mínimos; cada panel suma 100 %.")) +
  tema +
  theme(strip.text = element_text(face = "bold", hjust = 0))
guardar_figura(g2, "07_histograma_ingreso_minimos.png")
rm(ocupados, por_ambito, histo)


#========= 5. INTENSIDAD DEL TRATAMIENTO POR ÁREA (2025) Y MAPAS =============#

# Dos medidas de cuánto pesaba el mínimo en cada área antes del alza (todo 2025),
# entre los ocupados con ingreso laboral positivo y ponderadas con FEX_C18:
#   - Fracción afectada (principal): proporción de ocupados con
#     $1.423.500 <= INGLABO < $1.750.905, los que el alza obliga a subir el pago.
#   - Índice de Kaitz (alternativa): mínimo de 2025 / mediana de INGLABO.
# Guarda también la informalidad y los ocupados de 2025 por área. Produce:
#   - outputs/tablas/08_intensidad_por_area.csv
#   - outputs/tablas/08_ingreso_minimo_2025.csv (cifras del texto)
#   - outputs/figuras/08_mapa_fraccion_afectada.png (figura 2)
#   - outputs/figuras/08_mapa_kaitz.png (figura 5, anexo)

# Geometrías de los mapas: cada área se pinta sobre el departamento de su
# capital (AREA coincide con el código DANE del departamento). Cundinamarca
# no tiene área propia (Bogotá es el código 11) y queda en gris. San Andrés,
# a 700 km de la costa, va en un recuadro arriba a la izquierda
shape <- st_read(here("data", "raw", "shapefiles", "MGN_DPTO_POLITICO.shp"), quiet = TRUE) |>
  mutate(AREA = as.integer(DPTO_CCDGO)) |>
  select(AREA)

geo_continente <- shape |>
  filter(AREA != 88) |>
  st_transform(3116) |>                                       # MAGNA-SIRGAS / Bogotá (metros)
  st_simplify(dTolerance = 1000, preserveTopology = TRUE)     # aligera los bordes

# Solo la isla de San Andrés (el área es la ciudad); Providencia queda 80 km
# al norte y haría la isla demasiado pequeña en el recuadro. Sin simplificar
sf_use_s2(FALSE)                                              # recorte en grados
geo_isla <- shape |>
  filter(AREA == 88) |>
  st_transform(4326) |>
  st_crop(c(xmin = -81.76, ymin = 12.46, xmax = -81.66, ymax = 12.63)) |>
  st_transform(3116)
sf_use_s2(TRUE)
rm(shape)

# Ubicación del recuadro: esquina superior izquierda del mapa (mar Caribe)
caja <- st_bbox(geo_continente)
ancho_caja <- 0.15 * (caja[["xmax"]] - caja[["xmin"]])
alto_caja  <- 0.24 * (caja[["ymax"]] - caja[["ymin"]])

tema_mapa <- theme_void(base_size = 9) +
  theme(plot.caption = element_text(hjust = 0, color = "grey40", size = 7),
        legend.position = "right",
        legend.title = element_text(size = 8))

# Mapa coroplético con el valor de cada área.
#   datos:   una fila por área, con AREA, area (nombre) y la variable
#   cortes:  límites de las clases; si es NULL, cortes naturales de Jenks
#   paleta:  paleta de ColorBrewer; invertir = TRUE la usa al revés
mapa_areas <- function(datos, variable, titulo_leyenda, formato, nota, fuente,
                       cortes = NULL, paleta = "YlOrRd", invertir = FALSE) {
  valores <- datos[[variable]]
  if (is.null(cortes)) cortes <- unique(getJenksBreaks(valores, k = 6))   # hasta 5 clases
  etiquetas_clase <- paste(formato(head(cortes, -1)), "a", formato(cortes[-1]))
  escala <- function(guia) {
    scale_fill_brewer(palette = paleta, direction = if (invertir) -1 else 1,
                      drop = FALSE, guide = guia)
  }

  clasificar <- function(geometria) {
    geometria |>
      left_join(datos, by = "AREA") |>
      mutate(clase = cut(.data[[variable]], breaks = cortes, labels = etiquetas_clase,
                         include.lowest = TRUE),
             etiqueta = if_else(is.na(.data[[variable]]), NA_character_,
                                paste0(area, "\n", formato(.data[[variable]]))))
  }
  continente <- clasificar(geo_continente)
  isla       <- clasificar(geo_isla)

  # Recuadro de San Andrés con la misma escala de colores
  recuadro <- ggplot(isla) +
    geom_sf(aes(fill = clase), color = "grey30", linewidth = 0.2) +
    escala("none") +
    labs(title = isla$etiqueta) +
    theme_void(base_size = 6) +
    theme(plot.title = element_text(hjust = 0.5, size = 5.5, lineheight = 0.85),
          plot.background = element_rect(fill = "white", color = "grey50", linewidth = 0.3),
          plot.margin = margin(2, 2, 2, 2))

  ggplot(continente) +
    geom_sf(fill = "grey85", color = "white", linewidth = 0.2) +        # base: Cundinamarca en gris
    geom_sf(data = filter(continente, !is.na(clase)), aes(fill = clase), show.legend = TRUE,
            color = "white", linewidth = 0.2) +
    geom_text_repel(aes(geometry = geometry, label = etiqueta), stat = "sf_coordinates",
                    size = 1.9, lineheight = 0.85, min.segment.length = 0,
                    segment.size = 0.2, segment.color = "grey40", max.overlaps = Inf,
                    seed = 2026, na.rm = TRUE) +
    annotation_custom(ggplotGrob(recuadro),
                      xmin = caja[["xmin"]], xmax = caja[["xmin"]] + ancho_caja,
                      ymin = caja[["ymax"]] - alto_caja, ymax = caja[["ymax"]]) +
    escala("legend") +
    labs(fill = titulo_leyenda, caption = paste0(fuente, "\n", nota)) +
    tema_mapa
}

guardar_mapa <- function(grafico, nombre) guardar_figura(grafico, nombre, ancho = 13, alto = 12)


ocupados_2025 <- personas |>
  filter(ANIO == 2025, !is.na(AREA), OCI %in% "Ocupado") |>
  mutate(informal    = EI == 0,
         con_ingreso = !is.na(INGLABO) & INGLABO > 0,
         afectado    = INGLABO >= minimo_2025 & INGLABO < minimo_2026)

intensidad <- ocupados_2025 |>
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
cat("Correlación fracción afectada - Kaitz:",
    round(cor(intensidad$fraccion_afectada, intensidad$kaitz), 2), "\n")
guardar_tabla(intensidad, "08_intensidad_por_area.csv")

# Cómo se reporta el mínimo en las 32 áreas en 2025 (texto de la sección de
# datos): quien gana el mínimo lo reporta sin el auxilio de transporte
# ($200.000 en 2025, Decreto 1573 de 2024), así que los umbrales de la
# fracción afectada y el Kaitz usan el mínimo solo
con_ingreso_2025 <- filter(ocupados_2025, con_ingreso)
ingreso_minimo <- tibble(
  pct_exactamente_minimo = 100 * weighted.mean(con_ingreso_2025$INGLABO == minimo_2025,
                                               con_ingreso_2025$FEX_C18),
  pct_minimo_mas_auxilio = 100 * weighted.mean(con_ingreso_2025$INGLABO == minimo_2025 + 200000,
                                               con_ingreso_2025$FEX_C18),
  ingreso_mas_frecuente  = con_ingreso_2025 |> count(INGLABO, wt = FEX_C18) |>
                             slice_max(n, n = 1, with_ties = FALSE) |> pull(INGLABO))
print(ingreso_minimo)
guardar_tabla(ingreso_minimo, "08_ingreso_minimo_2025.csv")

formato_pct   <- function(x) paste0(formatC(x, format = "f", digits = 1, decimal.mark = ","), " %")
formato_kaitz <- function(x) formatC(x, format = "f", digits = 2, decimal.mark = ",")
nota <- paste0("Ocupados con ingreso positivo, todo 2025. Cortes naturales de Jenks.\n",
               "Cundinamarca (gris) no tiene área propia. San Andrés, en el recuadro.")

guardar_mapa(mapa_areas(intensidad, "fraccion_afectada", "Fracción\nafectada", formato_pct,
                        nota, fuente_mapa),
             "08_mapa_fraccion_afectada.png")
guardar_mapa(mapa_areas(intensidad, "kaitz", "Índice de\nKaitz", formato_kaitz, nota,
                        fuente_mapa),
             "08_mapa_kaitz.png")
rm(ocupados_2025, con_ingreso_2025)


#===================== 6. PANEL DE ÁREA Y MES ================================#

# Pasa los microdatos de personas a un panel de área y mes (32 áreas x 44
# meses, enero de 2023 a agosto de 2026), la base de los modelos. Para cada
# área y mes suma, con FEX_C18, la población, la población en edad de trabajar
# (PET), los formales, los informales y los desocupados. Con eso calcula las
# tres medidas del resultado:
#   1. Tasa de informalidad: I / (I + F)
#   2. Logaritmos: ln(I / F), ln(F), ln(I)
#   3. Tasas sobre la PET: F / PET, I / PET y (F + I) / PET
# Calcula también los controles (características de la PET de 2025 por área),
# la población por área, el flujo de los datos y lo mismo por departamento
# (robustez). Produce:
#   - outputs/tablas/09_panel_area_mes.csv
#   - outputs/tablas/09_controles_pet_2025.csv
#   - outputs/tablas/09_resumen_variables_modelo.csv (tabla 5, anexo)
#   - outputs/tablas/09_poblacion_por_area_2025.csv (tabla 6, anexo)
#   - outputs/tablas/09_flujo_datos.csv
#   - outputs/tablas/09_panel_departamento_mes.csv
#   - outputs/tablas/09_departamentos_2025.csv


# Educación (P3042) agrupada para los controles, para no usar seis controles
# con 32 áreas. La referencia es "básica o menos" (ninguno, preescolar,
# primaria y secundaria). "No sabe" queda por fuera
educ_media    <- c("Media académica (10o - 13o)", "Media técnica (10o - 13o)",
                   "Normalista (10o - 13o)")
educ_superior <- c("Técnica profesional", "Tecnológica", "Universitaria",
                   "Especialización", "Maestría", "Doctorado")

personas_panel <- personas |>
  mutate(pet         = PET %in% 1,                 # PET es NA para menores de 15 años
         ocupado     = OCI %in% "Ocupado",
         desocupado  = DSI %in% "Desocupado",
         formal      = ocupado & EI %in% 1,
         informal    = ocupado & EI %in% 0,
         con_ingreso = ocupado & !is.na(INGLABO) & INGLABO > 0,
         afectado    = con_ingreso & INGLABO >= minimo_2025 & INGLABO < minimo_2026)

# Todo ocupado debe ser formal o informal; si no, las tasas no cuadran
sin_ei <- sum(personas_panel$ocupado & !(personas_panel$formal | personas_panel$informal))
cat("Ocupados sin clasificación de informalidad:", sin_ei, "\n")
stopifnot(sin_ei == 0)

# Suma ponderada por unidad (área o departamento) y mes. Cada mes de la GEIH
# expande a la población del mes, así que la suma de FEX_C18 de un mes es el
# total de ese mes (no se divide por nada)
agregar <- function(datos, unidad) {
  datos |>
    group_by(across(all_of(unidad)), ANIO, MES) |>
    summarise(
      poblacion    = sum(FEX_C18),
      pet          = sum(FEX_C18[pet]),
      ocupados     = sum(FEX_C18[ocupado]),
      formales     = sum(FEX_C18[formal]),
      informales   = sum(FEX_C18[informal]),
      desocupados  = sum(FEX_C18[desocupado]),
      n_personas   = n(),
      n_ocupados   = sum(ocupado),
      n_informales = sum(informal),
      .groups = "drop") |>
    mutate(
      fecha             = as.Date(paste(ANIO, MES, 1, sep = "-")),
      post              = as.integer(ANIO >= 2026),
      tasa_informalidad = 100 * informales / (informales + formales),     # medida 1
      ln_i_f            = log(informales / formales),                     # medida 2
      ln_formales       = log(formales),
      ln_informales     = log(informales),
      tasa_formal_pet   = 100 * formales / pet,                           # medida 3
      tasa_informal_pet = 100 * informales / pet,
      tasa_ocupacion    = 100 * (formales + informales) / pet)
}

# Intensidad y controles de 2025 por unidad. La fracción afectada y el Kaitz
# repiten la definición de la sección 5; los controles se calculan sobre la PET
caracteristicas_2025 <- function(datos, unidad) {
  datos |>
    filter(ANIO == 2025) |>
    group_by(across(all_of(unidad))) |>
    summarise(
      fraccion_afectada = 100 * sum(FEX_C18[afectado]) / sum(FEX_C18[con_ingreso]),
      kaitz             = minimo_2025 / mediana_p(INGLABO[con_ingreso], FEX_C18[con_ingreso]),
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

# 32 áreas
areas <- filter(personas_panel, !is.na(AREA))
panel_area <- agregar(areas, "AREA")
stopifnot(nrow(panel_area) == 32 * 44,                     # 32 áreas x 44 meses
          all(panel_area$formales > 0, panel_area$informales > 0))
caract_area <- caracteristicas_2025(areas, "AREA")

# La sección 5 calcula la intensidad con la misma definición: deben coincidir
intensidad <- leer_tabla("08_intensidad_por_area.csv")
control <- inner_join(caract_area, intensidad, by = "AREA", suffix = c("", "_08"))
stopifnot(nrow(control) == 32,
          max(abs(control$fraccion_afectada - control$fraccion_afectada_08)) < 1e-8)

guardar_tabla(panel_area, "09_panel_area_mes.csv")
guardar_tabla(caract_area |>
                select(AREA, fraccion_afectada, kaitz, informalidad_2025, edad_media_pet,
                       prop_hombres_pet, prop_media_pet, prop_superior_pet, ocupados_2025),
              "09_controles_pet_2025.csv")

# Resumen de las variables del modelo (tabla 5, anexo): cada área cuenta una
# vez; las tasas mensuales usan las 1.408 celdas de área y mes
resumir <- function(x, variable, decimales = 1) {
  q <- quantile(x, c(0, 0.25, 0.5, 0.75, 1))
  tibble(variable, decimales, media = mean(x), desviacion = sd(x), minimo = q[[1]],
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
guardar_tabla(resumen_modelo, "09_resumen_variables_modelo.csv")

# Población por área: promedios mensuales de 2025
poblacion_area <- caract_area |>
  left_join(select(intensidad, AREA, area), by = "AREA") |>
  transmute(AREA, area, poblacion_2025, pet_2025, ocupados_2025, formales_2025,
            informales_2025, informalidad_2025, encuestados_2025,
            ocupados_encuestados_2025) |>
  arrange(desc(poblacion_2025))
guardar_tabla(poblacion_area, "09_poblacion_por_area_2025.csv")

# Flujo de los datos: registros en cada paso
flujo <- tibble(
  paso = c("Panel de personas, enero de 2022 a agosto de 2026",
           "Desde enero de 2023",
           "En las 32 áreas (AREA no es NA)",
           "Ocupados en las 32 áreas",
           "Celdas de área y mes del panel"),
  filas = c(filas_panel, nrow(personas_panel), nrow(areas), sum(areas$ocupado),
            nrow(panel_area)))
print(flujo)
guardar_tabla(flujo, "09_flujo_datos.csv")

# Departamentos (robustez): incluye cabeceras, centros poblados y zona rural,
# así que cubre todo el país y no solo las capitales
guardar_tabla(agregar(personas_panel, "DPTO"), "09_panel_departamento_mes.csv")
guardar_tabla(caracteristicas_2025(personas_panel, "DPTO"), "09_departamentos_2025.csv")
rm(personas_panel, areas)


#============= 7. DIFERENCIAS EN DIFERENCIAS CON INTENSIDAD CONTINUA =========#

# Modelo, con el panel de área y mes de la sección 6:
#   Y_ct = a_c + g_t + b * (FA_c x Post_t) + (Z_c,2025 x Post_t)'d + e_ct
# FA_c es la fracción afectada de 2025, Post_t = 1 desde enero de 2026 y Z_c,2025
# son los controles de la PET de 2025. Efectos fijos de área y de año-mes,
# ponderado por los ocupados del área en 2025 y errores agrupados por área. El
# efecto se reporta para una diferencia de un rango intercuartil de la
# intensidad: lo que cambió de más un área del percentil 75 frente a una del
# percentil 25. Produce:
#   - outputs/tablas/10_resultados_principales.csv (tabla 2)
#   - outputs/tablas/10_robustez.csv (tabla 7, anexo; incluye las alternativas
#     de la tabla 8: Kaitz con la media y panel trimestral)
#   - outputs/tablas/10_kaitz_media.csv (comparación de los dos Kaitz, tabla 8)
#   - outputs/tablas/10_estudio_eventos.csv y 10_cambio_por_area.csv
#   - outputs/modelos/10_modelos_principales.rds
#   - outputs/figuras/10_estudio_eventos_trimestral.png (figura 3)
#   - Para el anexo: 10_tendencias_fa_alta_baja.png (figura 6),
#     10_estudio_eventos_mensual.png (figura 7), 10_contribuciones.png
#     (figura 8), 10_dispersion_fa_cambio.png (figura 9) y
#     10_mapa_cambio_informalidad.png (figura 10)
# El panel y los controles se leen de las tablas que guarda la sección 6.
# Las partes de esta sección dependen entre sí (7b usa los resultados de 7a)
# y la versión con microdatos de 7c usa la base de personas de la sección 2,
# así que la sección 7 se corre después de las anteriores, en la misma sesión.

controles <- c("informalidad_2025", "edad_media_pet", "prop_hombres_pet",
               "prop_media_pet", "prop_superior_pet")
controles_post <- paste0(controles, "_post")

# Resultados de las tres medidas
resultados <- tibble::tribble(
  ~resultado,          ~medida,                     ~etiqueta,
  "tasa_informalidad", "1. Tasa de informalidad",   "Tasa de informalidad (pp)",
  "ln_i_f",            "2. Logaritmos",             "ln(informales / formales)",
  "ln_formales",       "2. Logaritmos",             "ln(formales)",
  "ln_informales",     "2. Logaritmos",             "ln(informales)",
  "tasa_ocupacion",    "3. Tasas sobre la PET",     "Tasa de ocupación (pp)",
  "tasa_formal_pet",   "3. Tasas sobre la PET",     "Tasa de empleo formal (pp)",
  "tasa_informal_pet", "3. Tasas sobre la PET",     "Tasa de empleo informal (pp)")

caract  <- leer_tabla("09_controles_pet_2025.csv")
nombres <- leer_tabla("08_intensidad_por_area.csv") |> select(AREA, area)

# Rango intercuartil de cada intensidad entre las 32 áreas: escala del efecto
riq_fa    <- unname(diff(quantile(caract$fraccion_afectada, c(0.25, 0.75))))
riq_kaitz <- unname(diff(quantile(caract$kaitz, c(0.25, 0.75))))
cat("Rango intercuartil de la fracción afectada:", round(riq_fa, 2), "pp\n")

# Variables del modelo: intensidad x Post y cada control x Post
preparar <- function(panel, caracteristicas) {
  panel |>
    inner_join(caracteristicas, by = intersect(names(panel), names(caracteristicas))) |>
    mutate(fecha      = as.Date(fecha),
           periodo    = format(fecha, "%Y-%m"),
           trimestre  = paste0(ANIO, "T", (MES - 1) %/% 3 + 1),
           fa_post    = fraccion_afectada * post,
           kaitz_post = kaitz * post,
           across(all_of(controles), ~ .x * post, .names = "{.col}_post"))
}

panel <- leer_tabla("09_panel_area_mes.csv") |> preparar(caract)
stopifnot(nrow(panel) == 1408)

formula_did <- function(y, intensidad = "fa_post", con_controles = FALSE, fe = "AREA + fecha") {
  derecha <- c(intensidad, if (con_controles) controles_post)
  as.formula(paste(y, "~", paste(derecha, collapse = " + "), "|", fe))
}

# Wild cluster bootstrap con la hipótesis nula impuesta (b = 0) y pesos de
# Rademacher por área: se estima el modelo sin la intensidad, se cambia al azar
# el signo de los residuos de cada área y se reestima el modelo completo. El
# p-valor es la proporción de t simulados mayores en valor absoluto que el t
# observado. Con 32 grupos, los errores agrupados solos rechazan de más
# (Cameron, Gelbach y Miller, 2008)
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

# Estima un modelo y devuelve el modelo y una fila con el efecto escalado y su
# inferencia
estimar <- function(datos, y, intensidad = "fa_post", con_controles = FALSE,
                    pesos = ~ocupados_2025, escala = riq_fa, fe = "AREA + fecha",
                    cluster = "AREA", bootstrap = TRUE) {
  m <- feols(formula_did(y, intensidad, con_controles, fe), data = datos, weights = pesos,
             vcov = as.formula(paste("~", cluster)))
  b  <- coef(m)[[intensidad]]
  se <- se(m)[[intensidad]]
  g  <- fitstat(m, "g")[[1]]
  list(modelo = m,
       fila = tibble(
         resultado     = y,
         controles     = con_controles,
         beta          = b,
         error         = se,
         efecto        = b * escala,
         ic_inferior   = (b - qt(0.975, g - 1) * se) * escala,
         ic_superior   = (b + qt(0.975, g - 1) * se) * escala,
         p_cluster     = fixest::pvalue(m)[[intensidad]],
         p_wild        = if (bootstrap) wild_bootstrap(m, datos, y, intensidad, con_controles,
                                                       pesos, cluster, fe) else NA_real_,
         # Efecto mínimo detectable con 80 % de poder y 5 % de significancia
         efecto_minimo = (qnorm(0.975) + qnorm(0.80)) * se * escala,
         observaciones = nobs(m),
         grupos        = g))
}

# 7a. Resultados principales (tres medidas, con wild bootstrap)

set.seed(2026)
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
saveRDS(principales, here("entregables", "outputs", "modelos", "10_modelos_principales.rds"))

# Identidades exactas de la descomposición: ln(I/F) = ln I - ln F y
# ocupación = formal + informal (sobre la PET)
chequeo <- tabla_principal |> select(resultado, controles, beta) |>
  pivot_wider(names_from = resultado, values_from = beta)
stopifnot(all(abs(chequeo$ln_i_f - (chequeo$ln_informales - chequeo$ln_formales)) < 1e-8),
          all(abs(chequeo$tasa_ocupacion -
                    (chequeo$tasa_formal_pet + chequeo$tasa_informal_pet)) < 1e-8))

# 7b. Tendencias, estudio de eventos, contribuciones y cambio por área

# Tendencias: áreas por encima y por debajo de la mediana de la fracción
# afectada. La tasa de cada grupo sale de los totales ponderados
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

# Estudio de eventos: coeficiente de la fracción afectada en cada periodo,
# relativo al último trimestre de 2025 (por trimestre) o a noviembre de 2025
# (por mes, para ver si diciembre, cuando se anunció el alza, ya se movió).
# Sin controles
eventos <- function(variable, referencia) {
  m <- feols(as.formula(paste0("tasa_informalidad ~ i(", variable, ", fraccion_afectada, ref = '",
                               referencia, "') | AREA + fecha")),
             data = panel, weights = ~ocupados_2025, vcov = ~AREA)
  g <- fitstat(m, "g")[[1]]
  tibble(nombre = names(coef(m)), b = coef(m), se = se(m)) |>
    mutate(periodo = sub(paste0("^", variable, "::(.*):fraccion_afectada$"), "\\1", nombre)) |>
    bind_rows(tibble(periodo = referencia, b = 0, se = 0)) |>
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

# Contribuciones de formales e informales (descomposición, con controles)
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

# Cambio de la informalidad por área: enero-agosto de 2026 frente a
# enero-agosto de 2025, con los totales del periodo. Sirve para la
# dispersión, el mapa del cambio y el modelo colapsado (sección 7c)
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

# Mapa del cambio, con el formato de los mapas de la sección 5. Cortes fijos
# y simétricos alrededor de cero: rojo donde la informalidad subió y azul
# donde bajó. Con signo, y sin "-0,0" ni "+0,0" para lo que redondea a cero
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
  fuente_mapa, cortes = cortes_cambio, paleta = "RdBu", invertir = TRUE)
guardar_mapa(g_mapa_cambio, "10_mapa_cambio_informalidad.png")

# 7c. Placebos, sensibilidades y alternativas

# Kaitz con la media (alternativa descartada, tabla 8 del documento): mínimo
# de 2025 sobre el ingreso laboral medio de 2025 de los ocupados con ingreso
# positivo. La media usa todos los ingresos, sin tratar atípicos
kaitz_media <- personas |>
  filter(ANIO == 2025, !is.na(AREA), OCI %in% "Ocupado", !is.na(INGLABO), INGLABO > 0) |>
  group_by(AREA) |>
  summarise(kaitz_media = minimo_2025 / weighted.mean(INGLABO, FEX_C18), .groups = "drop")
riq_kaitz_media <- unname(diff(quantile(kaitz_media$kaitz_media, c(0.25, 0.75))))
panel <- panel |>
  select(-any_of(c("kaitz_media", "kaitz_media_post"))) |>    # por si la sección se repite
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
    mutate(post             = as.integer(ANIO == anio),
           fa_post          = fraccion_afectada * post,
           kaitz_post       = kaitz * post,
           kaitz_media_post = kaitz_media * post,
           across(all_of(controles), ~ .x * post, .names = "{.col}_post"))
}

robustez <- list()
agregar_fila <- function(especificacion, e) {
  robustez[[length(robustez) + 1]] <<- mutate(e$fila, especificacion = especificacion,
                                              .before = 1)
}

for (cc in c(FALSE, TRUE)) {
  agregar_fila("Principal", estimar(panel, "tasa_informalidad", con_controles = cc,
                                    bootstrap = FALSE))
  agregar_fila("Kaitz", estimar(panel, "tasa_informalidad", "kaitz_post", cc,
                                escala = riq_kaitz, bootstrap = FALSE))
  agregar_fila("Sin ponderar", estimar(panel, "tasa_informalidad", con_controles = cc,
                                       pesos = NULL, bootstrap = FALSE))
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
  mutate(post    = as.integer(ANIO == 2026),
         fa_post = fraccion_afectada * post,
         across(all_of(controles), ~ .x * post, .names = "{.col}_post"))
for (cc in c(FALSE, TRUE)) {
  agregar_fila("Colapsado (2 periodos)",
               estimar(datos_colapsados, "tasa_informalidad", con_controles = cc,
                       fe = "AREA + ANIO", bootstrap = FALSE))
}

# Departamentos: cabeceras y zona rural, 33 departamentos. La escala es la
# misma de las áreas (un rango intercuartil de las 32 áreas)
caract_dpto <- leer_tabla("09_departamentos_2025.csv")
panel_dpto <- leer_tabla("09_panel_departamento_mes.csv") |>
  preparar(select(caract_dpto, DPTO, fraccion_afectada, kaitz, all_of(controles), ocupados_2025))
for (cc in c(FALSE, TRUE)) {
  agregar_fila("Departamentos", estimar(panel_dpto, "tasa_informalidad", con_controles = cc,
                                        fe = "DPTO + fecha", cluster = "DPTO", bootstrap = FALSE))
}

# Microdatos: probabilidad de ser informal (x 100) de cada ocupado de las 32
# áreas, ponderada con FEX_C18, con sexo, edad y educación como efectos
# fijos. La intensidad sigue variando en 32 áreas
micro <- personas |>
  filter(!is.na(AREA), OCI %in% "Ocupado") |>
  mutate(informal = 100 * (EI == 0),
         fecha    = as.Date(paste(ANIO, MES, 1, sep = "-")),
         post     = as.integer(ANIO >= 2026),
         edad     = pmin(P6040, 80),
         educ     = coalesce(as.character(P3042), "Sin dato")) |>
  left_join(caract, by = "AREA") |>
  mutate(fa_post = fraccion_afectada * post,
         across(all_of(controles), ~ .x * post, .names = "{.col}_post"))
for (cc in c(FALSE, TRUE)) {
  agregar_fila("Microdatos (individuos)",
               estimar(micro, "informal", con_controles = cc, pesos = ~FEX_C18,
                       fe = "AREA + fecha + P3271 + edad + educ", bootstrap = FALSE))
}
rm(micro)

# Alternativas descartadas (tabla 8 del documento): el Kaitz con la media y
# su placebo de 2024, y el panel trimestral
for (cc in c(FALSE, TRUE)) {
  agregar_fila("Kaitz con la media", estimar(panel, "tasa_informalidad", "kaitz_media_post", cc,
                                             escala = riq_kaitz_media, bootstrap = FALSE))
  agregar_fila("Placebo 2024 (Kaitz con la media)",
               estimar(placebo(2024), "tasa_informalidad", "kaitz_media_post", cc,
                       escala = riq_kaitz_media, bootstrap = FALSE))
}

# Panel trimestral: totales de cada área y trimestre, 32 áreas x 15
# trimestres (el tercero de 2026 solo tiene julio y agosto)
panel_trimestral <- panel |>
  group_by(AREA, ANIO, trimestre) |>
  summarise(informales = sum(informales), formales = sum(formales), .groups = "drop") |>
  mutate(tasa_informalidad = 100 * informales / (informales + formales),
         post = as.integer(ANIO >= 2026)) |>
  left_join(caract, by = "AREA") |>
  mutate(fa_post = fraccion_afectada * post,
         across(all_of(controles), ~ .x * post, .names = "{.col}_post"))
for (cc in c(FALSE, TRUE)) {
  agregar_fila("Panel trimestral", estimar(panel_trimestral, "tasa_informalidad",
                                           con_controles = cc, fe = "AREA + trimestre",
                                           bootstrap = FALSE))
}

tabla_robustez <- bind_rows(robustez)
print(tabla_robustez |> select(especificacion, controles, efecto, error, p_cluster, observaciones),
      n = Inf, width = Inf)
guardar_tabla(tabla_robustez, "10_robustez.csv")

rm(personas)
gc(verbose = FALSE)


#========================== 8. SHINY APP =====================================#

# Aplicación que resume la historia, los resultados y las pruebas del trabajo.
# Lee solo las tablas y figuras que guardan las secciones 3 a 7 en outputs/, así
# que también se puede abrir sola, sin volver a correr los modelos: basta con
# correr las secciones 0 y 8 cuando outputs/ ya existe. Tiene cinco pestañas:
#   1. La historia: el alza, la informalidad mes a mes y el resultado principal
#   2. Por ciudad: intensidad, informalidad y cambio de cada una de las 32 áreas
#   3. Resultado: efecto relativo del alza en las tres medidas (tabla 2)
#   4. ¿Es creíble?: tendencias, estudio de eventos, placebos y robustez
#   5. Datos y método: flujo de los datos y modelo
# Se abre en el navegador; para cerrarla, se detiene la ejecución en RStudio
# (botón Stop o Esc).

carpeta_app <- here("entregables", "outputs")   # donde las secciones 3 a 7 guardan todo

# --- 8.1 Datos de la app ------------------------------------------------------

leer_app <- function(nombre) {
  archivo <- file.path(carpeta_app, "tablas", nombre)
  if (!file.exists(archivo)) {
    stop("Falta ", nombre, " en outputs/tablas/. Corra primero las secciones 3 a 7.")
  }
  read.csv(archivo, encoding = "UTF-8")
}

app_alza    <- leer_app("alza_minimo_nominal_real.csv")
app_desc    <- leer_app("07_descriptivas_nacional_32_areas.csv")
app_serie   <- leer_app("07_serie_informalidad_mensual.csv") |> mutate(fecha = as.Date(fecha))
app_panel   <- leer_app("09_panel_area_mes.csv") |> mutate(fecha = as.Date(fecha))
app_pob     <- leer_app("09_poblacion_por_area_2025.csv")
app_flujo   <- leer_app("09_flujo_datos.csv")
app_cambio  <- leer_app("10_cambio_por_area.csv")
app_res     <- leer_app("10_resultados_principales.csv") |> mutate(controles = as.logical(controles))
app_eventos <- leer_app("10_estudio_eventos.csv")
app_rob     <- leer_app("10_robustez.csv") |> mutate(controles = as.logical(controles))

# Formato con coma decimal y punto de miles, como el documento
fmt <- function(x, d = 1) {
  x <- as.numeric(x)
  ifelse(is.na(x), "n. d.", formatC(x, format = "f", digits = d, decimal.mark = ",", big.mark = "."))
}
fmt_ic <- function(e, li, ls, d = 2) paste0(fmt(e, d), " [", fmt(li, d), "; ", fmt(ls, d), "]")

# Cifra de la tabla descriptiva (ámbito, indicador y año)
desc <- function(ambito, indicador, anio) {
  app_desc[app_desc$ambito == ambito & app_desc$indicador == indicador, paste0("ene_ago_", anio)]
}

# Las 32 áreas con su intensidad, informalidad y cambio en una sola tabla
app_areas <- app_cambio |>
  left_join(select(app_pob, AREA, poblacion_2025, informalidad_2025, encuestados_2025), by = "AREA") |>
  arrange(area)

# Informalidad mensual del conjunto de las 32 áreas (totales ponderados)
app_total_32 <- app_panel |>
  group_by(fecha) |>
  summarise(tasa_informalidad = 100 * sum(informales) / sum(informales + formales), .groups = "drop")

# Escala de los logaritmos: el documento los reporta multiplicados por 100
app_res <- app_res |>
  mutate(factor   = if_else(medida == "2. Logaritmos", 100, 1),
         efecto_e = efecto * factor, ic_inf_e = ic_inferior * factor, ic_sup_e = ic_superior * factor,
         nombre   = if_else(medida == "2. Logaritmos", paste(etiqueta, "× 100"), etiqueta))

principal <- function(con_controles) {
  filter(app_res, resultado == "tasa_informalidad", controles == con_controles)
}

tema_app <- theme_minimal(base_size = 12) +
  theme(legend.position = "bottom", panel.grid.minor = element_blank())

# Línea del alza (enero de 2026). Va como número (días desde 1970) porque así
# guarda ggplotly las fechas del eje
linea_alza <- geom_vline(xintercept = as.numeric(as.Date("2026-01-01")), linetype = "dashed",
                         color = "grey40")
# Meses en español sin depender del idioma del computador
meses_cortos <- c("ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic")
eje_fechas <- scale_x_date(
  breaks = seq(as.Date("2023-01-01"), as.Date("2026-07-01"), by = "6 months"),
  labels = function(x) paste(meses_cortos[as.integer(format(x, "%m"))], format(x, "%Y")))

# Tablas interactivas en español
opciones_dt <- function(...) {
  list(..., scrollX = TRUE,
       language = list(search = "Buscar:", lengthMenu = "Mostrar _MENU_ filas",
                       info = "Filas _START_ a _END_ de _TOTAL_", zeroRecords = "Sin resultados",
                       paginate = list(previous = "Anterior", `next` = "Siguiente")))
}

# Figuras que la sección 5 y la 7 guardan como PNG (los mapas necesitan el
# shapefile, así que la app los muestra como imagen)
mapas <- c("Fracción afectada (2025)"        = "08_mapa_fraccion_afectada.png",
           "Índice de Kaitz (2025)"          = "08_mapa_kaitz.png",
           "Cambio de la informalidad (pp)"  = "10_mapa_cambio_informalidad.png")

# --- 8.2 Interfaz ---------------------------------------------------------------

ui_app <- dashboardPage(
  skin = "black",
  dashboardHeader(title = "Mínimo 2026 · G8", titleWidth = 260),
  dashboardSidebar(
    width = 260,
    sidebarMenu(
      menuItem("1. La historia",     tabName = "historia",  icon = icon("book-open")),
      menuItem("2. Por ciudad",      tabName = "ciudad",    icon = icon("city")),
      menuItem("3. Resultado",       tabName = "resultado", icon = icon("chart-bar")),
      menuItem("4. ¿Es creíble?",    tabName = "creible",   icon = icon("check-double")),
      menuItem("5. Datos y método",  tabName = "metodo",    icon = icon("database"))
    ),
    tags$p(style = "padding: 15px; color: #b8c7ce; font-size: 12px;",
           "Grupo 8: Alejandra Zakzuk, David Grijalba, Angel Ramírez, Aldemar Figueroa y Juan Marengo.",
           tags$br(), tags$br(),
           "Datos: GEIH (DANE), enero de 2023 a agosto de 2026.")
  ),
  dashboardBody(
    tabItems(

      # 1. La historia
      tabItem(tabName = "historia",
        fluidRow(
          box(width = 12, status = "primary",
              tags$h3("¿Las ciudades donde el mínimo pesaba más se volvieron más informales tras el alza de 23 %?"),
              tags$p("El mínimo pasó de $1.423.500 a $1.750.905 en 2026. Si el alza empujó trabajadores a la ",
                     "informalidad, el efecto debería ser mayor donde más ocupados ganaban entre el mínimo viejo ",
                     "y el nuevo. Comparamos las 32 ciudades y áreas metropolitanas de la GEIH antes y después del alza."))
        ),
        fluidRow(
          valueBoxOutput("vb_alza", width = 3),
          valueBoxOutput("vb_informalidad", width = 3),
          valueBoxOutput("vb_2m", width = 3),
          valueBoxOutput("vb_efecto", width = 3)
        ),
        fluidRow(
          box(width = 9, title = "Tasa de informalidad mensual, enero de 2023 a agosto de 2026",
              plotlyOutput("g_serie", height = "380px")),
          box(width = 3, title = "Opciones",
              radioButtons("ambito", "Ámbito:", choices = c("32 áreas", "Nacional", "Ambos"),
                           selected = "32 áreas"),
              tags$p(style = "font-size: 12px; color: grey;",
                     "El total nacional incluye las cabeceras pequeñas y la zona rural, por eso su ",
                     "informalidad es más alta. La línea punteada marca enero de 2026."))
        ),
        fluidRow(
          box(width = 12, status = "success", title = "La respuesta corta",
              uiOutput("texto_respuesta"))
        )
      ),

      # 2. Por ciudad
      tabItem(tabName = "ciudad",
        fluidRow(
          box(width = 4,
              selectInput("area", "Escoja un área:", choices = app_areas$area, selected = "Bogotá"),
              tags$p(style = "font-size: 12px; color: grey;",
                     "Fracción afectada: porcentaje de ocupados que en 2025 ganaba entre el mínimo viejo y ",
                     "el nuevo, a quienes el alza obliga a subir el pago.")),
          valueBoxOutput("vb_fa", width = 2),
          valueBoxOutput("vb_kaitz", width = 2),
          valueBoxOutput("vb_inf25", width = 2),
          valueBoxOutput("vb_cambio", width = 2)
        ),
        fluidRow(
          box(width = 6, title = "Informalidad mensual del área frente al total de las 32 áreas",
              plotlyOutput("g_area", height = "350px")),
          box(width = 6, title = "Cambio de la informalidad frente a la fracción afectada (cada punto, un área)",
              plotlyOutput("g_dispersion", height = "350px"))
        ),
        fluidRow(
          box(width = 5, title = "Mapa",
              selectInput("mapa", NULL, choices = names(mapas)),
              uiOutput("img_mapa")),
          box(width = 7, title = "Las 32 áreas", DTOutput("tabla_areas"))
        )
      ),

      # 3. Resultado
      tabItem(tabName = "resultado",
        fluidRow(
          box(width = 12, status = "primary",
              tags$p("Diferencias en diferencias con intensidad continua: cuánto más cambió cada resultado en un ",
                     "área del percentil 75 de fracción afectada que en una del percentil 25, con efectos fijos ",
                     "de área y de año-mes, ponderado por los ocupados de 2025 y errores agrupados por área."),
              radioButtons("controles_res", NULL, inline = TRUE,
                           choices = c("Sin controles" = "FALSE", "Con controles de 2025" = "TRUE")))
        ),
        fluidRow(
          box(width = 7, title = "Efecto relativo del alza (intervalos de 95 %)",
              plotlyOutput("g_coef", height = "420px")),
          box(width = 5, title = "Cómo leerlo", uiOutput("texto_resultado"))
        ),
        fluidRow(
          box(width = 12, title = "Tabla 2 del documento", DTOutput("tabla_resultados"))
        )
      ),

      # 4. ¿Es creíble?
      tabItem(tabName = "creible",
        fluidRow(
          box(width = 6, title = "Antes del alza, ¿las áreas iban por el mismo camino?",
              plotlyOutput("g_tendencias", height = "340px"),
              tags$p(style = "font-size: 12px; color: grey;",
                     "Áreas por encima y por debajo de la mediana de la fracción afectada (16 y 16).")),
          box(width = 6, title = "Estudio de eventos",
              radioButtons("frecuencia", NULL, inline = TRUE, choices = c("Trimestre", "Mes")),
              plotlyOutput("g_eventos", height = "300px"),
              tags$p(style = "font-size: 12px; color: grey;",
                     "Referencia: cuarto trimestre de 2025 o noviembre de 2025. Sin controles."))
        ),
        fluidRow(
          box(width = 12, title = "Robustez y placebos: efecto sobre la tasa de informalidad (pp)",
              radioButtons("controles_rob", NULL, inline = TRUE,
                           choices = c("Sin controles" = "FALSE", "Con controles de 2025" = "TRUE")),
              plotlyOutput("g_robustez", height = "420px"),
              tags$p(style = "font-size: 12px; color: grey;",
                     "Los placebos ubican el alza en enero de 2024 o de 2025: si el método funciona, deberían dar ",
                     "cerca de cero. Un efecto parecido en el placebo indica una tendencia previa, no el alza."))
        )
      ),

      # 5. Datos y método
      tabItem(tabName = "metodo",
        fluidRow(
          box(width = 6, title = "De personas a áreas", tableOutput("tabla_flujo"),
              tags$p("Cada persona trae un factor de expansión (FEX_C18). Las tasas de cada área y mes son ",
                     "totales poblacionales ponderados. La informalidad sigue la definición oficial del DANE ",
                     "(CIET 17 de la OIT) y reproduce sus cifras con diferencias de hasta 0,1 puntos.")),
          box(width = 6, title = "Modelo",
              tags$p(style = "font-size: 16px; text-align: center; font-family: serif;",
                     "Y", tags$sub("ct"), " = α", tags$sub("c"), " + γ", tags$sub("t"), " + β (FA",
                     tags$sub("c"), " × Post", tags$sub("t"), ") + (Z", tags$sub("c,2025"), " × Post",
                     tags$sub("t"), ")′δ + ε", tags$sub("ct")),
              tags$ul(
                tags$li("FA: fracción afectada de 2025 (ocupados entre $1.423.500 y $1.750.905)."),
                tags$li("Post: 1 desde enero de 2026."),
                tags$li("Z: educación, edad media y proporción de hombres de la PET, e informalidad de 2025."),
                tags$li("Efectos fijos de área y de año-mes; errores agrupados por área y wild cluster bootstrap."),
                tags$li("Código: replicacion.R, secciones 1 a 7.")))
        )
      )
    )
  )
)

# --- 8.3 Servidor ---------------------------------------------------------------

server_app <- function(input, output, session) {

  # 1. La historia
  output$vb_alza <- renderValueBox({
    fila <- app_alza[app_alza$anio == "2026", ]
    valueBox(paste0(fmt(fila$alza_nominal_pct), " %"),
             paste0("Alza del mínimo en 2026 (", fmt(fila$alza_real_pct), " % real)"),
             icon = icon("arrow-up"), color = "yellow")
  })
  output$vb_informalidad <- renderValueBox({
    valueBox(paste0(fmt(desc("32 áreas", "tasa_informalidad", 2025)), " → ",
                    fmt(desc("32 áreas", "tasa_informalidad", 2026)), " %"),
             "Informalidad de las 32 áreas, enero-agosto 2025 → 2026", icon = icon("briefcase"),
             color = "orange")
  })
  output$vb_2m <- renderValueBox({
    valueBox(paste0(fmt(desc("32 áreas", "pct_exactamente_2_millones", 2025)), " → ",
                    fmt(desc("32 áreas", "pct_exactamente_2_millones", 2026)), " %"),
             "Ocupados que reportan $2.000.000 (mínimo + auxilio)", icon = icon("money-bill"),
             color = "green")
  })
  output$vb_efecto <- renderValueBox({
    p <- principal(FALSE)
    valueBox(paste0(fmt(p$efecto, 1), " pp"),
             paste0("Efecto relativo sobre la informalidad, IC 95 % [", fmt(p$ic_inferior, 1), "; ",
                    fmt(p$ic_superior, 1), "]"),
             icon = icon("balance-scale"), color = "blue")
  })

  output$g_serie <- renderPlotly({
    datos <- if (input$ambito == "Ambos") app_serie else filter(app_serie, ambito == input$ambito)
    g <- ggplot(datos, aes(fecha, tasa_informalidad, color = ambito,
                           text = paste0(format(fecha, "%m/%Y"), ": ", fmt(tasa_informalidad), " %"))) +
      linea_alza +
      geom_line(aes(group = ambito), linewidth = 0.8) +
      geom_point(size = 1) +
      scale_color_manual(values = c("Nacional" = "#ff7f0e", "32 áreas" = "#1f77b4")) +
      eje_fechas +
      labs(x = NULL, y = "Informales (% de los ocupados)", color = NULL) +
      tema_app
    ggplotly(g, tooltip = "text")
  })

  output$texto_respuesta <- renderUI({
    p0 <- principal(FALSE)
    tags$p(paste0(
      "No. Entre un área del percentil 75 de fracción afectada y una del percentil 25, la informalidad ",
      "cambió ", fmt(p0$efecto, 2), " puntos (IC 95 % de ", fmt(p0$ic_inferior, 2), " a ",
      fmt(p0$ic_superior, 2), "), así que los datos descartan aumentos mayores a ",
      fmt(p0$ic_superior, 2), " puntos. Ninguna prueba de robustez muestra un aumento significativo. ",
      "Son los primeros ocho meses de 2026: el ejercicio debe repetirse con el resto del año."))
  })

  # 2. Por ciudad
  area_sel <- reactive(filter(app_areas, area == input$area))

  output$vb_fa <- renderValueBox(
    valueBox(paste0(fmt(area_sel()$fraccion_afectada), " %"), "Fracción afectada", color = "red"))
  output$vb_kaitz <- renderValueBox(
    valueBox(fmt(area_sel()$kaitz, 2), "Índice de Kaitz", color = "purple"))
  output$vb_inf25 <- renderValueBox(
    valueBox(paste0(fmt(area_sel()$inf_2025), " %"), "Informalidad ene-ago 2025", color = "orange"))
  output$vb_cambio <- renderValueBox({
    cambio <- area_sel()$cambio_informalidad
    valueBox(paste0(if (cambio > 0) "+" else "", fmt(cambio), " pp"), "Cambio a ene-ago 2026",
             color = if (cambio > 0) "red" else "blue")
  })

  output$g_area <- renderPlotly({
    datos <- bind_rows(
      app_panel |> filter(AREA == area_sel()$AREA) |>
        transmute(fecha, tasa_informalidad, serie = input$area),
      app_total_32 |> mutate(serie = "Total de las 32 áreas"))
    g <- ggplot(datos, aes(fecha, tasa_informalidad, color = serie,
                           text = paste0(serie, ", ", format(fecha, "%m/%Y"), ": ",
                                         fmt(tasa_informalidad), " %"))) +
      linea_alza +
      geom_line(aes(group = serie), linewidth = 0.7) +
      geom_point(size = 0.8) +
      scale_color_manual(values = setNames(c("#d62728", "grey50"),
                                           c(input$area, "Total de las 32 áreas"))) +
      eje_fechas +
      labs(x = NULL, y = "Informales (% de los ocupados)", color = NULL) +
      tema_app
    ggplotly(g, tooltip = "text") |>
      layout(legend = list(orientation = "h", y = -0.15))
  })

  output$g_dispersion <- renderPlotly({
    datos <- mutate(app_areas, elegida = area == input$area)
    g <- ggplot(datos, aes(fraccion_afectada, cambio_informalidad)) +
      geom_hline(yintercept = 0, color = "grey60") +
      geom_smooth(aes(weight = ocupados_2025), method = "lm", formula = y ~ x, se = FALSE,
                  color = "grey40", linewidth = 0.6) +
      geom_point(aes(size = ocupados_2025, color = elegida,
                     text = paste0(area, "<br>Fracción afectada: ", fmt(fraccion_afectada), " %",
                                   "<br>Cambio: ", fmt(cambio_informalidad), " pp")),
                 alpha = 0.8) +
      scale_color_manual(values = c("FALSE" = "#1f77b4", "TRUE" = "#d62728"), guide = "none") +
      scale_size_area(max_size = 10, guide = "none") +
      labs(x = "Fracción afectada en 2025 (%)", y = "Cambio de la informalidad (pp)") +
      tema_app
    ggplotly(g, tooltip = "text") |> layout(showlegend = FALSE)
  })

  # Los mapas son los PNG de las secciones 5 y 7, que necesitan el shapefile
  output$mapa_png <- renderImage({
    list(src = file.path(carpeta_app, "figuras", mapas[[input$mapa]]), width = "100%",
         alt = paste("Mapa:", input$mapa))
  }, deleteFile = FALSE)
  output$img_mapa <- renderUI({
    if (file.exists(file.path(carpeta_app, "figuras", mapas[[input$mapa]]))) {
      imageOutput("mapa_png", height = "auto")
    } else {
      tags$p(style = "color: grey;", "El mapa aparece cuando las secciones 5 y 7 encuentran el shapefile ",
             "del MGN en data/raw/shapefiles/.")
    }
  })

  output$tabla_areas <- renderDT({
    datatable(
      app_areas |>
        transmute(`Área` = area,
                  `Población (miles)` = round(poblacion_2025 / 1000),
                  `Fracción afectada (%)` = round(fraccion_afectada, 1),
                  `Kaitz` = round(kaitz, 2),
                  `Informalidad 2025 (%)` = round(inf_2025, 1),
                  `Informalidad 2026 (%)` = round(inf_2026, 1),
                  `Cambio (pp)` = round(cambio_informalidad, 1)),
      rownames = FALSE, class = "compact stripe", options = opciones_dt(pageLength = 8)) |>
      formatRound(c("Fracción afectada (%)", "Informalidad 2025 (%)", "Informalidad 2026 (%)", "Cambio (pp)"),
                  digits = 1, dec.mark = ",", mark = ".") |>
      formatRound("Kaitz", digits = 2, dec.mark = ",") |>
      formatRound("Población (miles)", digits = 0, mark = ".")
  })

  # 3. Resultado
  res_sel <- reactive(filter(app_res, controles == as.logical(input$controles_res)))

  output$g_coef <- renderPlotly({
    datos <- res_sel() |> mutate(nombre = factor(nombre, levels = rev(unique(app_res$nombre))))
    g <- ggplot(datos, aes(efecto_e, nombre,
                           text = paste0(nombre, ": ", fmt_ic(efecto_e, ic_inf_e, ic_sup_e),
                                         "<br>p wild bootstrap: ", fmt(p_wild, 2)))) +
      geom_vline(xintercept = 0, color = "grey50") +
      geom_errorbar(aes(xmin = ic_inf_e, xmax = ic_sup_e), width = 0.2, color = "#1f77b4",
                    orientation = "y") +
      geom_point(size = 2.5, color = "#1f77b4") +
      facet_wrap(~medida, ncol = 1, scales = "free") +
      labs(x = "Efecto de un rango intercuartil más de fracción afectada", y = NULL) +
      tema_app
    ggplotly(g, tooltip = "text") |> layout(margin = list(l = 200))
  })

  output$texto_resultado <- renderUI({
    con <- as.logical(input$controles_res)
    p <- principal(con)
    tags$div(
      tags$p(tags$b("Tasa de informalidad: "), fmt_ic(p$efecto, p$ic_inferior, p$ic_superior),
             " puntos, p = ", fmt(p$p_cluster, 2), " con errores agrupados y ", fmt(p$p_wild, 2),
             " con wild bootstrap."),
      tags$p("Efecto mínimo detectable: ", fmt(p$efecto_minimo, 1),
             " puntos (80 % de poder, 5 % de significancia)."),
      if (con) {
        tags$p("Con controles el efecto es negativo, pero el placebo de 2025 da casi lo mismo ",
               "(pestaña 4): refleja un patrón que ya existía, no el alza.")
      } else {
        tags$p("Sin controles el efecto es casi cero y el intervalo incluye el cero: las áreas más ",
               "expuestas no se volvieron relativamente más informales.")
      },
      tags$p("Descomposición: si el alza moviera empleo de formal a informal, subiría el empleo informal y ",
             "bajaría el formal; si lo destruyera, caería la ocupación. Ninguno de los dos patrones aparece."))
  })

  output$tabla_resultados <- renderDT({
    tabla <- app_res |>
      mutate(estimacion = fmt_ic(efecto_e, ic_inf_e, ic_sup_e), p = fmt(p_wild, 2),
             columna = if_else(controles, "con", "sin")) |>
      select(nombre, columna, estimacion, p) |>
      pivot_wider(names_from = columna, values_from = c(estimacion, p)) |>
      transmute(Resultado = nombre,
                `Sin controles` = estimacion_sin, `p (sin)` = p_sin,
                `Con controles` = estimacion_con, `p (con)` = p_con)
    datatable(tabla, rownames = FALSE, class = "compact stripe",
              options = opciones_dt(dom = "t", pageLength = 10, ordering = FALSE),
              caption = "Intervalos de 95 % con errores agrupados por área; p-valores del wild cluster bootstrap.")
  })

  # 4. ¿Es creíble?
  output$g_tendencias <- renderPlotly({
    mediana_fa <- median(app_areas$fraccion_afectada)
    datos <- app_panel |>
      left_join(select(app_areas, AREA, fraccion_afectada), by = "AREA") |>
      mutate(grupo = if_else(fraccion_afectada > mediana_fa, "Fracción afectada alta",
                             "Fracción afectada baja")) |>
      group_by(grupo, fecha) |>
      summarise(tasa = 100 * sum(informales) / sum(informales + formales), .groups = "drop")
    g <- ggplot(datos, aes(fecha, tasa, color = grupo,
                           text = paste0(grupo, ", ", format(fecha, "%m/%Y"), ": ", fmt(tasa), " %"))) +
      linea_alza +
      geom_line(aes(group = grupo), linewidth = 0.7) +
      scale_color_manual(values = c("Fracción afectada alta" = "#d62728",
                                    "Fracción afectada baja" = "#1f77b4")) +
      eje_fechas +
      labs(x = NULL, y = "Tasa de informalidad (%)", color = NULL) +
      tema_app
    ggplotly(g, tooltip = "text") |> layout(legend = list(orientation = "h", y = -0.15))
  })

  output$g_eventos <- renderPlotly({
    datos <- filter(app_eventos, frecuencia == input$frecuencia) |>
      mutate(momento = if_else(substr(periodo, 1, 4) == "2026", "Después del alza", "Antes del alza"),
             periodo = factor(periodo, levels = sort(unique(periodo))))
    g <- ggplot(datos, aes(periodo, efecto, color = momento,
                           text = paste0(periodo, ": ", fmt_ic(efecto, ic_inferior, ic_superior)))) +
      geom_hline(yintercept = 0, color = "grey50") +
      geom_errorbar(aes(ymin = ic_inferior, ymax = ic_superior), width = 0.2) +
      geom_point(size = 1.8) +
      scale_color_manual(values = c("Antes del alza" = "#1f77b4", "Después del alza" = "#d62728")) +
      labs(x = NULL, y = "Puntos de informalidad", color = NULL) +
      tema_app +
      theme(axis.text.x = element_text(angle = 90, size = 8))
    ggplotly(g, tooltip = "text") |> layout(legend = list(orientation = "h", y = -0.35))
  })

  output$g_robustez <- renderPlotly({
    datos <- app_rob |>
      filter(controles == as.logical(input$controles_rob)) |>
      mutate(tipo = case_when(grepl("con la media|trimestral", especificacion) ~ "Alternativa descartada",
                              grepl("Placebo", especificacion) ~ "Placebo",
                              especificacion == "Principal" ~ "Principal",
                              TRUE ~ "Robustez"),
             especificacion = factor(especificacion, levels = rev(unique(app_rob$especificacion))))
    g <- ggplot(datos, aes(efecto, especificacion, color = tipo,
                           text = paste0(especificacion, ": ", fmt_ic(efecto, ic_inferior, ic_superior),
                                         "<br>p (errores agrupados): ", fmt(p_cluster, 2),
                                         "<br>Observaciones: ", fmt(observaciones, 0)))) +
      geom_vline(xintercept = 0, color = "grey50") +
      geom_errorbar(aes(xmin = ic_inferior, xmax = ic_superior), width = 0.2, orientation = "y") +
      geom_point(size = 2.2) +
      scale_color_manual(values = c("Principal" = "#d62728", "Placebo" = "#ff7f0e",
                                    "Robustez" = "#1f77b4", "Alternativa descartada" = "grey60")) +
      labs(x = "Efecto sobre la tasa de informalidad (pp, rango intercuartil de la intensidad)",
           y = NULL, color = NULL) +
      tema_app
    ggplotly(g, tooltip = "text") |> layout(legend = list(orientation = "h", y = -0.2))
  })

  # 5. Datos y método
  output$tabla_flujo <- renderTable(
    app_flujo |> transmute(Paso = paso, Registros = fmt(filas, 0)),
    striped = TRUE)
}

# --- 8.4 Abrir la app -----------------------------------------------------------

app <- shinyApp(ui = ui_app, server = server_app)
if (abrir_app && interactive()) runApp(app, launch.browser = TRUE)

#===============================================================================
