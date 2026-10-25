# =============================================================================

# Taller 2 #

# Angel David Ramirez Torres - 202112704
# Juan Mario Marengo Orozco - 200615120
# Aldemar Figueroa - 202021091

# Preparación

library(dplyr)         # Manejo de bases
library(readr)         # Importar bases
library(tidyr)         # Cambiar formato de las tablas (pivot)
library(ggplot2)       # Gráficos
library(openxlsx)      # Exportar tablas a Excel

# Ruta del taller
ruta <- "C:/Users/Adram/OneDrive - Universidad de los Andes/1maestria/R/Talleres-Rstudio/Trabajo-final-Rstudio"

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
                          "PT",
                          "PER", "P6100", "P6110") # Para construir informales

vars_fuerza <- c(llave, "PET", "FT", "FFT", "P6240")

vars_ocupados <- c(llave, "OCI", "RAMA2D_R4", "P6430", "INGLABO",
                   "OFICIO_C8", "P3045S1", "P3046", "P3069", "P6765", # Para
                   "P3065", "P3066", "P3067", "P3067S1", "P3067S2",   # construir
                   "P6775", "P3068", "P6450", "P6920", "P6930",       # informales
                   "P6940")

vars_no_ocupados <- c(llave, "DSI")

# Todas las variables se leen como números. En Ocupados, OFICIO_C8 y
# RAMA2D_R4 se leen como texto porque son códigos con ceros a la izquierda
# ("0210", "01") y los necesitamos así para la formalidad
tipos <- cols(.default = col_double())
tipos_ocupados <- cols(.default = col_double(),
                       OFICIO_C8 = col_character(),
                       RAMA2D_R4 = col_character())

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
    ruta_dinamica <- file.path(ruta, "data", "raw", as.character(anio), mes)
    
    # Importamos cada base leyendo solo las columnas que vamos a usar (1.3).
    # Así no cargamos las ~200 variables de Ocupados para luego borrarlas
    caracteristicas <- read_delim(file.path(ruta_dinamica, "Características generales, seguridad social en salud y educación.CSV"),
                                  delim = ";", col_select = all_of(vars_caracteristicas),
                                  col_types = tipos, progress = FALSE)
    fuerza <- read_delim(file.path(ruta_dinamica, "Fuerza de trabajo.CSV"),
                         delim = ";", col_select = all_of(vars_fuerza),
                         col_types = tipos, progress = FALSE)
    no_ocupados <- read_delim(file.path(ruta_dinamica, "No ocupados.CSV"),
                              delim = ";", col_select = all_of(vars_no_ocupados),
                              col_types = tipos, progress = FALSE)
    ocupados <- read_delim(file.path(ruta_dinamica, "Ocupados.CSV"),
                           delim = ";", col_select = all_of(vars_ocupados),
                           col_types = tipos_ocupados, progress = FALSE)
    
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

# Realizamos un pegue vertical para obtener la base de la GEIH 2023 - 2024
GEIH <- bind_rows(lista_GEIH)
rm(lista_GEIH)

#========================== Guardar Base Consolidada =========================#

# Exportar la base consolidada a CSV
write_csv(GEIH, file.path(ruta, "data", "procesada", "geih_panel_2022_2026_clean.csv"))



















# Evidencia de que el manejo de los datos es eficiente (1.1)
Sys.time() - inicio                     # Tiempo del loop
format(object.size(GEIH), units = "MB") # Tamaño de la base final
dim(GEIH)                               # Filas y columnas

# Comparamos leer un mes de Ocupados completo con read.csv contra leer solo
# las columnas que usamos
ruta_prueba <- file.path(ruta, "GEIH_2024", "enero", "Ocupados.CSV")
t_completo <- system.time(ocupados_completo <- read.csv(ruta_prueba, sep = ";"))
t_columnas <- system.time(ocupados_columnas <- read_delim(ruta_prueba, delim = ";",
                                                          col_select = all_of(vars_ocupados),
                                                          col_types = tipos_ocupados, progress = FALSE))

eficiencia <- data.frame(lectura = c("read.csv completo", "read_delim con col_select"),
                         columnas = c(ncol(ocupados_completo), ncol(ocupados_columnas)),
                         tamano_MB = c(object.size(ocupados_completo),
                                       object.size(ocupados_columnas)) / 1024^2,
                         segundos = c(t_completo[["elapsed"]], t_columnas[["elapsed"]]))
eficiencia

write.xlsx(eficiencia, file.path(ruta_outputs, "1_1_eficiencia.xlsx"))

rm(ruta_prueba, t_completo, t_columnas, ocupados_completo, ocupados_columnas, inicio)

#============================= Ejercicio 1.2 =================================#

# Tabla con el número de observaciones por módulo y mes para el 2024, con una
# fila con el total del año
observaciones_GEIH <- bind_rows(lista_obs_GEIH) |>
  filter(año == 2024)

total_2024 <- data.frame(año = 2024,
                         mes = "Total",
                         caracteristicas = sum(observaciones_GEIH$caracteristicas),
                         fuerza = sum(observaciones_GEIH$fuerza),
                         ocupados = sum(observaciones_GEIH$ocupados),
                         no_ocupados = sum(observaciones_GEIH$no_ocupados))

observaciones_GEIH <- bind_rows(observaciones_GEIH, total_2024)
observaciones_GEIH

write.xlsx(observaciones_GEIH, file.path(ruta_outputs, "1_2_observaciones_2024.xlsx"))

# Eliminamos los objetos que ya utilizamos
rm(lista_obs_GEIH, total_2024)

#============================= Ejercicio 1.3 =================================#

# Verificamos que la base tenga únicamente las variables de los literales a)
# a e) y ANIO: no debe faltar ni sobrar ninguna
vars_esperadas <- unique(c(vars_caracteristicas, vars_fuerza, vars_ocupados,
                           vars_no_ocupados, "ANIO"))

if (length(setdiff(vars_esperadas, names(GEIH))) > 0 |
    length(setdiff(names(GEIH), vars_esperadas)) > 0) {
  stop("La base no tiene exactamente las variables esperadas")
} else {
  print(paste("OK: la base tiene las", length(vars_esperadas), "variables esperadas"))
}

#============================= Ejercicio 1.4 =================================#

# a. Construcción de la base de la EMICRON ===================================#

ruta_emicron <- file.path(ruta, "EMICRON_2024")

# Importamos las bases de la encuesta EMICRON
# Estas bases están separadas por "," las de la GEIH por ";"
# guess_max hace que readr revise todas las filas antes de decidir el tipo de
# cada columna
caracteristicas <- read_csv(file.path(ruta_emicron, "Módulo de características del micronegocio.csv"),
                            guess_max = 100000, show_col_types = FALSE)
identificacion <- read_csv(file.path(ruta_emicron, "Módulo de identificación.csv"),
                           guess_max = 100000, show_col_types = FALSE)
inclusion <- read_csv(file.path(ruta_emicron, "Módulo de inclusión financiera.csv"),
                      guess_max = 100000, show_col_types = FALSE)
ventas_ingresos <- read_csv(file.path(ruta_emicron, "Módulo de ventas o ingresos.csv"),
                            guess_max = 100000, show_col_types = FALSE)

# Establecemos una lista con los módulos del EMICRON para análisis posteriores
bases <- list(caracteristicas = caracteristicas,
              identificacion = identificacion,
              inclusion = inclusion,
              ventas_ingresos = ventas_ingresos)

sapply(bases, nrow) # Todos los módulos tienen el mismo número de registros

# Queremos encontrar la proporción de variables con menos de 40% de NAs en
# cada base
lista_na_ncol <- list() # En esta lista se guardarán los resultados

for (base in names(bases)) {
  print(colSums(is.na(bases[[base]]))) # Cuantos NAs hay por variable
  numero_col <- ncol(bases[[base]])
  col_mas_40 <- sum(colMeans(is.na(bases[[base]])) > 0.4)
  lista_na_ncol[[base]] <- (numero_col - col_mas_40) / numero_col
}

lista_na_ncol # Vemos los resultados. Muchos NA vienen de los saltos del
# cuestionario, no son errores

# VERIFICACIÓN 1: Verificar que no haya duplicados
for (base in names(bases)) {
  
  duplicados <- bases[[base]] |>
    group_by(DIRECTORIO, SECUENCIA_P, SECUENCIA_ENCUESTA) |>
    summarise(n = n(), .groups = "drop")
  
  if (any(duplicados$n > 1)) {
    stop(paste0("Duplicado en el módulo de ", base))
  } else {print("OK")}
} # NO hay duplicados en las bases

# Realizamos un pegue horizontal usando DIRECTORIO, SECUENCIA_P, y
# SECUENCIA_ENCUESTA como llaves
llave_emicron <- c("DIRECTORIO", "SECUENCIA_P", "SECUENCIA_ENCUESTA")

EMICRON <- caracteristicas |>
  left_join(identificacion, by = llave_emicron, relationship = "one-to-one") |>
  left_join(inclusion, by = llave_emicron, relationship = "one-to-one") |>
  left_join(ventas_ingresos, by = llave_emicron, relationship = "one-to-one")

# VERIFICACIÓN 2: Ningún pegue debe aumentar el número de registros del
# módulo base
if (nrow(caracteristicas) == nrow(EMICRON)) {
  print("OK")
} else {stop("Hay algún pegue que incrementa el número de observaciones")}

