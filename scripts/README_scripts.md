# Scripts de R (`/scripts`)

Scripts del procesamiento y análisis de la GEIH (enero de 2022 a agosto de 2026). Se ejecutan en orden numérico.

## Paquetes

`dplyr`, `readr`, `tidyr`, `ggplot2`, `openxlsx`, `readxl`, `arrow`, `stringr`, `scales`, `here`

Para las rutas se usa `here`. Para los pasos pendientes se prevén `srvyr` (estimaciones ponderadas) y `fixest` (diferencias en diferencias).

## Orden de ejecución

1. **`01_importar_y_apilar.R`**: lee los parquet de `data/raw/<año>/<mes>/`, conserva solo las variables de interés de cada módulo (Características generales, Fuerza de trabajo, Ocupados y No ocupados), los une por la llave `DIRECTORIO`, `SECUENCIA_P` y `ORDEN` y apila todos los meses. Guarda `data/procesada/geih_panel_2022_2026_clean.parquet`. Incluye, comentado, el código que convirtió los CSV originales a parquet, y una corrección para enero de 2022, cuyos módulos están en parquet con una sola columna separada por comas (se vuelven a separar al leerlos). No conserva `PT`, que no existe en enero-marzo de 2022 y no se usa.
2. **`02_limpieza_filtros.R`**: lee el panel, construye ocupación, desocupación y la informalidad con el código oficial del DANE para la GEIH Marco 2018 (`docs/codigo_informalidad_stata.xlsx`; posición ocupacional, registro mercantil, contabilidad, tamaño de la empresa, oficio y seguridad social), y agrega con el factor de expansión `FEX_C18`. Guarda `data/procesada/Base_Departamentos_GEIH.csv` (departamento, año y mes) y `data/procesada/Base_Areas_GEIH.csv` (ciudad o área metropolitana según `AREA`, año y mes; excluye las filas con `AREA` NA, el resto de cada departamento). El ingreso medio usa solo ocupados con ingreso positivo. La educación se resume en 7 proporciones excluyentes (ninguno, primaria, secundaria, media, técnica y tecnológica, universitaria, posgrado) que suman 100 % de la PET con nivel educativo informado. Guarda también `data/procesada/geih_informalidad_2022_2026.parquet` (variable `EI` por persona y mes, que usa el script 04). Imprime la serie nacional para compararla con el DANE.
3. *(`03_deflactacion.R`, no se va a crear)*: iba a pasar los ingresos a pesos constantes. Ya no es necesario porque el ingreso dejó de ser un resultado (decisión del 29 de noviembre de 2026, `docs/Plan_entrega_final.md`). Se conserva el número para no renumerar los demás scripts.
4. **`04_graficos_descriptivos.R`**: genera las 5 figuras de la primera entrega (usa solo 2023-2026) en `outputs/figuras/` y `outputs/tablas/estadisticas_descriptivas.csv`. Usa la informalidad del DANE (`EI` del script 02), por lo que **debe correrse después del script 02**.
5. **`05_cifras_presentacion.R`**: reproduce las cifras de la presentación y del guion (datos de la diapositiva 6, Tabla 1 de enero-agosto 2025 frente a 2026, serie de informalidad de la figura 9 y cambios de ingreso de la figura 10), para todos los ocupados y para los de 18 a 65 años. Guarda cuatro CSV en `outputs/tablas/`. Debe correrse después del script 02.
6. **`06_alza_real_minimo.R`**: calcula el alza nominal y real del salario mínimo en 2023-2026 con el IPC total nacional (`data/externos/anex-IPC-Indices-sep2026.xlsx`). El alza real principal descuenta la inflación del año anterior (dic/dic) y la alternativa usa el promedio de enero-agosto frente al del año anterior. Incluye una fila con el acumulado 2023-2025. Guarda `outputs/tablas/alza_minimo_nominal_real.csv`. No depende de los otros scripts.
7. *(modelos, pendiente)*: fracción afectada por ciudad (y el índice de Kaitz como alternativa) y diferencias en diferencias sobre la informalidad, con su descomposición en empleo formal e informal.

## Notas

- Todos los scripts usan `here::here()` para ubicar la raíz del repositorio (detecta la carpeta `.git`), así que funcionan sin importar el directorio de trabajo.
- Comentar el código explicando qué hace cada bloque importante.
- El salario mínimo (`smmlv`) está escrito a mano, con los mismos valores, en los scripts 04, 05 y 06 (el 06 agrega 2022, que solo sirve para el alza de 2023); si cambia hay que editar los tres.
