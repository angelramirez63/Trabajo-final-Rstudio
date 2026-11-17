# =============================================================================

# Trabajo final - Importación y apilamiento de la GEIH #

# Angel David Ramirez Torres - 202112704
# Juan Mario Marengo Orozco - 200615120
# Aldemar Figueroa - 202021091

# Preparación

library(dplyr)         # Manejo de bases
library(readr)         # Importar bases
library(tidyr)         # Cambiar formato de las tablas (pivot)
library(ggplot2)       # Gráficos
library(openxlsx)      # Exportar tablas a Excel
library(arrow)
library(here)          # Rutas relativas a la raíz del repositorio

# Ruta del taller
ruta <- here()   # Raíz del repositorio (here la detecta con la carpeta .git)


# Cambiar archivos CSV a parquet

# Busca todos los CSV dentro de data/raw (en todas las subcarpetas)
# csvs <- list.files(file.path(ruta, "data", "raw"), pattern = "\\.csv$",
#                   recursive = TRUE, full.names = TRUE, ignore.case = TRUE)

# for (f in csvs) {
#  destino <- sub("\\.csv$", ".parquet", f, ignore.case = TRUE)
#  if (file.exists(destino)) next   # no repite lo que ya convirtió
  
  # Todo se lee como texto para no perder ceros a la izquierda ni cambiar tipos;
  # el script principal convierte a número lo que haga falta
#  datos <- read_delim(f, delim = ";", col_types = cols(.default = col_character()),
#                      progress = FALSE)
#  write_parquet(datos, destino)
#  message("Convertido: ", basename(dirname(f)), " / ", basename(f))
#}

# Revisión que se hizo la transformación de manera correcta
# csvs <- list.files(file.path(ruta, "data", "raw"), pattern = "\\.csv$",
#                   recursive = TRUE, full.names = TRUE, ignore.case = TRUE)
# parquets <- sub("\\.csv$", ".parquet", csvs, ignore.case = TRUE)
# all(file.exists(parquets))   # debe dar TRUE

# file.remove(csvs)

#========================= PEGUE BASE GEIH ===============================#
#=============================================================================#

# En el mismo loop hacemos el pegue (1.1), contamos las observaciones de cada
# módulo (1.2) y nos quedamos solo con las variables de interés (1.3)


# Esta fue la manera en la que se organizaron los datos de la GEIH, por mes
meses <- c("enero", "febrero", "marzo", "abril", "mayo", "junio", "julio",
           "agosto", "septiembre", "octubre", "noviembre", "diciembre")

anios <- c(2022, 2023, 2024, 2025, 2026)

# Llave de personas: DIRECTORIO (vivienda), SECUENCIA_P (hogar) y ORDEN (persona)
llave <- c("DIRECTORIO", "SECUENCIA_P", "ORDEN")

# Variables que conservamos de cada módulo (punto 1.3). Las que dicen
# "informales" son las que usa el código del DANE para construir la
# formalidad del punto 2.3
vars_caracteristicas <- c(llave, "PERIODO", "MES", "P3271", "P3042", "P6090",
                          "P6040", "P6160", "DPTO", "AREA", "CLASE", "FEX_C18",
                          "PER", "P6100", "P6110") # Para construir informales

vars_fuerza <- c(llave, "PET", "FT", "FFT", "P6240")

vars_ocupados <- c(llave, "OCI", "RAMA2D_R4", "P6430", "INGLABO",
                   "OFICIO_C8", "P3045S1", "P3046", "P3069", "P6765", # Para
                   "P3065", "P3066", "P3067", "P3067S1", "P3067S2",   # construir
                   "P6775", "P3068", "P6450", "P6920", "P6930",       # informales
                   "P6940")

vars_no_ocupados <- c(llave, "DSI")

