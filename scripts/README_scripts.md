# Scripts de R (`/scripts`)

Scripts del procesamiento y análisis de la GEIH (2023 a agosto de 2026). Se ejecutan en orden numérico.

## Paquetes

`dplyr`, `readr`, `tidyr`, `ggplot2`, `openxlsx`, `arrow`, `stringr`, `scales`

Para los pasos pendientes se prevén `srvyr` (estimaciones ponderadas) y `fixest` (diferencias en diferencias).

## Orden de ejecución

1. **`01_importar_y_apilar.R`**: lee los parquet de `data/raw/<año>/<mes>/`, conserva solo las variables de interés de cada módulo (Características generales, Fuerza de trabajo, Ocupados y No ocupados), los une por la llave `DIRECTORIO`, `SECUENCIA_P` y `ORDEN` y apila todos los meses. Guarda `data/procesada/geih_panel_2023_2026_clean.parquet`. Incluye, comentado, el código que convirtió los CSV originales a parquet.
2. **`02_limpieza_filtros.R`**: lee el panel, construye ocupación, desocupación y la informalidad según el criterio del DANE (posición ocupacional, tamaño de la empresa, registro, seguridad social), y agrega con el factor de expansión `FEX_C18` por departamento, año y mes. Guarda `data/procesada/Base_Departamentos_GEIH.csv` e imprime la serie nacional para compararla con el DANE.
3. *(`03_deflactacion.R`, pendiente)*: pasar los ingresos nominales a pesos constantes con el IPC de `data/externos/`.
4. **`04_graficos_descriptivos.R`**: genera las 5 figuras de la primera entrega en `outputs/figuras/` y `outputs/tablas/estadisticas_descriptivas.csv`. Usa una informalidad aproximada (no cotiza a pensión, `P6920`), distinta de la medida del DANE del script 02. Toma la raíz con `getwd()`.
5. *(modelos, pendiente)*: índice de Kaitz por ciudad y diferencias en diferencias.

## Notas

- Los scripts 01 y 02 tienen una ruta absoluta (`ruta`, `ruta_destino`) a la carpeta de un integrante; hay que cambiarla antes de ejecutarlos en otro equipo. El script 04 usa rutas relativas con `getwd()`, así que debe correrse desde la raíz del repositorio.
- Comentar el código explicando qué hace cada bloque importante.
