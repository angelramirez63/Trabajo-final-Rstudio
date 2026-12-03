# =============================================================================

# Trabajo final - Carpeta de entregables #

# Alejandra Zakzuk
# David Grijalba
# Angel Ramírez
# Aldemar Figueroa
# Juan Marengo

# Llena la carpeta entregables/, que es lo único que se entrega:
#   - replicacion.R: script autocontenido (se mantiene a mano en entregables/
#     y se versiona). Junta el código de los scripts 01, 02, 06 a 10 y 12 y
#     de funciones_mapa.R: si alguno cambia, hay que llevar el cambio ahí. La
#     Shiny App es su sección 8, así que no va en un archivo aparte.
#   - Entrega_final.pdf: copia de docs/Entrega_final.pdf.
# Los datos no se entregan (los microdatos pesan 360 MB): replicacion.R
# describe en su encabezado cómo se organizan.
# Con crear_zip <- TRUE comprime la carpeta en entregables_G8.zip. Debe
# correrse después de generar el PDF.

# Preparación

library(here)          # Rutas relativas a la raíz del repositorio

ruta    <- here()
destino <- file.path(ruta, "entregables")

# Comprimir la carpeta en entregables_G8.zip
crear_zip <- TRUE

copiar <- function(origen, carpeta) {
  dir.create(carpeta, recursive = TRUE, showWarnings = FALSE)
  ok <- file.copy(origen, carpeta, overwrite = TRUE, copy.date = TRUE)
  if (!all(ok)) stop("No se pudo copiar: ", paste(origen[!ok], collapse = ", "))
}

#============================ DOCUMENTO ======================================#

copiar(file.path(ruta, "docs", "Entrega_final.pdf"), destino)

#================================ ZIP ========================================#

# Solo lo que se entrega: no entran los datos ni outputs/, que crea
# replicacion.R al correr
contenido <- c("replicacion.R", "Entrega_final.pdf")
faltan <- contenido[!file.exists(file.path(destino, contenido))]
if (length(faltan) > 0) stop("Faltan en entregables/: ", paste(faltan, collapse = ", "))

if (!crear_zip) {
  message("Carpeta entregables/ lista (", length(contenido), " archivos). ",
          "El zip no se creó (crear_zip <- FALSE).")
} else {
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
