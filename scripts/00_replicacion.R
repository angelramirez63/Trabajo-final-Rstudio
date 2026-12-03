# =============================================================================

# Trabajo final - Script de replicación de la entrega final #

# Alejandra Zakzuk
# David Grijalba
# Angel Ramírez
# Aldemar Figueroa
# Juan Marengo

# Este es el script que se entrega para replicar el trabajo. Corre, en orden,
# todos los scripts que producen las bases, tablas y figuras de la entrega
# final, genera el documento en PDF y abre la Shiny App.
#
# Cómo usarlo:
#   1. Abrir el proyecto (o cualquier carpeta dentro del repositorio).
#   2. Revisar los interruptores de la sección PARÁMETROS.
#   3. Ejecutar todo el script (Ctrl + Shift + S o source()).
#
# Cada script corre en su propio entorno, así que los objetos de uno no
# interfieren con los del siguiente. Todos ubican la raíz del repositorio con
# here(), sin importar el directorio de trabajo.
#
# Requisitos: R 4.x, los paquetes de la lista de abajo y Quarto con TinyTeX
# (para el PDF). Los microdatos de la GEIH en data/raw/ solo se necesitan si
# se reconstruye el panel (construir_panel = TRUE).

#============================== PARÁMETROS ===================================#

# Reconstruir el panel desde los microdatos (scripts 01 y 02). Es el paso más
# lento. Si es FALSE, se usan las bases ya guardadas en data/procesada/
construir_panel <- FALSE

# Generar el documento final en PDF (requiere Quarto y TinyTeX)
generar_documento <- TRUE

# Llenar la carpeta entregables/ (replicacion.R y PDF) y comprimirla en
# entregables_G8.zip (ver crear_zip en el 11)
armar_entregables <- FALSE

# Abrir la Shiny App al final (script 12). Solo se abre en una sesión
# interactiva, por ejemplo al correr este script en RStudio
abrir_app <- TRUE

#========================= PAQUETES NECESARIOS ===============================#

# Paquetes de clase (docs/lista_de_paquetes_en_clase_r.md) más arrow (lee los
# parquet de la GEIH), here (rutas), readr, readxl y openxlsx (lectura de
# archivos), y knitr y rmarkdown (los usa Quarto para el documento)
paquetes <- c("dplyr", "tidyr", "ggplot2", "scales", "ggrepel", "sf", "BAMMtools", "fixest", "arrow", "here",
              "readr", "readxl", "openxlsx", "knitr", "rmarkdown",
              "shiny", "shinydashboard", "plotly", "DT")   # los cuatro últimos, para la Shiny App

faltantes <- paquetes[!vapply(paquetes, requireNamespace, logical(1), quietly = TRUE)]
if (length(faltantes) > 0) {
  stop("Faltan paquetes. Instálelos con:\n  install.packages(c(",
       paste0('"', faltantes, '"', collapse = ", "), "))")
}

ruta <- here::here()

#=========================== FUNCIÓN AUXILIAR ================================#

# Corre un script en un entorno nuevo y reporta cuánto tardó
correr <- function(script) {
  archivo <- file.path(ruta, "scripts", script)
  if (!file.exists(archivo)) stop("No existe el script: ", script)
  message("\n=== Corriendo ", script, " ===")
  inicio <- Sys.time()
  source(archivo, local = new.env(), encoding = "UTF-8")
  message("=== ", script, " terminó en ",
          round(as.numeric(difftime(Sys.time(), inicio, units = "mins")), 1), " min ===")
}

#============================ 1. CONSTRUCCIÓN ================================#

# 01: lee los microdatos mensuales, une los módulos y apila el panel
#     -> data/procesada/geih_panel_2022_2026_clean.parquet
# 02: construye la informalidad del DANE y las bases por área y departamento
#     -> data/procesada/geih_informalidad_2022_2026.parquet, Base_*_GEIH.csv
if (construir_panel) {
  correr("primera_entrega/01_importar_y_apilar.R")
  correr("primera_entrega/02_limpieza_filtros.R")
} else {
  necesarios <- file.path(ruta, "data", "procesada",
                          c("geih_panel_2022_2026_clean.parquet",
                            "geih_informalidad_2022_2026.parquet"))
  if (!all(file.exists(necesarios))) {
    stop("No están las bases procesadas. Corra con construir_panel <- TRUE.")
  }
  message("Se usan las bases ya construidas de data/procesada/ (scripts 01 y 02).")
}

#========================= 2. TABLAS Y FIGURAS ===============================#

# 06: alza nominal y real del mínimo 2023-2026 (tabla de la introducción)
correr("primera_entrega/06_alza_real_minimo.R")

# 07: tabla descriptiva (nacional y 32 áreas) y figuras de la sección de datos
correr("segunda_entrega/07_descriptivas_entrega_final.R")

# 08: fracción afectada y Kaitz por área (todo 2025) y sus mapas
#     (usa segunda_entrega/funciones_mapa.R)
correr("segunda_entrega/08_intensidad_y_mapas.R")

# 09: panel de área y mes (32 x 44), controles de la PET de 2025, población
#     por área, flujo de los datos y panel por departamento
correr("segunda_entrega/09_panel_area_mes.R")

# 10: diferencias en diferencias (tres medidas, wild bootstrap), estudio de
#     eventos, placebos, sensibilidades y mapa del cambio. Tarda unos 6 minutos
correr("segunda_entrega/10_modelos_did.R")

#========================= 3. DOCUMENTO FINAL ================================#

# Quarto lee las tablas y figuras de outputs/ y genera docs/Entrega_final.pdf
if (generar_documento) {
  message("\n=== Generando docs/Entrega_final.pdf ===")
  estado <- system2("quarto", c("render", shQuote(file.path(ruta, "docs", "Entrega_final.qmd")),
                                "--to", "pdf"))
  if (estado != 0) stop("Quarto no pudo generar el documento. Revise que Entrega_final.pdf no esté ",
                        "abierto en otro programa y que Quarto y TinyTeX estén instalados.")
}

#========================= 4. CARPETA DE ENTREGABLES =========================#

# 11: copia a entregables/ los datos que usa entregables/replicacion.R (el
#     script autocontenido que se entrega) y el PDF, y crea
#     entregables_G8.zip (si crear_zip <- TRUE)
if (armar_entregables) correr("segunda_entrega/11_armar_entregables.R")

message("\nReplicación terminada. Resultados en outputs/ y docs/Entrega_final.pdf")

#============================= 5. SHINY APP ==================================#

# 12: app que resume la historia, los resultados y las pruebas, con las tablas
#     y figuras de outputs/. Va al final porque deja la sesión ocupada hasta
#     que se cierra (botón Stop o Esc en RStudio)
if (abrir_app && interactive()) correr("segunda_entrega/12_shiny_app.R")

#===============================================================================
