# 💻 Código Fuente en R (`/src`)

Esta carpeta contiene los scripts modulares para el procesamiento, limpieza y análisis de los microdatos de la GEIH (2022-2026).

## Dependencias
Para ejecutar estos scripts, asegúrate de tener instalados los siguientes paquetes en R:
`tidyverse`, `haven`, `janitor`, `labelled`

## Orden de Ejecución

El procesamiento está diseñado de forma secuencial. Debes correr los scripts en el siguiente orden:

1.  **`01_importar_y_apilar.R`**: Lee los archivos `.csv` o `.dta` de la carpeta `data/raw/`, extrae solo las columnas de interés (para no saturar la memoria RAM) y une los módulos usando las llaves `Directorio`, `Secuencia_p` y `Orden`. Apila los 56 meses.
2.  **`02_limpieza_filtros.R`**: Toma la base unida y aplica los filtros poblacionales (Población en Edad de Trabajar - PET). Realiza la imputación o limpieza de valores atípicos (NAs) en horas e ingresos. Construye la variable dicotómica de formalidad.
3.  **`03_deflactacion.R`**: Lee el archivo de IPC de `data/aux/` y transforma los ingresos laborales nominales a ingresos reales (pesos constantes) para hacerlos comparables entre 2022 y 2026.
4.  **`04_modelos_mco_graficos.R`**: Contiene la regresión lineal por Mínimos Cuadrados Ordinarios (MCO) y el código de `ggplot2` para generar las estadísticas descriptivas y los gráficos.

## Notas para los Programadores
*   Usen siempre **rutas relativas** (ej. `"../data/processed/"`) asumiendo que el directorio de trabajo (Working Directory) es la raíz del repositorio o que están usando un RProject.
*   Comenten el código explicando *qué* hace cada bloque importante para facilitar la revisión del equipo.