# Lee un parquet con las columnas que necesitamos. Todo pasa a número,
# excepto las columnas que se dejan como texto (códigos con ceros a la izquierda)
leer_modulo <- function(carpeta, nombre, vars, texto = character()) {
  archivo <- file.path(carpeta, paste0(nombre, ".parquet"))
  if (!file.exists(archivo)) stop("No existe: ", archivo)
  
  # Enero de 2022 se convirtió a parquet con el delimitador equivocado: todo el
  # módulo quedó en una sola columna separada por comas. Se vuelve a separar
  if (ncol(read_parquet(archivo, as_data_frame = FALSE)) == 1) {
    crudo <- read_parquet(archivo)
    lineas <- c(names(crudo), crudo[[1]])
    # Algunas líneas vienen en latin1 (por ejemplo la Ñ): se pasan a UTF-8
    malas <- !validUTF8(lineas)
    lineas[malas] <- iconv(lineas[malas], from = "latin1", to = "UTF-8")
    datos <- read_csv(I(lineas),
                      col_types = cols(.default = col_character()),
                      progress = FALSE)
    datos <- datos[vars]
  } else {
    datos <- read_parquet(archivo, col_select = all_of(vars))
  }
  
  num <- setdiff(vars, texto)
  datos[num] <- lapply(datos[num], function(x) as.numeric(gsub(",", ".", x)))
  datos
}

# Etiquetas de la posición ocupacional y del nivel educativo
etiquetas_P6430 <- c("Obrero o empleado de empresa particular",
                     "Obrero o empleado del gobierno",
                     "Empleado doméstico",
                     "Trabajador por cuenta propia",
                     "Patrón o empleador",
                     "Trabajador familiar sin remuneración",
                     "Jornalero o peón",
                     "Otro")

etiquetas_P3042 <- c("Ninguno", "Preescolar", "Básica primaria (1o - 5o)",
                     "Básica secundaria (6o - 9o)", "Media académica (10o - 13o)",
                     "Media técnica (10o - 13o)", "Normalista (10o - 13o)",
                     "Técnica profesional", "Tecnológica", "Universitaria",
                     "Especialización", "Maestría", "Doctorado",
                     "No sabe, no informa")

# Creamos una lista en la que guardaremos las bases de la GEIH por mes
lista_GEIH <- list()

# Creamos una lista en la que guardaremos el número de observaciones por
# módulo, mes y año
lista_obs_GEIH <- list()

inicio <- Sys.time() # Para medir cuánto se demora el loop

