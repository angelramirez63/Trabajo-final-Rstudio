# Trabajo final – Taller de programación aplicada a R

Repositorio del trabajo final del taller de R (Universidad de los Andes).

**Pregunta de investigación:** ¿Las ciudades donde el salario mínimo pesaba más antes de 2026 tuvieron un aumento relativo mayor de la informalidad tras el alza de 23 % del salario mínimo (de $1.423.500 a $1.750.905)? El peso del mínimo se mide con la fracción de ocupados que en 2025 ganaba entre el mínimo viejo y el nuevo (el índice de Kaitz queda como alternativa), y el cambio de la informalidad se descompone en empleo formal e informal (ver `docs/Plan_entrega_final.md`).

**Datos:** microdatos de la Gran Encuesta Integrada de Hogares (GEIH) del DANE, enero de 2022 a agosto de 2026, más el IPC del DANE (para el alza real del mínimo y la canasta básica). El panel incluye 2022, pero los análisis y la presentación usan de enero de 2023 a agosto de 2026 (44 meses): en 2022, 8 de las 32 áreas no traen la variable `AREA`.

## Estructura del repositorio

```text
Trabajo-final-Rstudio
├── README.md
├── .gitignore
├── data
│   ├── raw                  <- Microdatos GEIH en parquet: raw/<año>/<mes>/<módulo>.parquet
│   │                           (2022 a agosto de 2026; 4 módulos por mes)
│   ├── externos             <- Fuentes complementarias (IPC del DANE, sep. 2026)
│   └── procesada            <- Bases construidas por los scripts
│       ├── geih_panel_2022_2026_clean.parquet  <- Panel apilado persona-mes (salida del script 01)
│       ├── Base_Departamentos_GEIH.csv         <- Indicadores por departamento, año y mes (script 02)
│       ├── Base_Areas_GEIH.csv                 <- Indicadores por ciudad/área metropolitana (AREA), año y mes (script 02)
│       └── geih_informalidad_2022_2026.parquet <- Clasificación formal/informal (DANE) por persona y mes (script 02)
├── scripts                  <- Scripts de R, en orden numérico
│   ├── README_scripts.md
│   ├── 00_replicacion.R     <- Script de replicación: corre todo y genera el PDF
│   ├── primera_entrega      <- Panel, informalidad y cifras de la primera entrega (no se modifican)
│   │   ├── 01_importar_y_apilar.R
│   │   ├── 02_limpieza_filtros.R
│   │   ├── 04_graficos_descriptivos.R
│   │   ├── 05_cifras_presentacion.R
│   │   └── 06_alza_real_minimo.R
│   └── segunda_entrega      <- Entrega final (07 a 10: análisis; 11: arma la carpeta de entregables)
├── entregables              <- Lo único que se entrega: replicacion.R (autocontenido), Entrega_final.pdf
│                               y, más adelante, la Shiny App (el PDF lo copia el script 11; los datos no se entregan)
├── outputs
│   ├── figuras              <- Gráficos .png (01 a 05: primera entrega; 07: entrega final)
│   └── tablas               <- Tablas .csv
└── docs                     <- Entregas, enunciado y rúbricas
```

## Estado del trabajo

| Componente | Estado |
| --- | --- |
| Importación y apilamiento (script 01) | Listo |
| Limpieza e informalidad por departamento (script 02) | Listo |
| Deflactación con IPC (script 03) | Ya no es necesaria: el ingreso dejó de ser un resultado |
| Alza nominal y real del mínimo (script 06) | Listo |
| Gráficos y estadísticas descriptivas (script 04) | Listo (primera entrega) |
| Presentación (15 min según la rúbrica de presentaciones) | Presentada el 18 de noviembre de 2026 (v3 en `docs/`) |
| Estadísticas descriptivas de la entrega final (script 07) | Listo |
| Fracción afectada, índice de Kaitz y mapas (script 08) | Listo |
| Panel de área y mes (script 09) y diferencias en diferencias (script 10) | Listo |
| Shiny App (script 12) | Lista; también es la sección 8 de `entregables/replicacion.R` |
| Documento final (máx. 5 páginas) | Listo: `docs/Entrega_final.qmd`, cuerpo en 5 páginas y anexos A1 a A9 |
| Script de replicación autocontenido (`entregables/replicacion.R`) | Listo; corre completo desde los microdatos en unos 9 minutos |
| Carpeta de entregables y `entregables_G8.zip` (script 11) | Listo; el PDF y el zip no se versionan: se generan con `00_replicacion.R` |

## Cómo reproducir

1. Clonar el repositorio (la carpeta `.git` permite a `here` ubicar la raíz).
2. Tener los datos en `data/raw/` con la estructura descrita arriba.
3. Ejecutar `scripts/00_replicacion.R`, que corre los scripts en orden y genera `docs/Entrega_final.pdf` (con `construir_panel <- TRUE` reconstruye el panel desde los microdatos) (ver `scripts/README_scripts.md`).

## Trazabilidad

Los cambios hechos a la documentación y su motivo están en `docs/Registro_de_cambios.md`.