# Hay 4 variables que están en los 4 módulos adicional a las variables llave
# verificamos que todas son iguales y dejamos solo una de cada una
COD_DEPTO <- c("COD_DEPTO.x.x", "COD_DEPTO.y", "COD_DEPTO.y.y")
for (i in COD_DEPTO) {
  if (any(EMICRON[[i]] != EMICRON$COD_DEPTO.x, na.rm = TRUE)) {
    stop(paste0("La variable", " ", i, " ", "no concuerda"))
  } else {print("OK")}
}

CLASE_TE <- c("CLASE_TE.x.x", "CLASE_TE.y", "CLASE_TE.y.y")
for (i in CLASE_TE) {
  if (any(EMICRON[[i]] != EMICRON$CLASE_TE.x, na.rm = TRUE)) {
    stop(paste0("La variable", " ", i, " ", "no concuerda"))
  } else {print("OK")}
}

AREA <- c("AREA.x.x", "AREA.y", "AREA.y.y")
for (i in AREA) {
  if (any(EMICRON[[i]] != EMICRON$AREA.x, na.rm = TRUE)) {
    stop(paste0("La variable", " ", i, " ", "no concuerda"))
  } else {print("OK")}
}

F_EXP <- c("F_EXP.x.x", "F_EXP.y", "F_EXP.y.y")
for (i in F_EXP) {
  if (any(EMICRON[[i]] != EMICRON$F_EXP.x, na.rm = TRUE)) {
    stop(paste0("La variable", " ", i, " ", "no concuerda"))
  } else {print("OK")}
}

# Eliminamos los objetos que ya no vamos a utilizar
rm(bases, caracteristicas, duplicados, identificacion, inclusion, lista_na_ncol,
   ventas_ingresos, COD_DEPTO, CLASE_TE, AREA, F_EXP)

# Eliminamos las variables adicionales y renombramos
EMICRON <- EMICRON |>
  select(-c("COD_DEPTO.x.x", "COD_DEPTO.y", "COD_DEPTO.y.y", # Eliminamos
            "CLASE_TE.x.x", "CLASE_TE.y", "CLASE_TE.y.y",
            "AREA.x.x", "AREA.y", "AREA.y.y",
            "F_EXP.x.x", "F_EXP.y", "F_EXP.y.y")) |>
  rename(COD_DEPTO = COD_DEPTO.x, # Renombramos
         CLASE_TE = CLASE_TE.x,
         AREA = AREA.x,
         F_EXP = F_EXP.x)

# Pasamos MES_REF a número para poder compararlo con MES de la GEIH
EMICRON <- EMICRON |>
  mutate(MES_REF_NUM = case_when(
    MES_REF == "ENERO"      ~ 1,
    MES_REF == "FEBRERO"    ~ 2,
    MES_REF == "MARZO"      ~ 3,
    MES_REF == "ABRIL"      ~ 4,
    MES_REF == "MAYO"       ~ 5,
    MES_REF == "JUNIO"      ~ 6,
    MES_REF == "JULIO"      ~ 7,
    MES_REF == "AGOSTO"     ~ 8,
    MES_REF == "SEPTIEMBRE" ~ 9,
    MES_REF == "OCTUBRE"    ~ 10,
    MES_REF == "NOVIEMBRE"  ~ 11,
    MES_REF == "DICIEMBRE"  ~ 12))

# c. Determinación de la llave y análisis del período de referencia ==========#

# Distribución de la variable ORDEN en la GEIH
hist_orden <- ggplot(GEIH, aes(x = ORDEN)) + geom_histogram(bins = 10)
hist_orden

summary(GEIH$ORDEN) # Estadísticas descriptivas de ORDEN

# Distribución de la variable SECUENCIA_ENCUESTA de la base EMICRON
hist_sec_enc <- ggplot(EMICRON, aes(x = SECUENCIA_ENCUESTA)) + geom_histogram(bins = 10)
hist_sec_enc

summary(EMICRON$SECUENCIA_ENCUESTA) # Estadísticas descriptivas de SECUENCIA_ENCUESTA

# Frecuencias de SECUENCIA_ENCUESTA: baja como ORDEN (1, 2, 3...), lo que
# indica que identifica personas y no negocios
frecuencias_sec_enc <- EMICRON |>
  count(SECUENCIA_ENCUESTA, name = "Frecuencia") |>
  mutate(Porcentaje = round(Frecuencia / sum(Frecuencia) * 100, 2))
frecuencias_sec_enc

write.xlsx(frecuencias_sec_enc, file.path(ruta_outputs, "1_4c_frecuencias_secuencia_encuesta.xlsx"))

# Valor máximo de orden por cada combinación de directorio y secuencia_p
hogares_orden <- GEIH |>
  group_by(DIRECTORIO, SECUENCIA_P) |>
  summarise(max_p_geih = max(ORDEN), .groups = "drop")

# Valores únicos de secuencia_encuesta por cada combinación de directorio y secuencia_p
hogares_sec_en <- EMICRON |>
  group_by(DIRECTORIO, SECUENCIA_P) |>
  summarise(personas_emicron = length(unique(SECUENCIA_ENCUESTA)),
            max_p_emicron = max(SECUENCIA_ENCUESTA), .groups = "drop")

# Juntamos las bases agrupadas por DIRECTORIO y SECUENCIA_P para revisar a nivel
# de hogar cuántas personas están en cada base de datos
hogares_join <- hogares_orden |>
  left_join(hogares_sec_en, by = c("DIRECTORIO", "SECUENCIA_P")) |>
  filter(!is.na(personas_emicron)) |>
  mutate(mayor = max_p_geih >= personas_emicron)

# Si SECUENCIA_ENCUESTA identifica el orden que la persona posee en la GEIH
# no debe haber más cantidad de personas por hogar en EMICRON que en la GEIH y
# el número máximo de esta variable no puede ser mayor al máximo de ORDEN.
# Basta con que falle una de las dos para descartarlo
if (any(hogares_join$mayor == FALSE) |                           # Número de personas
    any(hogares_join$max_p_emicron > hogares_join$max_p_geih)) { # Número max
  print("Hay un hogar con más personas en EMICRON")
} else {
  print("La variable SECUENCIA_ENCUESTA es un subconjunto de la variable ORDEN")
}

# Además, cada registro de la EMICRON debe existir como persona en la GEIH
# si tomamos SECUENCIA_ENCUESTA como ORDEN
existe <- EMICRON |>
  select(DIRECTORIO, SECUENCIA_P, ORDEN = SECUENCIA_ENCUESTA) |>
  left_join(GEIH |> select(DIRECTORIO, SECUENCIA_P, ORDEN, MES),
            by = c("DIRECTORIO", "SECUENCIA_P", "ORDEN"), relationship = "one-to-one")

paste0("Registros de la EMICRON que existen en la GEIH 2023-2024: ",
       round(mean(!is.na(existe$MES)) * 100, 2), " %")

# SECUENCIA_ENCUESTA me está diciendo a qué persona dentro del hogar de la GEIH
# se le aplicó la encuesta EMICRON

# Queremos encontrar la relación entre MES y MES_REF
mes_geih <- GEIH |> # Filtramos variables de interés de la base de la GEIH
  select(DIRECTORIO, SECUENCIA_P, ORDEN, ANIO, MES)

mes_emicron <- EMICRON |> # Filtramos variables de interés de EMICRON
  select(DIRECTORIO, SECUENCIA_P, SECUENCIA_ENCUESTA, MES_REF_NUM) |>
  rename(ORDEN = SECUENCIA_ENCUESTA) # Cambiamos el nombre de la variable para el pegue

# Juntamos las bases partiendo de la EMICRON. Para comparar los meses tenemos
# en cuenta el año: MES_REF es de 2024 y la entrevista de la GEIH puede ser de
# 2023, así diciembre de 2023 frente a enero de 2024 es un mes adelante
mes_join <- mes_emicron |>
  left_join(mes_geih, by = c("DIRECTORIO", "SECUENCIA_P", "ORDEN"),
            relationship = "one-to-one") |>
  mutate(diferencia = (2024 * 12 + MES_REF_NUM) - (ANIO * 12 + MES),
         posicion = case_when(
           diferencia == 0  ~ "Mismo mes",
           diferencia == -1 ~ "Un mes atrás",
           diferencia == 1  ~ "Un mes adelante",
           TRUE             ~ "Otra diferencia"))

# Queremos saber cual es la posición que más se repite
relacion_mes <- mes_join |>
  count(posicion, name = "Frecuencia") |>
  mutate(Porcentaje = round(Frecuencia / sum(Frecuencia) * 100, 2))
relacion_mes
# El 100% está un mes adelante: MES_REF es el mes siguiente al MES de la GEIH

write.xlsx(relacion_mes, file.path(ruta_outputs, "1_4c_relacion_mes.xlsx"))

rm(hogares_join, hogares_orden, hogares_sec_en, mes_emicron, mes_geih,
   mes_join, existe, frecuencias_sec_enc) # Eliminamos lo que no se usará

# d. Pegue de las dos encuestas ==============================================#

# Cambiamos el nombre de la variable para el pegue
EMICRON <- EMICRON |>
  rename(ORDEN = SECUENCIA_ENCUESTA)

# Filtramos la GEIH para el 2024 y marcamos sus registros para saber cuáles
# encuentran pareja
GEIH_2024 <- GEIH |>
  filter(ANIO == 2024) |>
  mutate(en_geih = 1)

