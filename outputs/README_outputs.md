# Figuras y tablas (`/outputs`)

Resultados generados por los scripts 04, 05 y 06 (las figuras, solo por el 04). Se citan en los documentos de `/docs`.

## Contenido

**`figuras/`** (`.png`, 300 dpi)

| Archivo | Descripción |
| --- | --- |
| `01_histograma_ingreso_minimos.png` | Distribución del ingreso laboral en múltiplos del mínimo, 2025 vs. 2026 |
| `02_histograma_bins_anchos.png` | Lo mismo con barras más anchas |
| `03_boxplot_ingreso_anios.png` | Box plot del ingreso en mínimos por año, 2023-2026 |
| `04_tasa_informalidad.png` | Tasa de informalidad mensual, 2023-2026 |
| `05_ingreso_formal_informal.png` | Ingreso laboral promedio de formales e informales, 2023-2026 |

**`tablas/`**

- `estadisticas_descriptivas.csv`: indicadores de la Tabla 1 de la primera entrega (enero-agosto de 2025 y 2026).
- `tabla1_presentacion.csv`, `serie_informalidad_ene_ago.csv`, `cambio_ingreso_figura10.csv` y `cifras_datos.csv`: cifras de la presentación y del guion (script 05), con la informalidad del DANE.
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
