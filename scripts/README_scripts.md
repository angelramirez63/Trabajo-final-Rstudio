# Scripts de R (`/scripts`)

Scripts del procesamiento y análisis de la GEIH (enero de 2022 a agosto de 2026). Se ejecutan en orden numérico. La numeración es continua entre carpetas.

## Replicación: `00_replicacion.R`

Es **el script que se entrega para replicar** el trabajo. Corre en orden todos los scripts que producen la entrega final, cada uno en su propio entorno, y al final genera `docs/Entrega_final.pdf` con Quarto. Tiene dos interruptores:

- `construir_panel`: con `TRUE` reconstruye el panel desde los microdatos (scripts 01 y 02), que es lo más lento. Con `FALSE` usa las bases ya guardadas en `data/procesada/`.
- `generar_documento`: con `TRUE` genera el PDF. Requiere Quarto y TinyTeX.

También revisa al inicio que estén instalados los paquetes necesarios. **Cada script nuevo de `segunda_entrega/` se agrega a `00_replicacion.R`**, en su orden. Los scripts 04 y 05 no entran porque solo reproducen la primera entrega.

## Organización

| Carpeta | Scripts | Contenido |
| --- | --- | --- |
| (raíz) | 00 | Script de replicación de la entrega final |
| `primera_entrega/` | 01, 02, 04, 05, 06 | Construcción del panel y de la informalidad (01 y 02), figuras y cifras de la primera entrega y de la presentación (04 y 05) y alza real del mínimo (06). **No se modifican**: reproducen lo que ya se entregó |
| `segunda_entrega/` | 07 en adelante | Entrega final: descriptivas ajustadas, fracción afectada, modelos y mapas |

Los scripts de la segunda entrega usan las bases que construyen el 01 y el 02, así que estos se corren primero. Si la entrega final necesita algo nuevo de los microdatos (por ejemplo, totales por área y mes o los controles de la PET de 2025), se hace en un script nuevo de `segunda_entrega/`, no editando el 02.

## Paquetes

`dplyr`, `readr`, `tidyr`, `ggplot2`, `openxlsx`, `readxl`, `arrow`, `stringr`, `scales`, `here`

Para las rutas se usa `here`. Los modelos usan `fixest` (diferencias en diferencias, estudio de eventos y *wild cluster bootstrap* programado a mano).

## Orden de ejecución

### `primera_entrega/`

1. **`01_importar_y_apilar.R`**: lee los parquet de `data/raw/<año>/<mes>/`, conserva solo las variables de interés de cada módulo (Características generales, Fuerza de trabajo, Ocupados y No ocupados), los une por la llave `DIRECTORIO`, `SECUENCIA_P` y `ORDEN` y apila todos los meses. Guarda `data/procesada/geih_panel_2022_2026_clean.parquet`. Incluye, comentado, el código que convirtió los CSV originales a parquet, y una corrección para enero de 2022, cuyos módulos están en parquet con una sola columna separada por comas (se vuelven a separar al leerlos). No conserva `PT`, que no existe en enero-marzo de 2022 y no se usa.
2. **`02_limpieza_filtros.R`**: lee el panel, construye ocupación, desocupación y la informalidad con el código oficial del DANE para la GEIH Marco 2018 (`docs/codigo_informalidad_stata.xlsx`; posición ocupacional, registro mercantil, contabilidad, tamaño de la empresa, oficio y seguridad social), y agrega con el factor de expansión `FEX_C18`. Guarda `data/procesada/Base_Departamentos_GEIH.csv` (departamento, año y mes) y `data/procesada/Base_Areas_GEIH.csv` (ciudad o área metropolitana según `AREA`, año y mes; excluye las filas con `AREA` NA, el resto de cada departamento). El ingreso medio usa solo ocupados con ingreso positivo. La educación se resume en 7 proporciones excluyentes (ninguno, primaria, secundaria, media, técnica y tecnológica, universitaria, posgrado) que suman 100 % de la PET con nivel educativo informado. Guarda también `data/procesada/geih_informalidad_2022_2026.parquet` (variable `EI` por persona y mes, que usa el script 04). Imprime la serie nacional para compararla con el DANE.
3. *(`03_deflactacion.R`, no se va a crear)*: iba a pasar los ingresos a pesos constantes. Ya no es necesario porque el ingreso dejó de ser un resultado (decisión del 29 de noviembre de 2026, `docs/Plan_entrega_final.md`). Se conserva el número para no renumerar los demás scripts.
4. **`04_graficos_descriptivos.R`**: genera las 5 figuras de la primera entrega (usa solo 2023-2026) en `outputs/figuras/` y `outputs/tablas/estadisticas_descriptivas.csv`. Usa la informalidad del DANE (`EI` del script 02), por lo que **debe correrse después del script 02**.
5. **`05_cifras_presentacion.R`**: reproduce las cifras de la presentación y del guion (datos de la diapositiva 6, Tabla 1 de enero-agosto 2025 frente a 2026, serie de informalidad de la figura 9 y cambios de ingreso de la figura 10), para todos los ocupados y para los de 18 a 65 años. Guarda cuatro CSV en `outputs/tablas/`. Debe correrse después del script 02.
6. **`06_alza_real_minimo.R`**: calcula el alza nominal y real del salario mínimo en 2023-2026 con el IPC total nacional (`data/externos/anex-IPC-Indices-sep2026.xlsx`). El alza real principal descuenta la inflación del año anterior (dic/dic) y la alternativa usa el promedio de enero-agosto frente al del año anterior. Incluye una fila con el acumulado 2023-2025. Guarda `outputs/tablas/alza_minimo_nominal_real.csv`. No depende de los otros scripts.
### `segunda_entrega/`

