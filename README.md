# Trabajo-final-Rstudio
Repositorio del trabajo final del taller de Rstudio

## Estructura del repositorio
📂 Repositorio_GEIH_SMLV
├── 📄 README.md                  <- Organización, roles y descripción del repositorio
├── 📄 .gitignore                 <- Ignorar estricatamente las carpetas /data/raw/ y /data/processed/
├── 📂 data
│   ├── 📂 raw                    <- Microdatos originales por año y mes
│   │   ├── 📂 2022
│   │   │   ├── 📂 01_Enero       <- Ej: Características_Generales, Ocupados, Desocupados, Inactivos
│   │   │   └── 📂 ... (hasta 12_Diciembre)
│   │   ├── 📂 2023               <- 12 carpetas mensuales
│   │   ├── 📂 2024               <- 12 carpetas mensuales
│   │   ├── 📂 2025               <- 12 carpetas mensuales
│   │   └── 📂 2026
│   │       ├── 📂 01_Enero
│   │       └── 📂 ... (hasta 08_Agosto)
│   ├── 📂 aux                    <- Archivos auxiliares obligatorios para series de tiempo
│   │   └── 📄 ipc_dane_2022_2026.csv <- Índices de Precios al Consumidor para deflactar
│   └── 📂 processed              <- Base final apilada y lista para econometría
│       └── 📄 geih_panel_2022_2026_clean.csv 
├── 📂 src                        <- Scripts de R modulares
│   ├── 📄 01_importar_y_apilar.R <- Loops o map_dfr para iterar sobre 56 carpetas
│   ├── 📄 02_limpieza_filtros.R  <- Filtro PET, imputaciones y construcción de variables
│   ├── 📄 03_deflactacion.R      <- Transformación de ingresos nominales a reales (pesos constantes)
│   └── 📄 04_modelos_mco.R       <- Estimaciones de OLS, pruebas de heterocedasticidad y gráficos
├── 📂 img                        <- Exportación de gráficos autocontenidos
│   ├── 📄 serie_tiempo_empleo_22_26.png
│   └── 📄 boxplot_ingresos_reales.png
└── 📂 docs                       
    ├── 📄 Propuesta_Trabajo_Final.md 
    └── 📄 Propuesta_Trabajo_Final.pdf <- Entregable para Bloque Neón (Máx. 3 páginas)


.
├── README.md
├── .gitignore
├── .gitattributes               # reglas de Git LFS para los datos
├── trabajo-final.Rproj
├── renv.lock                    # versiones de paquetes (reproducibilidad)
│
├── datos/
│   ├── LEEME_datos.md           # fuente, fecha de descarga y descripción de cada archivo
│   ├── crudos/                  # microdatos originales de la GEIH (solo lectura, vía Git LFS)
│   ├── procesados/              # bases limpias y panel región × mes
│   └── auxiliares/              # IPC, diccionario de variables, códigos de región
│
├── scripts/
│   ├── 00_configuracion.R       # paquetes, rutas, parámetros (periodo, región)
│   ├── 01_descarga_geih.R       # (opcional) cómo se obtuvieron los archivos, para documentar
│   ├── 02_limpieza_geih.R       # lectura, unión de módulos, filtros, tipos
│   ├── 03_variables.R           # ocupado, formal/informal, ingreso real, post
│   ├── 04_panel_region_mes.R    # agregación ponderada a región × mes
│   ├── 05_descriptivas.R        # tablas resumen
│   ├── 06_graficos.R            # figuras de la entrega
│   └── 07_modelos.R             # (entregas siguientes)
│
├── funciones/                   # funciones propias reutilizables (.R)
│
├── salidas/
│   ├── figuras/                 # .png con título, ejes, unidades y leyenda
│   └── tablas/                  # .csv / .tex / .html
│
├── informe/
│   ├── propuesta.Rmd            # (o .qmd) documento de la entrega, máx. 3 páginas
│   ├── referencias.bib
│   └── propuesta.pdf            # versión final a entregar
│
└── docs/
    ├── enunciado_primera_entrega.md
    ├── decisiones_metodologicas.md   # definiciones acordadas (informalidad, deflactor, regiones)
    └── bitacora.md                   # notas de reuniones y pendientes
