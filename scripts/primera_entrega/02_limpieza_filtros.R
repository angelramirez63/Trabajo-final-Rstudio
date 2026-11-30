# =============================================================================

# Trabajo final - Limpieza, informalidad y bases agregadas de la GEIH #

# Lee el panel apilado del script 01, construye ocupación, desocupación e
# informalidad (criterio DANE) y agrega con el factor de expansión por
# departamento, año y mes.

# Preparación

library(dplyr)         # Manejo de bases
library(arrow)         # Leer parquet
library(here)          # Rutas relativas a la raíz del repositorio

# Ruta del taller
ruta <- here()   # Raíz del repositorio (here la detecta con la carpeta .git)

# Importar base
GEIH <- read_parquet(file.path(ruta, "data", "procesada", "geih_panel_2022_2026_clean.parquet"))

# ==============================================================================
# 1. PROCESAMIENTO PREVIO (Manejo de NAs, Ponderaciones e Informalidad DANE)
# ==============================================================================

# Se crea un data.frame procesado intermedio para facilitar ambas agrupaciones
GEIH_proc <- GEIH %>%
  mutate(
    # Variables de diseño y factores de expansión a numérico
    FEX_C18 = as.numeric(FEX_C18),
    FEX_C18 = ifelse(is.na(FEX_C18), 0, FEX_C18),
    PET = as.numeric(PET),
    PET = ifelse(is.na(PET), 0, PET),
    FT = as.numeric(FT),
    FT = ifelse(is.na(FT), 0, FT),
    
    # Identificación de la fuerza laboral
    ocupado = ifelse(OCI == "Ocupado", 1, 0),
    desocupado = ifelse(grepl("Desocupado", DSI, ignore.case = TRUE), 1, 0),
    
    # -------------------------------------------------------------------------
    # BLOQUE DE INFORMALIDAD (traducción a R del código en Stata del DANE,
    # guardado en docs/codigo_informalidad_stata.xlsx). EI = 1 formal, EI = 0 informal.
    # Los NA de las variables del algoritmo se pasan a Inf (s_*) porque en Stata
    # un valor perdido es mayor que cualquier número
    # -------------------------------------------------------------------------
    pos = as.integer(P6430),
    OFICIO_C8_2D = as.numeric(substr(OFICIO_C8, 1, 2)),
    ANIOS = ANIO - 1,
    
    # NAs a Infinito
    s_OFICIO = ifelse(is.na(OFICIO_C8_2D), Inf, OFICIO_C8_2D),
    s_P3045S1 = ifelse(is.na(P3045S1), Inf, as.numeric(P3045S1)),
    s_P3046 = ifelse(is.na(P3046), Inf, as.numeric(P3046)),
    s_P3069 = ifelse(is.na(P3069), Inf, as.numeric(P3069)),
    s_P6765 = ifelse(is.na(P6765), Inf, as.numeric(P6765)),
    s_P3065 = ifelse(is.na(P3065), Inf, as.numeric(P3065)),
    s_P3066 = ifelse(is.na(P3066), Inf, as.numeric(P3066)),
    s_P3067 = ifelse(is.na(P3067), Inf, as.numeric(P3067)),
    s_P3067S1 = ifelse(is.na(P3067S1), Inf, as.numeric(P3067S1)),
    s_P3067S2 = ifelse(is.na(P3067S2), Inf, as.numeric(P3067S2)),
    s_P6775 = ifelse(is.na(P6775), Inf, as.numeric(P6775)),
    s_P3068 = ifelse(is.na(P3068), Inf, as.numeric(P3068)),
    s_P6100 = ifelse(is.na(P6100), Inf, as.numeric(P6100)),
    s_P6110 = ifelse(is.na(P6110), Inf, as.numeric(P6110)),
    s_P6450 = ifelse(is.na(P6450), Inf, as.numeric(P6450)),
    s_P6920 = ifelse(is.na(P6920), Inf, as.numeric(P6920)),
    s_P6930 = ifelse(is.na(P6930), Inf, as.numeric(P6930)),
    s_P6940 = ifelse(is.na(P6940), Inf, as.numeric(P6940)),
    
    rama_84_99 = RAMA2D_R4 %in% c("84", "99"),
    ind = pos %in% c(4, 5),
    asal = pos %in% c(1, 7),
    sin_neg = s_P6765 %in% c(1, 2, 3, 4, 5, 6, 8),
    con_neg = s_P6765 == 7
  ) %>%
  mutate(
    # Algoritmo de sector y formalidad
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
    
    SALUD = 0,
    SALUD = ifelse(pos %in% c(1, 3, 7) & s_P6100 %in% c(1, 2) & s_P6110 %in% c(1, 2, 4), 1, SALUD),
    SALUD = ifelse(pos %in% c(1, 3, 7) & s_P6100 == 9 & s_P6450 == 2, 1, SALUD),
    SALUD = ifelse(pos %in% c(1, 3, 7) & s_P6110 == 9 & s_P6450 == 2, 1, SALUD),
    
    PENSION = 0,
    PENSION = ifelse(pos %in% c(1, 3, 7) & s_P6920 == 3, 1, PENSION),
    PENSION = ifelse(pos %in% c(1, 3, 7) & s_P6920 == 1 & s_P6930 %in% c(1, 2, 3) & s_P6940 %in% c(1, 3), 1, PENSION),
    
    EI = 0,
    EI = ifelse(pos %in% 2, 1, EI),
    EI = ifelse(ind, FORMAL, EI),
    EI = ifelse(pos %in% c(1, 2, 3, 7) & SALUD == 1 & PENSION == 1, 1, EI),
    EI = ifelse(pos %in% c(1, 2, 3, 4, 5, 7) & rama_84_99, 1, EI),   # ramas 84 y 99: formales en todas las posiciones
    EI = ifelse(ocupado == 1, EI, NA_real_)
  ) %>%
  # -------------------------------------------------------------------------