# Realizamos el pegue horizontal partiendo de la EMICRON
base_micro <- EMICRON |>
  left_join(GEIH_2024, by = c("DIRECTORIO", "SECUENCIA_P", "ORDEN"),
            relationship = "one-to-one", suffix = c("_EMICRON", "_GEIH"))

# Verificamos que el número de observaciones de EMICRON no cambie con el pegue
if (nrow(base_micro) != nrow(EMICRON)) {
  stop("El pegue cambió el número de observaciones de EMICRON")
} else {
  print("No hubo alteraciones en el número de observaciones de EMICRON en el pegue")
}

# Número y porcentaje de registros de la EMICRON que encontraron contraparte
emparejados <- sum(base_micro$en_geih, na.rm = TRUE)
paste0("Registros de la EMICRON con contraparte en la GEIH 2024: ", emparejados,
       " de ", nrow(EMICRON), " (", round(emparejados / nrow(EMICRON) * 100, 2), " %)")

# Sospechamos que los que no tienen pareja fueron encuestados por la GEIH en 2023
eliminados <- EMICRON |>
  inner_join(GEIH |> filter(ANIO == 2023) |> select(DIRECTORIO, SECUENCIA_P, ORDEN),
             by = c("DIRECTORIO", "SECUENCIA_P", "ORDEN"), relationship = "one-to-one")

if (nrow(eliminados) + emparejados == nrow(EMICRON)) {
  print("Los registros sin pareja corresponden a personas que se encuestaron en la GEIH en 2023")
} else {print("Los registros sin pareja NO se explican solo por la GEIH 2023")}

# Porcentaje de registros con contraparte descontando los de la GEIH 2023
registros_contraparte <- emparejados / (nrow(EMICRON) - nrow(eliminados)) * 100
paste0("El porcentaje de registros de la EMICRON que encontraron contraparte en la GEIH, descontando los de 2023, es ",
       round(registros_contraparte, 2), " %")

# No eliminamos GEIH ni EMICRON porque las usamos en los puntos 2, 3 y 4
rm(GEIH_2024, registros_contraparte)

# e. Validación de la calidad del pegue ======================================#

validacion <- base_micro |>
  filter(en_geih == 1) |> # Filtramos para las observaciones con pareja
  select(P35, P3271, P241, P6040, CLASE_TE, CLASE) |>
  rename(s_emicron = P35, s_geih = P3271, # Cambiamos los nombres por facilidad
         edad_emicron = P241, edad_geih = P6040,
         clase_emicron = CLASE_TE, clase_geih = CLASE) |>
  mutate(s_emicron = case_when( # Cambiamos las clases para concordancia
    s_emicron == 1 ~ "Hombre",
    s_emicron == 2 ~ "Mujer"),
    clase_emicron = case_when(
      clase_emicron == 1 ~ "Cabecera",
      clase_emicron == 2 ~ "Centros poblados y rural disperso")) |>
  # Creamos las variables para saber si hay coincidencia
  mutate(coincidencia_sexo = ifelse(s_emicron == s_geih, 1, 0),
         coincidencia_edad = ifelse(edad_emicron == edad_geih, 1, 0),
         coincidencia_clase = ifelse(clase_emicron == clase_geih, 1, 0))

# Observamos que no hayan valores faltantes
colSums(is.na(validacion))

# Construimos los porcentajes de coincidencia en las 3 categorías
porcentajes_validacion <- data.frame(sexo = (sum(validacion$coincidencia_sexo)/nrow(validacion))*100,
                                     edad = (sum(validacion$coincidencia_edad)/nrow(validacion))*100,
                                     clase = (sum(validacion$coincidencia_clase)/nrow(validacion))*100)
porcentajes_validacion # En edad NO hay coincidencia perfecta

write.xlsx(porcentajes_validacion, file.path(ruta_outputs, "1_4e_validacion.xlsx"))

# Traemos las variables que no coinciden
error <- validacion |>
  filter(coincidencia_edad == 0)
error
# Solo es una observación, en EMICRON tiene un valor de 99 años y en la GEIH
# 69. Sexo y clase coinciden, así que es la misma persona; parece un error de
# digitación y no la eliminamos

rm(error, validacion, porcentajes_validacion)

# f. Auditoría del pegue =====================================================#

# Tabla de auditoría por mes de referencia de la EMICRON
auditoria <- base_micro |>
  group_by(MES_REF_NUM, MES_REF) |>
  summarise(registros_emicron = n(),
            emparejados = sum(en_geih, na.rm = TRUE),
            .groups = "drop") |>
  mutate(pct_correspondencia = round(emparejados / registros_emicron * 100, 2),
         no_emparejados = registros_emicron - emparejados)

# Agregamos el total
auditoria <- bind_rows(auditoria,
                       data.frame(MES_REF = "TOTAL",
                                  registros_emicron = sum(auditoria$registros_emicron),
                                  emparejados = sum(auditoria$emparejados),
                                  no_emparejados = sum(auditoria$no_emparejados))) |>
  mutate(pct_correspondencia = round(emparejados / registros_emicron * 100, 2)) |>
  select(MES_REF, registros_emicron, emparejados, pct_correspondencia, no_emparejados)
auditoria

write.xlsx(auditoria, file.path(ruta_outputs, "1_4f_auditoria_pegue.xlsx"))

# Los que no tienen pareja son todos de enero: como MES_REF es el mes
# siguiente al de la GEIH, los de enero de 2024 se encuestaron en la GEIH de
# diciembre de 2023, que no está en los archivos de 2024
table(base_micro$MES_REF[is.na(base_micro$en_geih)])
paste0("No emparejados: ", nrow(EMICRON) - emparejados, " (",
       round((nrow(EMICRON) - emparejados) / nrow(EMICRON) * 100, 2),
       " %), encontrados en la GEIH de diciembre de 2023: ", nrow(eliminados))

# Así, base_micro cubre las entrevistas de la GEIH de enero a noviembre de 2024
# (meses de referencia de la EMICRON de febrero a diciembre)

rm(eliminados, emparejados)

# g. Interpretación ==========================================================#

# Posición ocupacional en la GEIH de los propietarios de micronegocios, en
# registros y expandida con F_EXP (factor de la EMICRON)
posicion_propietarios <- base_micro |>
  filter(en_geih == 1) |>
  group_by(P6430) |>
  summarise(registros = n(),
            micronegocios = sum(F_EXP), .groups = "drop") |>
  mutate(pct_registros = round(registros / sum(registros) * 100, 2),
         pct_expandido = round(micronegocios / sum(micronegocios) * 100, 2)) |>
  arrange(desc(registros))
posicion_propietarios

write.xlsx(posicion_propietarios, file.path(ruta_outputs, "1_4g_posicion_propietarios.xlsx"))

fuente_geih <- "Fuente: elaboración propia con base en DANE, Gran Encuesta Integrada de Hogares (GEIH)."

#====== 2: CONSTRUCCIÓN DE PRINCIPALES INDICADORES DEL MERCADO LABORAL =======#
#=============================================================================#

#============================= Ejercicio 2.1 =================================#

# Definiciones del DANE:
#   TGP = Fuerza de trabajo / PET * 100
#   TO  = Ocupados / PET * 100
#   TD  = Desocupados / Fuerza de trabajo * 100
# Como un trimestre es el promedio de 3 meses, expandimos con FEX_C18 / 3

# Creamos la variable de trimestre
GEIH <- GEIH |>
  mutate(TRIMESTRE = case_when(
    MES %in% 1:3   ~ "Ene-Mar",
    MES %in% 4:6   ~ "Abr-Jun",
    MES %in% 7:9   ~ "Jul-Sep",
    MES %in% 10:12 ~ "Oct-Dic"))

# Orden de los trimestres para las columnas y el gráfico
orden_trimestres <- paste(rep(c("Ene-Mar", "Abr-Jun", "Jul-Sep", "Oct-Dic"), 2),
                          rep(c(2023, 2024), each = 4))

# Calculamos las poblaciones expandidas y las tasas por sexo y trimestre
indicadores <- GEIH |>
  group_by(P3271, ANIO, TRIMESTRE) |>
  summarise(poblacion_total = sum(FEX_C18[PT %in% 1]) / 3,
            pet             = sum(FEX_C18[PET %in% 1]) / 3,
            fuerza_trabajo  = sum(FEX_C18[FT %in% 1]) / 3,
            ocupados        = sum(FEX_C18[OCI %in% "Ocupado"]) / 3,
            desocupados     = sum(FEX_C18[DSI %in% "Desocupado"]) / 3,
            .groups = "drop") |>
  mutate(TGP = fuerza_trabajo / pet * 100,
         TO  = ocupados / pet * 100,
         TD  = desocupados / fuerza_trabajo * 100,
         periodo = factor(paste(TRIMESTRE, ANIO), levels = orden_trimestres))

# VERIFICACIÓN: la fuerza de trabajo debe ser la suma de ocupados y desocupados
if (any(abs(indicadores$fuerza_trabajo - (indicadores$ocupados + indicadores$desocupados)) > 0.001)) {
  stop("La fuerza de trabajo no es igual a ocupados + desocupados")
} else {
  print("OK: fuerza de trabajo = ocupados + desocupados en todos los trimestres")
}

