# =============================================================================

# Trabajo final - Carpeta de entregables #

# Angel David Ramirez Torres - 202112704
# Juan Mario Marengo Orozco - 200615120
# Aldemar Figueroa - 202021091

# Llena la carpeta entregables/, que es lo único que se entrega:
#   - replicacion.R: script autocontenido (se mantiene a mano en entregables/
#     y se versiona). Junta el código de los scripts 01, 02 y 06 a 10 y
#     de funciones_mapa.R: si alguno cambia, hay que llevar el cambio ahí.
#   - Entrega_final.pdf: copia de docs/Entrega_final.pdf.
#   - datos/: el panel de la GEIH con solo las variables que usa
#     replicacion.R, la informalidad del DANE, el IPC y el shapefile de
#     departamentos.
#   - app/: la Shiny App (pendiente).
# Cuando esté la Shiny App (crear_zip <- TRUE), comprime la carpeta en
# entregables_G8.zip. Debe correrse después de generar el PDF.

# Preparación

library(arrow)         # Leer y escribir parquet
library(here)          # Rutas relativas a la raíz del repositorio

ruta    <- here()
destino <- file.path(ruta, "entregables")

# Comprimir la carpeta en entregables_G8.zip. Queda en FALSE hasta que la
# Shiny App esté en la carpeta: el zip solo se arma con todo lo que se entrega
crear_zip <- FALSE

copiar <- function(origen, carpeta) {
  dir.create(carpeta, recursive = TRUE, showWarnings = FALSE)
  ok <- file.copy(origen, carpeta, overwrite = TRUE, copy.date = TRUE)
  if (!all(ok)) stop("No se pudo copiar: ", paste(origen[!ok], collapse = ", "))
}

#=============================== DATOS =======================================#

# Panel de personas: solo las 15 variables que usa replicacion.R (el panel
# completo tiene 43 y pesa más del doble)
variables <- c("ANIO", "MES", "DIRECTORIO", "SECUENCIA_P", "ORDEN", "FEX_C18",
               "AREA", "DPTO", "PET", "OCI", "DSI", "P3271", "P6040", "P3042",
               "INGLABO")
dir.create(file.path(destino, "datos"), recursive = TRUE, showWarnings = FALSE)
read_parquet(file.path(ruta, "data", "procesada", "geih_panel_2022_2026_clean.parquet"),
             col_select = all_of(variables)) |>
  write_parquet(file.path(destino, "datos", "geih_panel_2022_2026.parquet"))

copiar(file.path(ruta, "data", "procesada", "geih_informalidad_2022_2026.parquet"),
       file.path(destino, "datos"))
copiar(file.path(ruta, "data", "externos", "anex-IPC-Indices-sep2026.xlsx"),
       file.path(destino, "datos"))
copiar(file.path(ruta, "data", "raw", "shapefiles",
                 paste0("MGN_DPTO_POLITICO.", c("shp", "shx", "dbf", "prj", "cpg"))),
       file.path(destino, "datos", "shapefiles"))

#============================ DOCUMENTO ======================================#

copiar(file.path(ruta, "docs", "Entrega_final.pdf"), destino)

#================================ ZIP ========================================#

# Solo lo que se entrega: no entra outputs/, que crea replicacion.R al correr
contenido <- c("replicacion.R", "Entrega_final.pdf",
               grep("^(datos|app)/", list.files(destino, recursive = TRUE), value = TRUE))
faltan <- contenido[!file.exists(file.path(destino, contenido))]
if (length(faltan) > 0) stop("Faltan en entregables/: ", paste(faltan, collapse = ", "))

if (!crear_zip) {
  message("Carpeta entregables/ lista (", length(contenido), " archivos). ",
          "El zip no se creó (crear_zip <- FALSE).")
} else {
  if (!dir.exists(file.path(destino, "app"))) stop("Falta la Shiny App en entregables/app/.")
  archivo_zip <- file.path(ruta, "entregables_G8.zip")
  unlink(archivo_zip)
  anterior <- setwd(ruta)
  estado <- utils::zip(archivo_zip, file.path("entregables", contenido), flags = "-9Xq")
  setwd(anterior)
  if (estado != 0) {
    stop("No se pudo crear el zip (utils::zip necesita el programa zip, que viene con Rtools). ",
         "La carpeta entregables/ sí quedó lista para comprimirla a mano.")
  }
  message("Listo: ", archivo_zip, " (", round(file.size(archivo_zip) / 1e6, 1), " MB, ",
          length(contenido), " archivos)")
}

#===============================================================================