# Creación de variables continuas y categóricas (Dummies)
# -------------------------------------------------------------------------
mutate(
  # Continuas
  INGLABO_num = as.numeric(INGLABO),
  INGLABO_num = ifelse(is.na(INGLABO_num), 0, INGLABO_num),
  
  Edad_num = as.numeric(P6040),   # 0 es una edad válida (menores de 1 año); los NA se excluyen del promedio
  
  # Dummies de género (robustas a etiqueta o código)
  Es_Hombre = ifelse(as.character(P3271) == "1" | grepl("hombre", as.character(P3271), ignore.case = TRUE), 1, 0),
  Es_Mujer  = ifelse(as.character(P3271) == "2" | grepl("mujer",  as.character(P3271), ignore.case = TRUE), 1, 0),
  
  # Dummies de educación: 7 categorías excluyentes, definidas sobre la población
  # en edad de trabajar (PET, 15 años y más) con nivel educativo informado.
  # P3042 es un factor cuyos niveles siguen el código del DANE (1 a 13; el 14.º
  # nivel es "No sabe, no informa"), así que as.integer() devuelve el código
  Educ_cod    = as.integer(P3042),
  Educ_Valida = ifelse(PET == 1 & Educ_cod %in% 1:13, 1, 0),   # denominador de las proporciones

  Educ_Ninguno       = ifelse(Educ_Valida == 1 & Educ_cod %in% c(1, 2), 1, 0),      # Ninguno y preescolar
  Educ_Primaria      = ifelse(Educ_Valida == 1 & Educ_cod == 3, 1, 0),              # Básica primaria
  Educ_Secundaria    = ifelse(Educ_Valida == 1 & Educ_cod == 4, 1, 0),              # Básica secundaria
  Educ_Media         = ifelse(Educ_Valida == 1 & Educ_cod %in% c(5, 6, 7), 1, 0),   # Media académica, técnica y normalista
  Educ_Tecnica_Tecnologica = ifelse(Educ_Valida == 1 & Educ_cod %in% c(8, 9), 1, 0), # Técnica profesional y tecnológica
  Educ_Universitaria = ifelse(Educ_Valida == 1 & Educ_cod == 10, 1, 0),             # Universitaria
  Educ_Posgrado      = ifelse(Educ_Valida == 1 & Educ_cod %in% c(11, 12, 13), 1, 0) # Especialización, maestría y doctorado
)