# Armamos la tabla para hombres: indicadores en las filas y trimestres en las
# columnas. Las tasas van en % y las poblaciones en miles, como el DANE
tasas_hombres <- indicadores |>
  filter(P3271 == "Hombre") |>
  arrange(periodo) |>
  mutate(poblacion_total = poblacion_total / 1000, # Poblaciones en miles
         pet = pet / 1000,
         fuerza_trabajo = fuerza_trabajo / 1000,
         ocupados = ocupados / 1000,
         desocupados = desocupados / 1000) |>
  select(periodo,
         "Tasa global de participación (TGP)" = TGP,
         "Tasa de ocupación (TO)" = TO,
         "Tasa de desempleo (TD)" = TD,
         "Población total" = poblacion_total,
         "Población en edad de trabajar (PET)" = pet,
         "Fuerza de trabajo" = fuerza_trabajo,
         "Población ocupada" = ocupados,
         "Población desocupada" = desocupados) |>
  pivot_longer(-periodo, names_to = "Tasas (%) y poblaciones (miles)", values_to = "valor") |>
  mutate(valor = round(valor, 1)) |>
  pivot_wider(names_from = periodo, values_from = valor)

# Lo mismo para mujeres
tasas_mujeres <- indicadores |>
  filter(P3271 == "Mujer") |>
  arrange(periodo) |>
  mutate(poblacion_total = poblacion_total / 1000, # Poblaciones en miles
         pet = pet / 1000,
         fuerza_trabajo = fuerza_trabajo / 1000,
         ocupados = ocupados / 1000,
         desocupados = desocupados / 1000) |>
  select(periodo,
         "Tasa global de participación (TGP)" = TGP,
         "Tasa de ocupación (TO)" = TO,
         "Tasa de desempleo (TD)" = TD,
         "Población total" = poblacion_total,
         "Población en edad de trabajar (PET)" = pet,
         "Fuerza de trabajo" = fuerza_trabajo,
         "Población ocupada" = ocupados,
         "Población desocupada" = desocupados) |>
  pivot_longer(-periodo, names_to = "Tasas (%) y poblaciones (miles)", values_to = "valor") |>
  mutate(valor = round(valor, 1)) |>
  pivot_wider(names_from = periodo, values_from = valor)

tasas_hombres
tasas_mujeres

# Exportamos las tablas en excel
write.xlsx(tasas_hombres, file.path(ruta_outputs, "2_1_tasas_hombres.xlsx"))
write.xlsx(tasas_mujeres, file.path(ruta_outputs, "2_1_tasas_mujeres.xlsx"))

# Las tasas y poblaciones de los 8 trimestres concuerdan con el anexo del DANE
# de mercado laboral según sexo (por ejemplo, oct-dic 2024: TD hombres 7,1 % y
# mujeres 11,2 %)

#============================= Ejercicio 2.2 =================================#

# Pasamos las tres tasas a formato largo para graficarlas
tasas_largo <- indicadores |>
  select(P3271, periodo, TGP, TO, TD) |>
  pivot_longer(c(TGP, TO, TD), names_to = "tasa", values_to = "valor") |>
  mutate(tasa = factor(tasa, levels = c("TGP", "TO", "TD"),
                       labels = c("Tasa global de participación (TGP)",
                                  "Tasa de ocupación (TO)",
                                  "Tasa de desempleo (TD)")),
         serie = paste(sub(" \\(.*", "", tasa), "-", P3271))

# Ordenamos las series para que la paleta "Paired" le dé a cada tasa un par de
# colores: claro para mujeres y oscuro para hombres
tasas_largo <- tasas_largo |>
  mutate(serie = factor(serie, levels = c(
    "Tasa global de participación - Mujer", "Tasa global de participación - Hombre",
    "Tasa de ocupación - Mujer", "Tasa de ocupación - Hombre",
    "Tasa de desempleo - Mujer", "Tasa de desempleo - Hombre")))

# Gráfico con un panel por tasa (cada uno con su escala) y una línea por sexo
grafico_tasas <- ggplot(tasas_largo, aes(x = periodo, y = valor, group = serie,
                                         color = serie, shape = tasa, linetype = P3271)) +
  geom_line(linewidth = 0.9) +
  geom_point(size = 2.6) +
  geom_text(aes(label = sprintf("%.1f", valor)), vjust = -0.9, size = 2.6,
            show.legend = FALSE) +
  facet_wrap(~ tasa, ncol = 1, scales = "free_y") +
  scale_color_brewer(palette = "Paired") +
  scale_y_continuous(expand = c(0.2, 0), labels = function(x) paste0(x, " %")) +
  labs(color = "Tasa y sexo", shape = "Tasa", linetype = "Sexo",
       title = "Tasas de participación, ocupación y desempleo según sexo",
       subtitle = "Total nacional, trimestres de 2023 y 2024 (%)",
       x = "Trimestre",
       y = "Porcentaje (%)",
       caption = paste0(fuente_geih, "\nDatos expandidos con FEX_C18 / 3 (promedio trimestral). ",
                        "TGP = fuerza de trabajo / PET; TO = ocupados / PET; ",
                        "TD = desocupados / fuerza de trabajo.")) +
  theme_bw() +
  theme(plot.title = element_text(face = "bold", size = 13),
        strip.text = element_text(face = "bold"),
        axis.text.x = element_text(angle = 45, hjust = 1),
        plot.caption = element_text(size = 7.5, hjust = 0))

grafico_tasas

ggsave(file.path(ruta_outputs, "2_2_tasas_sexo.png"), grafico_tasas,
       width = 7, height = 7, dpi = 300)

#============================= Ejercicio 2.3 =================================#

# Adaptamos a R el código de Stata del DANE para la informalidad (anexo de
# Empleo informal y seguridad social, hoja Código_STATA). EI = 1 es formal y
# EI = 0 es informal.
# Cada "replace X = valor if condición" de Stata lo escribimos como
# X = ifelse(condición, valor, X), en el mismo orden del DANE, porque cada
# línea puede sobrescribir a la anterior.
# En Stata un dato faltante es mayor que cualquier número (". >= 4" es
# verdadero), así que para comparar igual que el DANE cambiamos los NA por
# Inf en copias de las variables (las que empiezan por s_).