7. **`07_descriptivas_entrega_final.R`**: estadísticas descriptivas de la entrega final. Rehace las dos gráficas principales de la primera entrega con los ajustes pedidos (tamaño del texto del documento, ejes ajustados a la variación, sin ingresos en pesos corrientes): la tasa de informalidad mensual con un panel para el total nacional y otro para las 32 áreas, y la distribución del ingreso en múltiplos del mínimo en las 32 áreas (un panel por año). Guarda además la tabla de enero-agosto de 2025 y 2026 con las cifras nacionales y de las 32 áreas por separado. Debe correrse después del script 02. El script 04 se conserva sin cambios porque reproduce la primera entrega.
8. **`08_intensidad_y_mapas.R`**: fracción afectada (medida principal) e índice de Kaitz (alternativa) por área, con todo 2025, entre ocupados con ingreso positivo y ponderados con `FEX_C18`. Guarda además la informalidad y los ocupados de 2025 por área (control y peso de los modelos). Dibuja los dos mapas con la función `mapa_areas()` de `funciones_mapa.R`. Debe correrse después del script 02.
- **`funciones_mapa.R`** (no se corre solo; lo cargan el 08 y el 10): prepara el shapefile de departamentos del MGN (`data/raw/shapefiles/`) y define `mapa_areas()`, que pinta cada área sobre el departamento de su capital, con cortes de Jenks (`BAMMtools`) o fijos, etiquetas con `ggrepel`, Cundinamarca en gris y San Andrés en un recuadro.
9. **`09_panel_area_mes.R`**: pasa los microdatos a un panel de área y mes (32 × 44 = 1.408 celdas). Para cada celda suma con `FEX_C18` la población, la PET, los formales, los informales y los desocupados, cuenta los encuestados y calcula las tres medidas del resultado (tasa de informalidad; ln(I/F), ln F y ln I; tasas formal, informal y de ocupación sobre la PET). Guarda los controles de la PET de 2025 por área (educación media y superior, edad media, proporción de hombres e informalidad), la tabla de población por área (comentario E6), los conteos del flujo de los datos (E4) y lo mismo por departamento (robustez). Verifica que la fracción afectada coincida con la del 08. El script 02 no se modifica. Debe correrse después de los scripts 02 y 08.
10. **`10_modelos_did.R`**: diferencias en diferencias con intensidad continua (`fixest`): efectos fijos de área y de mes, ponderado por los ocupados de 2025, errores agrupados por área. Estima las tres medidas con y sin controles, con p-valores de *wild cluster bootstrap* (999 repeticiones, pesos de Rademacher, nula impuesta) y el efecto mínimo detectable. Hace la gráfica de tendencias, el estudio de eventos por trimestre y por mes, los placebos de 2024 y 2025 y las sensibilidades (Kaitz, sin ponderar, colapsado, departamentos y microdatos), la gráfica de contribuciones, la dispersión de la fracción afectada contra el cambio y el mapa del cambio. Tarda unos 6 minutos. Debe correrse después de los scripts 08 y 09.
11. **`11_armar_entregables.R`**: arma lo que se entrega sin el repositorio. Es opcional en `00_replicacion.R` (`armar_entregables <- TRUE`).
    - Llena la carpeta `entregables/`. La comprime en `entregables_G8.zip` solo con `crear_zip <- TRUE`, que se activa cuando esté la Shiny App.
    - Copia `docs/Entrega_final.pdf` y, en `datos/`:
      - el panel de la GEIH, con solo las 15 variables que se usan;
      - la informalidad del DANE;
      - el IPC;
      - el shapefile de departamentos.
    - Debe correrse después de generar el PDF.

### `entregables/`

Es lo único que se entrega: `replicacion.R`, `Entrega_final.pdf`, `datos/` y, más adelante, la Shiny App.

- **`replicacion.R`**: el script autocontenido.
  - Junta en un solo archivo, en siete secciones, el código de los scripts 01, 02 y 06 a 10 y de `funciones_mapa.R`: sección 1 = 01 (importación y apilamiento), 2 = 02 (informalidad del DANE y validación contra las cifras oficiales), 3 = 06, 4 = 07, 5 = 08, 6 = 09 y 7 = 10. El documento cita estas secciones, no los números de los scripts, que no se entregan.
  - Con `construir_desde_microdatos <- FALSE` (por defecto) no corre las secciones 1 y 2 y parte de las bases que ellas producen, incluidas en `datos/`. Con `TRUE` las rehace desde los microdatos (`carpeta_microdatos`, por defecto `datos/microdatos/<año>/<mes>/`, en CSV o parquet), las guarda en `outputs/bases/` y comprueba que sean idénticas a las de `datos/`.
  - La validación contra el DANE (`02_validacion_dane.csv`) corre siempre y solo existe en `replicacion.R`: el script 02 no se modifica.
  - Lee los datos de `entregables/datos/`, sin `here` y sin el repositorio, y crea `outputs/` con las tablas, figuras y modelos.
  - No genera el PDF, porque el `.qmd` no se entrega.
  - **Si cambia alguno de los scripts 01, 02 o 06 a 10, hay que llevar el cambio a `replicacion.R`** y volver a correr el 11.

## Notas

- Todos los scripts usan `here::here()` para ubicar la raíz del repositorio (detecta la carpeta `.git`), así que funcionan sin importar el directorio de trabajo ni la carpeta en la que estén.
- Comentar el código explicando qué hace cada bloque importante.
- El salario mínimo (`smmlv`) está escrito a mano, con los mismos valores, en los scripts 04, 05, 06 y 07 (el 06 agrega 2022, que solo sirve para el alza de 2023); si cambia hay que editarlos todos.