# ==============================================================================
# 2. FUNCIÓN GENERADORA DE BASES AGRUPADAS
# ==============================================================================
# Esta función permite agrupar por cualquier conjunto de columnas sin repetir código

crear_base_agrupada <- function(datos, variables_agrupacion) {
  datos %>%
    group_by(across(all_of(variables_agrupacion))) %>%
    summarise(
      # Sumatorias base ponderadas por el factor de expansión
      Poblacion_Total   = sum(FEX_C18, na.rm = TRUE),
      PET_Pond          = sum(PET * FEX_C18, na.rm = TRUE),
      FT_Pond           = sum(FT * FEX_C18, na.rm = TRUE),
      Ocupados_Pond     = sum(ocupado * FEX_C18, na.rm = TRUE),
      Desocupados_Pond  = sum(desocupado * FEX_C18, na.rm = TRUE),
      
      Formales_Pond     = sum(ifelse(EI == 1, 1, 0) * FEX_C18, na.rm = TRUE),
      Informales_Pond   = sum(ifelse(EI == 0, 1, 0) * FEX_C18, na.rm = TRUE),
      
      # Medias continuas ponderadas
      Edad_Media             = sum(Edad_num * FEX_C18, na.rm = TRUE) / sum(FEX_C18[!is.na(Edad_num)]),
      # Ingreso medio de los ocupados con ingreso laboral positivo: se excluyen
      # los NA y los ceros de INGLABO (familiares sin remuneración y
      # no respuesta), que de otro modo bajan la media. Está en pesos corrientes
      Ingreso_Medio_Ocupados = sum(INGLABO_num * FEX_C18 * (ocupado == 1 & INGLABO_num > 0), na.rm = TRUE) /
        ifelse(sum(FEX_C18 * (ocupado == 1 & INGLABO_num > 0), na.rm = TRUE) == 0, NA,
               sum(FEX_C18 * (ocupado == 1 & INGLABO_num > 0), na.rm = TRUE)),
      
      # Proporciones ponderadas (como porcentajes)
      Prop_Hombres           = (sum(Es_Hombre * FEX_C18, na.rm = TRUE) / Poblacion_Total) * 100,
      Prop_Mujeres           = (sum(Es_Mujer * FEX_C18, na.rm = TRUE) / Poblacion_Total) * 100,
      
      # Proporciones de educación: sobre la PET con nivel educativo informado (suman 100 %)
      Prop_Educ_Ninguno      = (sum(Educ_Ninguno * FEX_C18, na.rm = TRUE) / sum(Educ_Valida * FEX_C18, na.rm = TRUE)) * 100,
      Prop_Educ_Primaria     = (sum(Educ_Primaria * FEX_C18, na.rm = TRUE) / sum(Educ_Valida * FEX_C18, na.rm = TRUE)) * 100,
      Prop_Educ_Secundaria   = (sum(Educ_Secundaria * FEX_C18, na.rm = TRUE) / sum(Educ_Valida * FEX_C18, na.rm = TRUE)) * 100,
      Prop_Educ_Media        = (sum(Educ_Media * FEX_C18, na.rm = TRUE) / sum(Educ_Valida * FEX_C18, na.rm = TRUE)) * 100,
      Prop_Educ_Tecnica_Tecnologica = (sum(Educ_Tecnica_Tecnologica * FEX_C18, na.rm = TRUE) / sum(Educ_Valida * FEX_C18, na.rm = TRUE)) * 100,
      Prop_Educ_Universitaria = (sum(Educ_Universitaria * FEX_C18, na.rm = TRUE) / sum(Educ_Valida * FEX_C18, na.rm = TRUE)) * 100,
      Prop_Educ_Posgrado     = (sum(Educ_Posgrado * FEX_C18, na.rm = TRUE) / sum(Educ_Valida * FEX_C18, na.rm = TRUE)) * 100,
      
      .groups = "drop"
    ) %>%
    mutate(
      # Cálculos de las Tasas Laborales definitivas
      `TGP (%)`            = (FT_Pond / PET_Pond) * 100,
      `Tasa Empleo (%)`    = (Ocupados_Pond / PET_Pond) * 100,
      `Tasa Desempleo (%)` = (Desocupados_Pond / FT_Pond) * 100,
      
      `Tasa Formalidad (%)`   = (Formales_Pond / Ocupados_Pond) * 100,
      `Tasa Informalidad (%)` = (Informales_Pond / Ocupados_Pond) * 100
    ) %>%
    # Organizar el Dataframe final, desechando las sumas base intermedias
    select(
      all_of(variables_agrupacion),
      `TGP (%)`, `Tasa Empleo (%)`, `Tasa Desempleo (%)`, `Tasa Formalidad (%)`, `Tasa Informalidad (%)`,
      Edad_Media, Ingreso_Medio_Ocupados,
      Prop_Hombres, Prop_Mujeres,
      Prop_Educ_Ninguno, Prop_Educ_Primaria, Prop_Educ_Secundaria, Prop_Educ_Media,
      Prop_Educ_Tecnica_Tecnologica, Prop_Educ_Universitaria, Prop_Educ_Posgrado
    )
}