ocupados_13 <- GEIH |>
  filter(ANIO == 2024, MES %in% 10:12, OCI %in% "Ocupado") |>
  mutate(pos = as.integer(P6430), # Código de la posición ocupacional (1 a 8)
         OFICIO_C8_2D = as.numeric(substr(OFICIO_C8, 1, 2)),
         ANIOS = PER - 1,
         s_OFICIO = ifelse(is.na(OFICIO_C8_2D), Inf, OFICIO_C8_2D),
         s_P3045S1 = ifelse(is.na(P3045S1), Inf, P3045S1),
         s_P3046 = ifelse(is.na(P3046), Inf, P3046),
         s_P3069 = ifelse(is.na(P3069), Inf, P3069),
         s_P6765 = ifelse(is.na(P6765), Inf, P6765),
         s_P3065 = ifelse(is.na(P3065), Inf, P3065),
         s_P3066 = ifelse(is.na(P3066), Inf, P3066),
         s_P3067 = ifelse(is.na(P3067), Inf, P3067),
         s_P3067S1 = ifelse(is.na(P3067S1), Inf, P3067S1),
         s_P3067S2 = ifelse(is.na(P3067S2), Inf, P3067S2),
         s_P6775 = ifelse(is.na(P6775), Inf, P6775),
         s_P3068 = ifelse(is.na(P3068), Inf, P3068),
         s_P6100 = ifelse(is.na(P6100), Inf, P6100),
         s_P6110 = ifelse(is.na(P6110), Inf, P6110),
         s_P6450 = ifelse(is.na(P6450), Inf, P6450),
         s_P6920 = ifelse(is.na(P6920), Inf, P6920),
         s_P6930 = ifelse(is.na(P6930), Inf, P6930),
         s_P6940 = ifelse(is.na(P6940), Inf, P6940),
         rama_84_99 = RAMA2D_R4 %in% c("84", "99"),
         ind = pos %in% c(4, 5),                          # Independientes
         asal = pos %in% c(1, 7),                         # Asalariados particulares y jornaleros
         sin_neg = s_P6765 %in% c(1, 2, 3, 4, 5, 6, 8),   # Independientes sin negocio
         con_neg = s_P6765 == 7) |>                       # Independientes con negocio
  mutate(
    # SECTOR INFORMAL
    FORMAL = NA_real_,
    FORMAL = ifelse(pos %in% 6, 0, FORMAL),
    FORMAL = ifelse(rama_84_99, 1, FORMAL),
    FORMAL = ifelse(pos %in% 8, 0, FORMAL),
    # ASALARIADOS
    FORMAL = ifelse(pos %in% 2, 1, FORMAL),
    FORMAL = ifelse(asal & s_P3045S1 == 1, 1, FORMAL),
    FORMAL = ifelse(asal & s_P3045S1 %in% c(2, 9) & s_P3046 == 1, 1, FORMAL),
    FORMAL = ifelse(asal & s_P3045S1 %in% c(2, 9) & s_P3046 == 2, 0, FORMAL),
    FORMAL = ifelse(asal & s_P3045S1 %in% c(2, 9) & s_P3046 == 9 & s_P3069 >= 4, 1, FORMAL),
    FORMAL = ifelse(asal & s_P3045S1 %in% c(2, 9) & s_P3046 == 9 & s_P3069 <= 3, 0, FORMAL),
    # INDEPENDIENTES SIN NEGOCIO
    FORMAL = ifelse(ind & sin_neg & s_P3065 == 1, 1, FORMAL),
    FORMAL = ifelse(ind & sin_neg & s_P3065 %in% c(2, 9) & s_P3066 == 1, 1, FORMAL),
    FORMAL = ifelse(ind & sin_neg & s_P3065 %in% c(2, 9) & s_P3066 == 2, 0, FORMAL),
    FORMAL = ifelse(pos %in% 5 & sin_neg & s_P3065 %in% c(2, 9) & s_P3066 == 9 & s_P3069 >= 4, 1, FORMAL),
    FORMAL = ifelse(pos %in% 5 & sin_neg & s_P3065 %in% c(2, 9) & s_P3066 == 9 & s_P3069 <= 3, 0, FORMAL),
    FORMAL = ifelse(pos %in% 4 & sin_neg & s_P3065 %in% c(2, 9) & s_P3066 == 9 & s_OFICIO >= 0 & s_OFICIO <= 20, 1, FORMAL),
    FORMAL = ifelse(pos %in% 4 & sin_neg & s_P3065 %in% c(2, 9) & s_P3066 == 9 & s_OFICIO >= 21, 0, FORMAL),
    # CON NEGOCIO Y CON REGISTRO MERCANTIL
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
    # CON NEGOCIO Y SIN REGISTRO MERCANTIL
    FORMAL = ifelse(ind & con_neg & s_P3067 == 2 & s_P6775 == 1 & s_P3068 == 1, 1, FORMAL),
    FORMAL = ifelse(ind & con_neg & s_P3067 == 2 & s_P6775 == 1 & s_P3068 == 2, 0, FORMAL),
    FORMAL = ifelse(ind & con_neg & s_P3067 == 2 & s_P6775 == 3 & s_OFICIO >= 0 & s_OFICIO <= 20, 1, FORMAL),
    FORMAL = ifelse(ind & con_neg & s_P3067 == 2 & s_P6775 == 3 & s_OFICIO >= 21, 0, FORMAL),
    FORMAL = ifelse(ind & con_neg & s_P3067 == 2 & s_P6775 == 1 & s_P3068 %in% c(9, 3), 0, FORMAL), # El 3 reemplaza al 9 desde 2023
    FORMAL = ifelse(ind & con_neg & s_P3067 == 2 & s_P6775 == 2, 0, FORMAL),
    FORMAL = ifelse(pos %in% 5 & con_neg & s_P3067 == 2 & s_P6775 == 9 & s_P3069 >= 4, 1, FORMAL),
    FORMAL = ifelse(pos %in% 5 & con_neg & s_P3067 == 2 & s_P6775 == 9 & s_P3069 <= 3, 0, FORMAL),
    FORMAL = ifelse(pos %in% 4 & con_neg & s_P3067 == 2 & s_P6775 == 9 & s_OFICIO >= 0 & s_OFICIO <= 20, 1, FORMAL),
    FORMAL = ifelse(pos %in% 4 & con_neg & s_P3067 == 2 & s_P6775 == 9 & s_OFICIO >= 21, 0, FORMAL),
    # SALUD
    SALUD = 0,
    SALUD = ifelse(pos %in% c(1, 3, 7) & s_P6100 %in% c(1, 2) & s_P6110 %in% c(1, 2, 4), 1, SALUD),
    SALUD = ifelse(pos %in% c(1, 3, 7) & s_P6100 == 9 & s_P6450 == 2, 1, SALUD),
    SALUD = ifelse(pos %in% c(1, 3, 7) & s_P6110 == 9 & s_P6450 == 2, 1, SALUD),
    # PENSIÓN
    PENSION = 0,
    PENSION = ifelse(pos %in% c(1, 3, 7) & s_P6920 == 3, 1, PENSION),
    PENSION = ifelse(pos %in% c(1, 3, 7) & s_P6920 == 1 & s_P6930 %in% c(1, 2, 3) & s_P6940 %in% c(1, 3), 1, PENSION),
    # OCUPACIÓN INFORMAL
    EI = 0,
    EI = ifelse(pos %in% 2, 1, EI),
    EI = ifelse(ind, FORMAL, EI),
    EI = ifelse(pos %in% c(1, 2, 3, 7) & SALUD == 1 & PENSION == 1, 1, EI),
    EI = ifelse(ind & rama_84_99, 1, EI))

# Nos quedamos solo con las 13 ciudades y áreas metropolitanas (AREA):
# Medellín (05), Barranquilla (08), Bogotá (11), Cartagena (13), Manizales
# (17), Montería (23), Villavicencio (50), Pasto (52), Cúcuta (54), Pereira
# (66), Bucaramanga (68), Ibagué (73) y Cali (76). A diferencia del total
# nacional, este dominio no incluye las demás cabeceras ni la zona rural
ocupados_13 <- ocupados_13 |>
  filter(AREA %in% c(5, 8, 11, 13, 17, 23, 50, 52, 54, 66, 68, 73, 76))

# Verificamos que todos los ocupados quedaron clasificados
if (any(is.na(ocupados_13$EI))) {
  print(paste("Ocupados sin clasificar:", sum(is.na(ocupados_13$EI))))
} else {print("OK: todos los ocupados quedaron como formales o informales")}

# Comparamos con el DANE usando el trimestre oct-dic 2024 (FEX_C18 / 3), que
# es lo que publica el anexo. Coincide: hombres formal 3.486,4 mil e informal
# 2.581,9 mil; mujeres formal 2.953,8 mil e informal 2.173,3 mil
ocupados_13 |>
  group_by(P3271, EI) |>
  summarise(miles = round(sum(FEX_C18) / 3 / 1000, 1), .groups = "drop")

# Ocupados formales e informales en diciembre de 2024 por sexo (un solo mes,
# así que FEX_C18 no se divide)
formalidad_dic <- ocupados_13 |>
  filter(MES == 12) |>
  mutate(formalidad = ifelse(EI == 1, "Formal", "Informal")) |>
  group_by(P3271, formalidad) |>
  summarise(ocupados = sum(FEX_C18), .groups = "drop") |>
  group_by(P3271) |>
  mutate(porcentaje = ocupados / sum(ocupados) * 100) |>
  ungroup()
formalidad_dic

write.xlsx(formalidad_dic, file.path(ruta_outputs, "2_3_formalidad_13ciudades.xlsx"))

# Gráfico de torta, uno por sexo. Usamos el porcentaje para que las dos tortas
# queden completas
grafico_formalidad <- ggplot(formalidad_dic, aes(x = "", y = porcentaje, fill = formalidad)) +
  geom_bar(stat = "identity", width = 1, color = "white") +
  coord_polar("y") +
  geom_text(aes(label = paste0(sprintf("%.1f", porcentaje), " %\n(",
                               format(round(ocupados / 1000), big.mark = ".", decimal.mark = ","),
                               " mil)")),
            position = position_stack(vjust = 0.5), size = 4, color = "white",
            fontface = "bold") +
  facet_wrap(~ P3271) +
  scale_fill_brewer(palette = "Set1", name = "Ocupación") +
  labs(title = "Población ocupada según formalidad y sexo",
       subtitle = "Total 13 ciudades y áreas metropolitanas, diciembre de 2024",
       x = NULL, y = NULL,
       caption = paste(fuente_geih,
                       "\nFormalidad según la sintaxis oficial del DANE (EI).",
                       "Datos expandidos con FEX_C18 (mes de diciembre).")) +
  theme_void() +
  theme(plot.title = element_text(hjust = 0.5, face = "bold", size = 13),
        plot.subtitle = element_text(hjust = 0.5),
        strip.text = element_text(face = "bold", size = 12),
        plot.caption = element_text(size = 7.5, hjust = 0),
        legend.position = "bottom")

grafico_formalidad

ggsave(file.path(ruta_outputs, "2_3_formalidad_13ciudades.png"),
       grafico_formalidad, width = 7, height = 4.3, dpi = 300, bg = "white")

rm(ocupados_13) # Eliminamos lo que no se usará

#============================= Ejercicio 2.4 =================================#

# Filtramos los ocupados de enero de 2023
ocupados_ene23 <- GEIH |>
  filter(ANIO == 2023, MES == 1, OCI %in% "Ocupado")

# Total expandido por posición ocupacional para el total nacional
posicion_total <- ocupados_ene23 |>
  group_by(P6430) |>
  summarise(ocupados = sum(FEX_C18), .groups = "drop") |>
  mutate(grupo = "Total nacional")

# Lo mismo por sexo
posicion_sexo <- ocupados_ene23 |>
  group_by(P3271, P6430) |>
  summarise(ocupados = sum(FEX_C18), .groups = "drop") |>
  mutate(grupo = ifelse(P3271 == "Hombre", "Hombres", "Mujeres")) |>
  select(-P3271)

# Juntamos todo y calculamos la proporción dentro de cada grupo (suma 100 %)
posicion_ocupacional <- bind_rows(posicion_total, posicion_sexo) |>
  group_by(grupo) |>
  mutate(proporcion = ocupados / sum(ocupados) * 100) |>
  ungroup() |>
  mutate(grupo = factor(grupo, levels = c("Total nacional", "Hombres", "Mujeres")))

