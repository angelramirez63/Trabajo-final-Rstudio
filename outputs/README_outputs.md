# Figuras y tablas (`/outputs`)

Resultados generados por los scripts 04 a 08 (las figuras, por el 04, el 07 y el 08). Se citan en los documentos de `/docs`.

## Contenido

**`figuras/`** (`.png`, 300 dpi)

| Archivo | Descripción |
| --- | --- |
| `01_histograma_ingreso_minimos.png` | Distribución del ingreso laboral en múltiplos del mínimo, 2025 vs. 2026 |
| `02_histograma_bins_anchos.png` | Lo mismo con barras más anchas |
| `03_boxplot_ingreso_anios.png` | Box plot del ingreso en mínimos por año, 2023-2026 |
| `04_tasa_informalidad.png` | Tasa de informalidad mensual, 2023-2026 |
| `05_ingreso_formal_informal.png` | Ingreso laboral promedio de formales e informales, 2023-2026 |
| `07_tasa_informalidad_nacional_32_areas.png` | Entrega final: tasa de informalidad mensual, un panel para el total nacional y otro para las 32 áreas (script 07) |
| `08_mapa_fraccion_afectada.png` | Entrega final: mapa de la fracción afectada por área, 2025 (script 08) |
| `08_mapa_kaitz.png` | Entrega final: mapa del índice de Kaitz por área, 2025 (script 08) |
| `07_histograma_ingreso_minimos.png` | Entrega final: distribución del ingreso en múltiplos del mínimo, 32 áreas, 2025 y 2026 (script 07) |
| `10_tendencias_fa_alta_baja.png` | Entrega final: informalidad mensual de las áreas con fracción afectada alta y baja (script 10) |
| `10_estudio_eventos_trimestral.png` y `10_estudio_eventos_mensual.png` | Entrega final: estudio de eventos por trimestre (cuerpo) y por mes (anexo) (script 10) |
| `10_contribuciones.png` | Entrega final: descomposición del efecto en formales e informales (script 10) |
| `10_dispersion_fa_cambio.png` | Entrega final: fracción afectada contra el cambio de la informalidad por área (script 10) |
| `10_mapa_cambio_informalidad.png` | Entrega final: mapa del cambio de la informalidad, enero-agosto de 2025 a 2026 (script 10) |

**`tablas/`**

- `estadisticas_descriptivas.csv`: indicadores de la Tabla 1 de la primera entrega (enero-agosto de 2025 y 2026).
- `tabla1_presentacion.csv`, `serie_informalidad_ene_ago.csv`, `cambio_ingreso_figura10.csv` y `cifras_datos.csv`: cifras de la presentación y del guion (script 05), con la informalidad del DANE.
- `07_descriptivas_nacional_32_areas.csv` y `07_serie_informalidad_mensual.csv`: tabla descriptiva de la entrega final (enero-agosto de 2025 y 2026, total nacional y 32 áreas) y serie mensual de la informalidad por ámbito (script 07).
- `08_intensidad_por_area.csv`: por área, fracción afectada, mediana del ingreso, Kaitz, informalidad, ocupados (promedio mensual) y encuestados de 2025 (script 08). Es la entrada de los modelos.
- `08_ingreso_minimo_2025.csv`: en las 32 áreas y todo 2025, porcentaje de ocupados con ingreso positivo que reporta exactamente el mínimo y el mínimo más el auxilio, e ingreso más frecuente (script 08). Son cifras del texto de la sección de datos.
- `09_panel_area_mes.csv`: panel de 32 áreas × 44 meses con totales ponderados (población, PET, formales, informales, desocupados), conteos de encuestados y las tres medidas del resultado (script 09). `09_panel_departamento_mes.csv` es lo mismo por departamento.
- `09_controles_pet_2025.csv` y `09_departamentos_2025.csv`: intensidad, controles de la PET de 2025 y peso de los modelos, por área y por departamento (script 09).
- `09_resumen_variables_modelo.csv`: media, desviación, mínimo, cuartiles y máximo de las variables del modelo en las 32 áreas, con los decimales con que se muestran (script 09). Es la tabla de variables del anexo A2 del documento.
- `09_poblacion_por_area_2025.csv`: población, PET, ocupados, formales, informales y encuestados por área en 2025 (anexo A3; script 09).
- `09_flujo_datos.csv`: registros en cada paso, de los microdatos al panel de área y mes (script 09).
- `10_resultados_principales.csv`: efecto de las tres medidas, con y sin controles: coeficiente, error, efecto por rango intercuartil, intervalo, p-valor agrupado y de *wild bootstrap*, y efecto mínimo detectable (script 10).
- `10_robustez.csv`, `10_estudio_eventos.csv` y `10_cambio_por_area.csv`: placebos, sensibilidades y alternativas descartadas (Kaitz con la media y panel trimestral), coeficientes del estudio de eventos y cambio de la informalidad por área (script 10).
- `10_kaitz_media.csv`: compara el Kaitz con la mediana y con la media entre las 32 áreas (mínimo, máximo, coeficiente de variación, áreas que valen 1, rango intercuartil y correlación con la informalidad de 2025). Da las cifras de la tabla de alternativas del documento (script 10).
- `outputs/modelos/10_modelos_principales.rds`: los 14 modelos principales (objetos de `fixest`), para la Shiny App.
- `alza_minimo_nominal_real.csv`: alza nominal y real del salario mínimo en 2023-2026 y acumulado 2023-2025 (script 06). Pesos corrientes; el real descuenta la inflación del año anterior (dic/dic, columna `alza_real_pct`) o el promedio de enero-agosto (`alza_real_prom_ene_ago_pct`). En la fila acumulada, la inflación es la de diciembre de 2021 a diciembre de 2024 (la de los años previos a cada alza). Fuente: decretos del salario mínimo e IPC total nacional del DANE.

## Requisitos de la rúbrica

Toda figura y tabla debe ser autocontenida:

- [ ] Título claro que diga qué se muestra.
- [ ] Ejes con nombres legibles (no nombres de variables como `INGLABO`).
- [ ] Unidades explícitas (porcentaje, pesos, millones de personas, múltiplos del mínimo).
- [ ] Leyenda clara cuando hay colores o series.
- [ ] Fuente: "Fuente: Elaboración propia con datos de la GEIH (DANE)".

## Nomenclatura

Prefijo numérico y nombre descriptivo sin espacios (`04_tasa_informalidad.png`). Guardar con `ggsave(..., dpi = 300)`.