# ==============================================================================
# 3. CREACIÓN DE LAS BASES FINALES
# ==============================================================================

# BASE 1: Tasas y características agrupadas por DEPARTAMENTO, Año y Mes
Base_Departamentos <- crear_base_agrupada(GEIH_proc, variables_agrupacion = c("DPTO", "ANIO", "MES"))

# BASE 2: Tasas y características agrupadas por ÁREA (ciudad o área metropolitana),
# Año y Mes. AREA solo existe para las capitales y sus áreas metropolitanas
# (es NA en el resto de cada departamento, ~29 % de las filas); esas filas se
# excluyen. Es la unidad para el índice de Kaitz por ciudad
Base_Areas <- crear_base_agrupada(filter(GEIH_proc, !is.na(AREA)),
                                  variables_agrupacion = c("AREA", "ANIO", "MES"))



# Ruta de destino para las bases procesadas
ruta_destino <- file.path(ruta, "data", "procesada")

# 2. Exportar las bases a nivel de Departamentos y de Áreas

write.csv(Base_Departamentos,
          file = file.path(ruta_destino, "Base_Departamentos_GEIH.csv"),
          row.names = FALSE,
          fileEncoding = "UTF-8")

write.csv(Base_Areas,
          file = file.path(ruta_destino, "Base_Areas_GEIH.csv"),
          row.names = FALSE,
          fileEncoding = "UTF-8")

# 3. Exportar la clasificación de formalidad por persona-mes (EI), para que otros
# scripts (por ejemplo el 04 de gráficos) usen la definición del DANE sin
# repetir el algoritmo. Llave: DIRECTORIO, SECUENCIA_P, ORDEN, ANIO y MES
GEIH_proc %>%
  select(DIRECTORIO, SECUENCIA_P, ORDEN, ANIO, MES, EI) %>%
  write_parquet(file.path(ruta_destino, "geih_informalidad_2022_2026.parquet"))

# ==============================================================================
# 4. VALIDACIÓN CONTRA LAS CIFRAS OFICIALES DEL DANE
# ==============================================================================

# Serie nacional mensual (agrupando solo por año y mes) para compararla con los
# boletines de la GEIH. Referencias del DANE: promedio 2025 con desocupación de
# 8,9 %, TGP de 64,3 % y tasa de ocupación de 58,6 %; desocupación promedio de
# 11,2 % en 2022 y de 10,2 % en 2023
Base_Nacional <- crear_base_agrupada(GEIH_proc, variables_agrupacion = c("ANIO", "MES"))

Tabla_Validacion_DANE <- Base_Nacional %>%
  select(
    Año = ANIO,
    Mes = MES,
    `TGP (%)`,
    `Tasa Empleo (%)`,
    `Tasa Desempleo (%)`,
    `Tasa Formalidad (%)`,
    `Tasa Informalidad (%)`
  ) %>%
  arrange(Año, Mes)

print(Tabla_Validacion_DANE, n = Inf)