# Verificamos que sume 100 en cada grupo
tapply(posicion_ocupacional$proporcion, posicion_ocupacional$grupo, sum)

# Ordenamos las posiciones de mayor a menor según el total nacional
posicion_total_orden <- posicion_ocupacional |>
  filter(grupo == "Total nacional") |>
  arrange(proporcion)
orden_posiciones <- as.character(posicion_total_orden$P6430)

posicion_ocupacional <- posicion_ocupacional |>
  mutate(P6430 = factor(as.character(P6430), levels = orden_posiciones)) |>
  arrange(grupo, desc(proporcion))
posicion_ocupacional

write.xlsx(posicion_ocupacional, file.path(ruta_outputs, "2_4_posicion_nacional.xlsx"))

# Cuánto suman cuenta propia y patrones (para el documento)
posicion_ocupacional |>
  filter(P6430 %in% c("Trabajador por cuenta propia", "Patrón o empleador")) |>
  group_by(grupo) |>
  summarise(cuenta_propia_y_patrones = sum(proporcion))

# Gráfico de barras horizontales con los tres grupos
grafico_posicion <- ggplot(posicion_ocupacional, aes(x = proporcion, y = P6430, fill = grupo)) +
  geom_bar(stat = "identity", width = 0.75) +
  geom_text(aes(label = paste0(sprintf("%.1f", proporcion), " %")), hjust = -0.15, size = 3) +
  facet_wrap(~ grupo, nrow = 1) +
  scale_fill_brewer(palette = "Dark2", name = "Grupo") +
  scale_x_continuous(limits = c(0, 60), labels = function(x) paste0(x, " %")) +
  labs(title = "Distribución de la población ocupada según posición ocupacional",
       subtitle = "Total nacional y por sexo, enero de 2023 (% de los ocupados de cada grupo)",
       x = "Porcentaje de ocupados (%)",
       y = "Posición ocupacional",
       caption = paste(fuente_geih, "\nDatos expandidos con FEX_C18 (enero de 2023).",
                       "Las proporciones suman 100 % dentro de cada grupo.")) +
  theme_bw() +
  theme(plot.title = element_text(face = "bold", size = 13),
        strip.text = element_text(face = "bold"),
        legend.position = "bottom",
        plot.caption = element_text(size = 7.5, hjust = 0))

grafico_posicion

ggsave(file.path(ruta_outputs, "2_4_posicion_nacional.png"), grafico_posicion,
       width = 9.5, height = 4.5, dpi = 300)

rm(ocupados_ene23, posicion_total, posicion_sexo, orden_posiciones, posicion_total_orden)

fuente_emicron <- "Fuente: elaboración propia con base en DANE, Encuesta de Micronegocios (EMICRON) 2024."

# Nombres de las ramas de actividad. Los comprobamos comparando el porcentaje
# de cada código con el que publica el DANE en el boletín de la EMICRON 2024:
# coinciden las 12 ramas. El código 13 son 4 registros sin rama
ramas12 <- c("01" = "Agricultura, ganadería, silvicultura y pesca",
             "02" = "Explotación de minas y canteras",
             "03" = "Industria manufacturera",
             "04" = "Construcción",
             "05" = "Comercio y reparación de vehículos",
             "06" = "Transporte y almacenamiento",
             "07" = "Alojamiento y servicios de comida",
             "08" = "Información y comunicaciones",
             "09" = "Act. financieras, inmobiliarias, profesionales y administrativas",
             "10" = "Educación",
             "11" = "Salud humana y asistencia social",
             "12" = "Act. artísticas, de entretenimiento y otros servicios",
             "13" = "No informa")

# GRUPOS4 junta las 12 ramas en 4 (01 = ramas 01 y 02; 02 = rama 03;
# 03 = rama 05; 04 = las demás, incluida construcción)
ramas4 <- c("01" = "Agropecuario y minería",
            "02" = "Industria manufacturera",
            "03" = "Comercio",
            "04" = "Servicios (incluye construcción)",
            "05" = "No informa")

EMICRON <- EMICRON |>
  mutate(rama12 = unname(ramas12[GRUPOS12]),
         rama4 = unname(ramas4[GRUPOS4]))

base_micro <- base_micro |>
  mutate(rama12 = unname(ramas12[GRUPOS12]),
         rama4 = unname(ramas4[GRUPOS4]))

#============= 3: Caracterización de micronegocios en Colombia ===============#
#=============================================================================#

#============================= Ejercicio 3.1 =================================#

# Todas las cifras se expanden con F_EXP, el factor anual de la EMICRON
total_micro <- sum(EMICRON$F_EXP)

# (i) Total de micronegocios
ind_total <- data.frame(indicador = "Total de micronegocios",
                        categoria = "Total nacional",
                        micronegocios = total_micro)

# (ii) Distribución por rama de actividad
ind_rama <- EMICRON |>
  group_by(categoria = rama12) |>
  summarise(micronegocios = sum(F_EXP), .groups = "drop") |>
  mutate(indicador = "Rama de actividad (GRUPOS12)") |>
  arrange(desc(micronegocios))

# (iii) Distribución por sexo del propietario (P35)
ind_sexo <- EMICRON |>
  mutate(categoria = ifelse(P35 == 1, "Hombre", "Mujer")) |>
  group_by(categoria) |>
  summarise(micronegocios = sum(F_EXP), .groups = "drop") |>
  mutate(indicador = "Sexo del propietario (P35)")

# (iv) Micronegocios con RUT (P1633)
ind_rut <- EMICRON |>
  mutate(categoria = ifelse(P1633 == 1, "Con RUT", "Sin RUT")) |>
  group_by(categoria) |>
  summarise(micronegocios = sum(F_EXP), .groups = "drop") |>
  mutate(indicador = "Registro Único Tributario (P1633)")

# (v) Micronegocios registrados en Cámara de Comercio (P1055)
ind_camara <- EMICRON |>
  mutate(categoria = ifelse(P1055 == 1, "Registrado", "No registrado")) |>
  group_by(categoria) |>
  summarise(micronegocios = sum(F_EXP), .groups = "drop") |>
  mutate(indicador = "Registro en Cámara de Comercio (P1055)")

# Cifras del boletín técnico de la EMICRON 2024 del DANE, para comparar
dane <- data.frame(
  categoria = c("Total nacional",
                "Comercio y reparación de vehículos",
                "Agricultura, ganadería, silvicultura y pesca",
                "Transporte y almacenamiento",
                "Industria manufacturera",
                "Act. artísticas, de entretenimiento y otros servicios",
                "Alojamiento y servicios de comida",
                "Construcción",
                "Act. financieras, inmobiliarias, profesionales y administrativas",
                "Salud humana y asistencia social",
                "Explotación de minas y canteras",
                "Educación",
                "Información y comunicaciones",
                "Hombre", "Mujer", "Con RUT", "Sin RUT", "No registrado"),
  dane = c(5297252, 23.9, 21.5, 11.9, 10.0, 9.7, 8.3, 5.7, 5.2, 1.3, 1.1, 0.9,
           0.6, 64.6, 35.4, 22.4, 77.6, 89.5))

# Juntamos todo en un solo data frame, con el porcentaje y la comparación con
# el DANE (para el total se compara el número; para lo demás, el porcentaje)
indicadores_micro <- bind_rows(ind_total, ind_rama, ind_sexo, ind_rut, ind_camara) |>
  mutate(porcentaje = round(micronegocios / total_micro * 100, 1),
         micronegocios = round(micronegocios)) |>
  select(indicador, categoria, micronegocios, porcentaje) |>
  left_join(dane, by = "categoria") |>
  mutate(diferencia_con_dane = ifelse(categoria == "Total nacional",
                                      micronegocios - dane, porcentaje - dane))
indicadores_micro

write.xlsx(indicadores_micro, file.path(ruta_outputs, "3_1_indicadores.xlsx"))

# VERIFICACIÓN: el total, el sexo y las ramas deben coincidir con el DANE
verificacion <- indicadores_micro |>
  filter(indicador %in% c("Total de micronegocios", "Rama de actividad (GRUPOS12)",
                          "Sexo del propietario (P35)"), !is.na(dane))

if (all(abs(verificacion$diferencia_con_dane) <= 0.1)) {
  print("OK: el total, el sexo y las ramas coinciden con el DANE")
} else {
  print("Hay diferencias con el DANE:")
  print(verificacion |> filter(abs(diferencia_con_dane) > 0.1))
}
# El total (5.297.252), el sexo, las 12 ramas y el RUT coinciden exactamente.
# En Cámara de Comercio da 89,7 % no registrado frente a 89,5 % del boletín.
# P1055 no tiene faltantes, así que la diferencia de 0,2 puntos no viene de
# los NA; puede ser una definición un poco distinta en el cuadro del DANE

rm(ind_total, ind_rama, ind_sexo, ind_rut, ind_camara, dane, verificacion)

#============================= Ejercicio 3.2 =================================#

# Formas de pago que acepta el micronegocio (1 = acepta, vacío = no). Los
# nombres los comprobamos con el cuadro H.1 del boletín del DANE
formas_pago <- c(P1764_1 = "Efectivo",
                 P1764_2 = "Cheque",
                 P1764_3 = "Transferencia bancaria\no pago por internet",
                 P1764_4 = "Facturas a 15, 30\no más días",
                 P1764_5 = "Tarjeta débito",
                 P1764_6 = "Tarjeta de crédito",
                 P1764_7 = "Otro")