# Creamos el loop para tener el pegue mensual de las 4 bases y luego el pegue
# de los dos años
for (anio in anios) {
  for (mes in meses) {
    
    # Restricción: Si es 2026 y el mes es posterior a agosto, saltar a la siguiente iteración
    if (anio == 2026 & mes %in% c("septiembre", "octubre", "noviembre", "diciembre")) {
      next
    }
    
    # Las bases están dentro de carpetas nombradas con su año y su mes
    ruta_dinamica <- file.path(ruta, paste0("data/", "raw/", anio), mes)
    
    # Importamos cada base (parquet) leyendo solo las columnas que vamos a usar (1.3)
    caracteristicas <- leer_modulo(ruta_dinamica,
                                   "Características generales, seguridad social en salud y educación",
                                   vars_caracteristicas)
    fuerza          <- leer_modulo(ruta_dinamica, "Fuerza de trabajo", vars_fuerza)
    no_ocupados     <- leer_modulo(ruta_dinamica, "No ocupados", vars_no_ocupados)
    ocupados        <- leer_modulo(ruta_dinamica, "Ocupados", vars_ocupados,
                                   texto = c("OFICIO_C8", "RAMA2D_R4"))
    
    # Creamos ANIO a partir de PERIODO (viene como 20240101) y etiquetamos
    caracteristicas <- caracteristicas |>
      mutate(ANIO = as.numeric(substr(PERIODO, 1, 4)),
             P3271 = case_when(
               P3271 == 1 ~ "Hombre",
               P3271 == 2 ~ "Mujer"),
             P3042 = factor(P3042, levels = c(1:13, 99), labels = etiquetas_P3042),
             P6090 = case_when(
               P6090 == 1 ~ "Si",
               P6090 == 2 ~ "No",
               P6090 == 9 ~ "No sabe, no informa"),
             P6160 = case_when(
               P6160 == 1 ~ "Si",
               P6160 == 2 ~ "No"),
             CLASE = case_when(
               CLASE == 1 ~ "Cabecera",
               CLASE == 2 ~ "Centros poblados y rural disperso"))
    
    fuerza <- fuerza |>
      mutate(P6240 = case_when( # Etiquetamos
        P6240 == 1 ~ "Trabajando",
        P6240 == 2 ~ "Buscando trabajo",
        P6240 == 3 ~ "Estudiando",
        P6240 == 4 ~ "Oficios del hogar",
        P6240 == 5 ~ "Incapacitado permanente para trabajar",
        P6240 == 6 ~ "Otra actividad"))
    
    ocupados <- ocupados |>
      mutate(OCI = case_when(OCI == 1 ~ "Ocupado"), # Etiquetamos
             P6430 = factor(P6430, levels = 1:8, labels = etiquetas_P6430))
    
    no_ocupados <- no_ocupados |>
      mutate(DSI = case_when(DSI == 1 ~ "Desocupado")) # Etiquetamos
    
    # VERIFICACIÓN 1: No debe haber duplicados en la llave de personas
    modulos <- list(caracteristicas = caracteristicas,
                    fuerza = fuerza,
                    no_ocupados = no_ocupados,
                    ocupados = ocupados)
    
    for (modulo in names(modulos)) {
      
      duplicados <- modulos[[modulo]] |>
        group_by(DIRECTORIO, SECUENCIA_P, ORDEN) |>
        summarise(n = n(), .groups = "drop")
      
      if (any(duplicados$n > 1)) {
        stop(paste0("Duplicado en el módulo de ", modulo, " (", mes, " ", anio, ")"))
      }
    }
    
    # Hacemos un pegue horizontal para tener una base por mes. Con
    # relationship = "one-to-one" R se detiene si algún pegue repite personas
    GEIH_mes <- caracteristicas |>
      left_join(fuerza, by = llave, relationship = "one-to-one") |>
      left_join(no_ocupados, by = llave, relationship = "one-to-one") |>
      left_join(ocupados, by = llave, relationship = "one-to-one")
    
    # VERIFICACIÓN 2: Ningún pegue debe aumentar el número de registros del
    # módulo base
    if (nrow(caracteristicas) != nrow(GEIH_mes)) {
      stop(paste0("Hay algún pegue que incrementa el número de observaciones (",
                  mes, " ", anio, ")"))
    }
    
    # VERIFICACIÓN 3 (1.2): la PET (15 años y más) debe ser la suma de
    # ocupados y no ocupados, y la fuerza de trabajo la suma de ocupados y
    # desocupados
    if (nrow(fuerza) != nrow(ocupados) + nrow(no_ocupados) |
        any(GEIH_mes$P6040[GEIH_mes$PET %in% 1] < 15) |
        sum(GEIH_mes$FT %in% 1) != sum(GEIH_mes$OCI %in% "Ocupado") +
        sum(GEIH_mes$DSI %in% "Desocupado")) {
      stop(paste0("La relación entre módulos no es la esperada (", mes, " ", anio, ")"))
    }
    
    # Guardamos la base del mes en la lista
    lista_GEIH[[paste(anio, mes)]] <- GEIH_mes
    
    # Eliminamos las bases a nivel mensual para quedarnos solo con la lista
    rm(GEIH_mes, caracteristicas, fuerza, no_ocupados, ocupados, duplicados,
       modulos)
  }
}

print("OK: no hay duplicados, ningún pegue aumentó las observaciones y la relación entre módulos se cumple")

# Realizamos un pegue vertical para obtener la base de la GEIH 2022 - 2026
GEIH <- bind_rows(lista_GEIH)
rm(lista_GEIH)

#========================== Guardar Base Consolidada =========================#

dir.create(file.path(ruta, "data", "procesada"), recursive = TRUE, showWarnings = FALSE)
write_parquet(GEIH, file.path(ruta, "data", "procesada", "geih_panel_2022_2026_clean.parquet"))