# Para no repetir el mismo código siete veces, creamos una función que saca el
# porcentaje de micronegocios que acepta UNA forma de pago, por rama (GRUPOS4)
# y para el total nacional, y la aplicamos a las siete variables con lapply()
porcentaje_forma_pago <- function(variable) {
  nombre_forma <- formas_pago[[variable]]
  
  # Creamos una columna que dice si el micronegocio acepta esa forma de pago
  datos <- EMICRON
  datos$acepta <- datos[[variable]] %in% 1
  
  por_rama <- datos |>
    filter(rama4 != "No informa") |>
    group_by(rama = rama4) |>
    summarise(porcentaje = sum(F_EXP[acepta]) / sum(F_EXP) * 100,
              .groups = "drop")
  
  total <- datos |>
    summarise(porcentaje = sum(F_EXP[acepta]) / sum(F_EXP) * 100) |>
    mutate(rama = "Total nacional")
  
  bind_rows(total, por_rama) |>
    mutate(forma_pago = nombre_forma)
}

pagos_rama <- bind_rows(lapply(names(formas_pago), porcentaje_forma_pago))

# Tabla con una columna por rama
pagos_tabla <- pagos_rama |>
  mutate(porcentaje = round(porcentaje, 1)) |>
  pivot_wider(names_from = rama, values_from = porcentaje)
pagos_tabla

# Crédito (P1765) y ahorro (P3014) en el año anterior. No se le preguntan a
# todos los micronegocios (5.376 sin respuesta por el flujo del cuestionario),
# así que el porcentaje se saca sobre los que respondieron. Así da lo mismo
# que el DANE: el 85,8 % no solicitó crédito (14,2 % sí)
credito_ahorro <- bind_rows(EMICRON |> filter(rama4 != "No informa") |> mutate(rama = rama4),
                            EMICRON |> mutate(rama = "Total nacional")) |>
  group_by(rama) |>
  summarise(pct_solicito_credito = round(sum(F_EXP[P1765 %in% 1]) / sum(F_EXP[!is.na(P1765)]) * 100, 1),
            pct_ahorro = round(sum(F_EXP[P3014 %in% 1]) / sum(F_EXP[!is.na(P3014)]) * 100, 1),
            .groups = "drop")
credito_ahorro

write.xlsx(list("Formas de pago" = pagos_tabla, "Credito y ahorro" = credito_ahorro),
           file.path(ruta_outputs, "3_2_formas_pago.xlsx"))

# Gráfico de barras agrupadas: formas de pago ordenadas según el total
# nacional y una barra por rama
total_formas <- pagos_rama |>
  filter(rama == "Total nacional") |>
  arrange(desc(porcentaje))
orden_formas <- total_formas$forma_pago

datos_grafico <- pagos_rama |>
  filter(rama != "Total nacional") |>
  mutate(forma_pago = factor(forma_pago, levels = orden_formas),
         rama = factor(rama, levels = c("Agropecuario y minería", "Industria manufacturera",
                                        "Comercio", "Servicios (incluye construcción)")))

texto_credito <- paste0("Total nacional: ",
                        credito_ahorro$pct_solicito_credito[credito_ahorro$rama == "Total nacional"],
                        " % solicitó crédito y ",
                        credito_ahorro$pct_ahorro[credito_ahorro$rama == "Total nacional"],
                        " % ahorró el año anterior.")

grafico_pagos <- ggplot(datos_grafico, aes(x = forma_pago, y = porcentaje, fill = rama)) +
  geom_bar(stat = "identity", position = "dodge") +
  scale_fill_brewer(palette = "Set2", name = "Rama de actividad (GRUPOS4)") +
  scale_y_continuous(limits = c(0, 100), labels = function(x) paste0(x, " %")) +
  labs(title = "Formas de pago aceptadas por los micronegocios según rama de actividad",
       subtitle = paste0("Total nacional, 2024 (% de micronegocios de cada rama).\n", texto_credito),
       x = "Forma de pago",
       y = "Micronegocios que la aceptan (%)",
       caption = paste(fuente_emicron,
                       "\nDatos expandidos con F_EXP. Un micronegocio puede aceptar varias formas de pago.",
                       "Valores exactos en 3_2_formas_pago.xlsx.")) +
  theme_bw() +
  theme(plot.title = element_text(face = "bold", size = 13),
        legend.position = "right",
        axis.text.x = element_text(angle = 30, hjust = 1),
        plot.caption = element_text(size = 7.5, hjust = 0))

grafico_pagos

ggsave(file.path(ruta_outputs, "3_2_formas_pago.png"), grafico_pagos,
       width = 8.5, height = 5, dpi = 300)

rm(orden_formas, total_formas, datos_grafico, texto_credito)

#============================= Ejercicio 3.3 =================================#

# Pregunta: ¿cómo cambia la tenencia de RUT del micronegocio (EMICRON, P1633)
# según el nivel educativo del dueño (GEIH, P3042)? Solo se puede responder
# con las dos encuestas unidas: la EMICRON no tiene el nivel educativo y la
# GEIH no sabe si el negocio tiene RUT.
# Usamos F_EXP porque la unidad es el micronegocio (no se mezcla con FEX_C18).
# Universo: los 71.754 registros emparejados, que corresponden a entrevistas
# de la GEIH de enero a noviembre de 2024 (punto 1.4). Como F_EXP es anual,
# trabajamos con porcentajes y no con totales.

# Agrupamos el nivel educativo en menos categorías
cruce <- base_micro |>
  filter(en_geih == 1) |>
  mutate(educacion = case_when(
    P3042 %in% c("Ninguno", "Preescolar") ~ "Ninguno o preescolar",
    P3042 == "Básica primaria (1o - 5o)" ~ "Básica primaria",
    P3042 == "Básica secundaria (6o - 9o)" ~ "Básica secundaria",
    P3042 %in% c("Media académica (10o - 13o)", "Media técnica (10o - 13o)",
                 "Normalista (10o - 13o)") ~ "Media",
    P3042 %in% c("Técnica profesional", "Tecnológica") ~ "Técnica o tecnológica",
    P3042 == "Universitaria" ~ "Universitaria",
    P3042 %in% c("Especialización", "Maestría", "Doctorado") ~ "Posgrado")) |>
  filter(!is.na(educacion)) |>
  mutate(educacion = factor(educacion, levels = c(
    "Ninguno o preescolar", "Básica primaria", "Básica secundaria", "Media",
    "Técnica o tecnológica", "Universitaria", "Posgrado")))

# Tabla de contingencia: nivel educativo x RUT
tabla_cruce <- cruce |>
  group_by(educacion) |>
  summarise(registros = n(),
            micronegocios_ventana = round(sum(F_EXP)),
            con_rut = round(sum(F_EXP[P1633 == 1])),
            sin_rut = round(sum(F_EXP[P1633 == 2])),
            .groups = "drop") |>
  mutate(pct_con_rut = round(con_rut / micronegocios_ventana * 100, 1),
         pct_sin_rut = round(sin_rut / micronegocios_ventana * 100, 1),
         pct_micronegocios = round(micronegocios_ventana / sum(micronegocios_ventana) * 100, 1))

# Agregamos el total
total_cruce <- cruce |>
  summarise(registros = n(),
            micronegocios_ventana = round(sum(F_EXP)),
            con_rut = round(sum(F_EXP[P1633 == 1])),
            sin_rut = round(sum(F_EXP[P1633 == 2]))) |>
  mutate(educacion = "Total",
         pct_con_rut = round(con_rut / micronegocios_ventana * 100, 1),
         pct_sin_rut = round(sin_rut / micronegocios_ventana * 100, 1),
         pct_micronegocios = 100)

tabla_cruce <- bind_rows(tabla_cruce |> mutate(educacion = as.character(educacion)),
                         total_cruce)
tabla_cruce

write.xlsx(tabla_cruce, file.path(ruta_outputs, "3_3_cruce.xlsx"))

# Gráfico: porcentaje con RUT por nivel educativo. En el eje x va también qué
# parte de los micronegocios tiene dueños con ese nivel
datos_cruce <- tabla_cruce |>
  filter(educacion != "Total") |>
  mutate(etiqueta = paste0(educacion, "\n(", sprintf("%.1f", pct_micronegocios),
                           " % de los\nmicronegocios)"))
datos_cruce$etiqueta <- factor(datos_cruce$etiqueta, levels = datos_cruce$etiqueta)

grafico_cruce <- ggplot(datos_cruce, aes(x = etiqueta, y = pct_con_rut, fill = pct_con_rut)) +
  geom_bar(stat = "identity", width = 0.7) +
  geom_hline(yintercept = total_cruce$pct_con_rut, linetype = "dashed", color = "grey30") +
  geom_text(aes(label = paste0(sprintf("%.1f", pct_con_rut), " %")), vjust = -0.5,
            size = 3.5, fontface = "bold") +
  scale_fill_distiller(palette = "Blues", direction = 1, guide = "none") +
  scale_y_continuous(limits = c(0, 100), labels = function(x) paste0(x, " %")) +
  labs(title = "Micronegocios con Registro Único Tributario (RUT) según nivel educativo del propietario",
       subtitle = paste0("Micronegocios emparejados con la GEIH 2024 (entrevistas GEIH de enero a noviembre de 2024).",
                         "\nLínea punteada: promedio (", total_cruce$pct_con_rut, " %)"),
       x = "Nivel educativo más alto alcanzado por el propietario (GEIH, P3042)",
       y = "Micronegocios con RUT (%)",
       caption = paste("Fuente: elaboración propia con base en DANE, EMICRON 2024 y GEIH 2024 (base_micro).",
                       "Datos expandidos con F_EXP (EMICRON).\nPorcentajes dentro de cada nivel educativo;",
                       "no representan el año calendario completo.")) +
  theme_bw() +
  theme(plot.title = element_text(face = "bold", size = 12),
        axis.text.x = element_text(size = 8.5),
        plot.caption = element_text(size = 7.5, hjust = 0))

grafico_cruce

ggsave(file.path(ruta_outputs, "3_3_cruce.png"), grafico_cruce,
       width = 8, height = 5, dpi = 300)

rm(cruce, total_cruce, datos_cruce)

#============== 4: Análisis socioeconómico de la población ===================#
#=============================================================================#

#=============================  4.1
#Ingreso Laboral vs %educación superior por departamento y población apta para trabajar (+15 años)

library(ggrepel)
library(scales)

nombres_dpto <- c("05" = "Antioquia", "08" = "Atlántico", "11" = "Bogotá",
                  "13" = "Bolívar", "15" = "Boyacá", "17" = "Caldas",
                  "18" = "Caquetá", "19" = "Cauca", "20" = "Cesar",
                  "23" = "Córdoba", "25" = "Cundinamarca", "27" = "Chocó",
                  "41" = "Huila", "44" = "La Guajira", "47" = "Magdalena",
                  "50" = "Meta", "52" = "Nariño", "54" = "Norte de Santander",
                  "63" = "Quindío", "66" = "Risaralda", "68" = "Santander",
                  "70" = "Sucre", "73" = "Tolima", "76" = "Valle del Cauca",
                  "81" = "Arauca", "85" = "Casanare", "86" = "Putumayo",
                  "88" = "San Andrés", "91" = "Amazonas", "94" = "Guainía",
                  "95" = "Guaviare", "97" = "Vaupés", "99" = "Vichada")

# Niveles que cuentan como educación superior 
niveles_superior <- c("Universitaria", "Especialización", "Maestría", "Doctorado")

# Población de 15+ años en 2024
pob15 <- GEIH |>
  filter(ANIO == 2024, P6040 >= 15, !is.na(CLASE)) |>
  mutate(dpto = nombres_dpto[sprintf("%02d", as.integer(DPTO))]) |>
  filter(!is.na(dpto))

# % rural y población (promedio mensual) por departamento
social_dpto <- pob15 |>
  group_by(dpto) |>
  summarise(rural = sum(FEX_C18[CLASE == "Centros poblados y rural disperso"]) / sum(FEX_C18) * 100,
            poblacion = sum(FEX_C18) / 12,
            .groups = "drop")

# Ocupados con ingreso positivo: ingreso medio ponderado y % con educación superior
ocupados_dpto <- pob15 |>
  filter(OCI %in% "Ocupado", INGLABO > 0, !is.na(P3042)) |>
  group_by(dpto) |>
  summarise(ingreso_medio = weighted.mean(INGLABO, FEX_C18),
            superior = sum(FEX_C18[P3042 %in% niveles_superior]) / sum(FEX_C18) * 100,
            .groups = "drop")

dispersion <- social_dpto |>
  left_join(ocupados_dpto, by = "dpto")
dispersion

p_dispersion <- ggplot(dispersion, aes(x = superior, y = ingreso_medio)) +
  geom_smooth(method = "lm", formula = y ~ x, color = "black",
              linewidth = 0.8, se = FALSE) +
  geom_point(aes(size = poblacion, color = rural), alpha = 0.8) +
  geom_text_repel(aes(label = dpto), size = 3, max.overlaps = Inf) +
  scale_color_viridis_c() +
  scale_size(range = c(2, 14), guide = "none") +
  scale_x_continuous(labels = function(x) paste0(x, " %")) +
  scale_y_continuous(labels = label_dollar(prefix = "$", big.mark = ".",
                                           decimal.mark = ",")) +
  labs(title = "Educación superior e ingreso laboral por departamento, 2024",
       subtitle = "Tamaño de la burbuja = población de 15+ años",
       x = "% de ocupados con educación superior",
       y = "Ingreso laboral Promedio") +
  theme_minimal() +
  theme(plot.title = element_text(face = "bold", size = 14),
        plot.subtitle = element_text(size = 10, color = "gray50"))

p_dispersion

ggsave(file.path(ruta_outputs, "4_1_educacion_ingreso.png"), p_dispersion,
       width = 10, height = 7, dpi = 300, bg = "white")



#============================= Ejercicio 4.2 =================================#
# Heatmap tipo calendario: % de la población en edad de trabajar que se dedica
# a oficios del hogar, por grupo de edad y mes, según sexo, 2023-2024.
# Cada cuadro es un grupo de edad-mes; el color es el % en oficios del hogar.

df_hogar <- GEIH |>
  filter(P6040 >= 15, !is.na(P6240)) |>
  mutate(edad = cut(P6040, breaks = c(14, 24, 34, 44, 54, 64, Inf),
                    labels = c("15-24", "25-34", "35-44", "45-54", "55-64", "65+")),
         periodo = (ANIO - 2023) * 12 + MES) |>   # 1 = enero 2023, 24 = diciembre 2024
  group_by(P3271, edad, periodo) |>
  summarise(pct = sum(FEX_C18[P6240 == "Oficios del hogar"]) / sum(FEX_C18) * 100,
            .groups = "drop")
df_hogar

# Etiquetas del eje x: un mes de cada tres
meses_cortos <- c("ene", "feb", "mar", "abr", "may", "jun",
                  "jul", "ago", "sep", "oct", "nov", "dic")
etiquetas_mes <- paste0(rep(meses_cortos, 2), "-", rep(c("23", "24"), each = 12))

p_hogar <- ggplot(df_hogar, aes(x = periodo, y = edad, fill = pct)) +
  geom_tile(color = "white") +
  geom_text(aes(label = sprintf("%.0f", pct)), size = 2.6) +
  scale_fill_gradient(low = "lightgreen", high = "darkred",
                      name = "Oficios del\nhogar (%)") +
  scale_x_continuous(breaks = seq(1, 24, by = 3),
                     labels = etiquetas_mes[seq(1, 24, by = 3)]) +
  scale_y_discrete(limits = rev) +          # jóvenes arriba
  facet_wrap(~P3271, ncol = 1) +
  labs(title    = "Población dedicada a oficios del hogar por edad y mes, según sexo, 2023-2024",
       subtitle = "Vista calendario. % de la población de 15+ años en cada grupo. Fuente: DANE, GEIH 2023-2024, datos expandidos con FEX_C18",
       x = "Mes", y = "Grupo de edad") +
  theme_minimal() +
  theme(plot.title = element_text(face = "bold", size = 14),
        plot.subtitle = element_text(size = 10, color = "gray50"))

p_hogar

ggsave(file.path(ruta_outputs, "4_2_oficios_hogar.png"), p_hogar,
       width = 13, height = 7, dpi = 300, bg = "white")

#============================= Ejercicio 4.3 =================================#
# Diagrama de caja: ingreso laboral de los dueños de micronegocios por rama de
# actividad y zona, 2024. Usa base_micro (EMICRON + GEIH).

library(scales)

ingreso_micro <- base_micro |>
  filter(en_geih == 1, INGLABO > 0, !is.na(CLASE), rama4 != "No informa") |>
  mutate(zona = ifelse(CLASE == "Cabecera", "Cabecera", "Rural"),
         # 1 copia por cada 20 micronegocios expandidos (F_EXP), para que el
         # boxplot respete el factor de expansión
         copias = pmax(1, round(F_EXP / 20))) |>
  tidyr::uncount(copias)

table(ingreso_micro$rama4, ingreso_micro$zona) # Revisar que haya casos en todas

p_caja <- ggplot(ingreso_micro, aes(x = rama4, y = INGLABO, fill = zona)) +
  geom_boxplot(alpha = 0.8, outlier.alpha = 0.3, outlier.size = 0.8) +
  geom_hline(yintercept = 1300000, linetype = "dashed", color = "grey40") +
  scale_fill_manual(values = c("Cabecera" = "#2E86C1", "Rural" = "#27AE60"),
                    name = NULL) +
  scale_y_continuous(labels = label_dollar(prefix = "$", big.mark = ".",
                                           decimal.mark = ",")) +
  coord_cartesian(ylim = c(0, 6000000)) +
  labs(title = "Ingreso laboral de los dueños de micronegocios por rama y zona, 2024",
       subtitle = "Línea punteada: salario mínimo ($1.300.000). Rural = centros poblados y rural disperso.\nEl eje se corta en $6.000.000. Fuente: DANE, EMICRON y GEIH 2024 (base_micro), datos expandidos con F_EXP.",
       x = NULL, y = "Ingreso laboral mensual") +
  theme_minimal() +
  theme(plot.title = element_text(face = "bold", size = 14),
        plot.subtitle = element_text(size = 10, color = "gray50"),
        legend.position = "top")

p_caja

ggsave(file.path(ruta_outputs, "4_3_caja_ingreso.png"), p_caja,
       width = 10, height = 6, dpi = 300, bg = "white")