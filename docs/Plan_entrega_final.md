# Plan de la entrega final y matriz de retroalimentación

Este documento organiza el documento final (máximo 5 páginas más anexo, semana 16), el script y la Shiny App. También registra cómo se responde a cada comentario recibido, porque la incorporación de la retroalimentación pesa 15 % de la nota (criterio 7 del enunciado). Para el nivel 5,0 hay que mostrar **cómo** se respondió a cada comentario, de la plenaria y del equipo pedagógico.

Estado: **propuesta**. Las decisiones abiertas están marcadas como **[Abierto]**.

---

## 1. Pregunta y estrategia (decidido el 29 de noviembre de 2026)

### 1.1 Pregunta

> ¿Las ciudades donde el salario mínimo pesaba más antes de 2026 tuvieron un aumento relativo mayor de la informalidad tras el alza de 23 % del salario mínimo?

La pregunta no menciona la descomposición en empleo formal e informal; esa explicación se desarrolla en el documento (secciones de metodología y resultados).

Frente a la primera entrega cambian tres cosas:

- **Un solo resultado: la informalidad.** El empleo formal e informal entran como su descomposición. El ingreso laboral deja de ser un resultado: solo se usa para medir cuánto pesaba el mínimo en cada área en 2025 (fracción afectada y Kaitz, sección 1.2).
- **El efecto que se estima es relativo.** Todas las áreas recibieron el alza al mismo tiempo, así que el efecto total no se puede identificar. Lo que se estima es cuánto más cambió la informalidad donde el mínimo pesaba más. El antes y el después nacional queda como contexto y motivación.
- **Cambios netos, no transiciones.** La GEIH encuesta hogares distintos cada mes y no sigue a las personas, así que no se observa a un formal que pasa a ser informal. Se observa cuántos formales e informales hay en cada área y mes. Los resultados se redactan como "compatibles con" un mecanismo.

### 1.2 Especificación principal (decidida el 29 de noviembre de 2026)

**Idea.** El mínimo es nacional y todas las áreas recibieron el alza al mismo tiempo, así que no hay grupo de control "puro". Lo que cambia entre áreas es la **intensidad**: cuántos trabajadores quedan obligados por el alza. Se compara el cambio de la informalidad antes y después de enero de 2026 entre áreas con distinta intensidad (diferencias en diferencias con intensidad continua, como Card, 1992).

**Intensidad del tratamiento: fracción afectada (medida principal).**

```
FA_c = ocupados del área c con $1.423.500 ≤ INGLABO < $1.750.905 en 2025 / ocupados con INGLABO > 0 en 2025
```

Ponderada con `FEX_C18`, con todo 2025 (enero a diciembre), antes del tratamiento. Son los trabajadores a los que el alza obliga a subir el pago: quien ganaba menos que el mínimo viejo ya estaba por fuera de la norma y quien ganaba más que el nuevo no se ve tocado. En las 32 áreas va de 8,6 % a 38,3 % (mitad central: 17 % a 27 %).

- **Umbrales sin auxilio de transporte.** En 2025, el 10 % de los ocupados reporta exactamente $1.423.500 y solo el 1,2 % reporta el mínimo más el auxilio ($1.623.500): quien gana el mínimo lo reporta sin auxilio. Por eso los umbrales (y el numerador del Kaitz) usan el mínimo solo.
- **Por qué no el Kaitz como principal** (cálculo exploratorio con 2025, 32 áreas):
  - *Casi no varía.* Con la mediana de todos los ocupados, en 11 de las 32 áreas la mediana es exactamente el mínimo y el Kaitz vale 1,00; la mitad central va de 0,95 a 1,00.
  - *Falla el placebo.* Las áreas con Kaitz alto ya reducían su informalidad más rápido antes del alza (placebo 2024: t ≈ −3,1). El Kaitz está muy correlacionado con la informalidad de 2025 (0,69), así que funciona casi como un indicador de "ciudad informal", y esas ciudades tienen su propia tendencia. Con la fracción afectada, los placebos de 2024 y 2025 dan t ≈ −0,3 y −0,5.
  - *Con la media no mejora.* El Kaitz con la media varía más (0,49 a 1,01), pero se correlaciona aún más con la informalidad (0,78) y el placebo de 2024 falla igual (t ≈ −4,2).
  - Las dos medidas ordenan distinto a las áreas (correlación −0,17 con la mediana). Kaitz alto: áreas pobres donde la mayoría gana por debajo del mínimo. Fracción afectada alta: áreas con mucha gente en la franja que el alza obliga a subir.
- **El Kaitz queda como alternativa:** `Kaitz_c = $1.423.500 / mediana de INGLABO de todos los ocupados del área en 2025`. Se estima, se reporta su placebo y se explica por qué no es la principal.

**Modelo.** Panel de área `c` (32 áreas) y mes `t`, de enero de 2023 a agosto de 2026:

```
Y_ct = α_c + γ_t + β · (FA_c × Post_t) + (Z_c,2025 × Post_t)'δ + ε_ct
```

- `α_c`: efectos fijos de área. Absorben las diferencias permanentes de nivel entre áreas.
- `γ_t`: efectos fijos de año-mes. Absorben todo lo común al país en cada mes: el alza misma, la coyuntura y la estacionalidad. Por eso `β` es un efecto **relativo**.
- `Post_t` = 1 desde enero de 2026.
- `β`: cuánto más cambió la informalidad, desde enero de 2026, en las áreas con mayor fracción afectada. Se reporta como la diferencia entre un área del percentil 75 y una del percentil 25 de `FA_c`.
- **Controles (E2):** `Z_c,2025` son características de la **población en edad de trabajar** de 2025, fijas e interactuadas con `Post_t`: participación por nivel educativo, edad media y proporción de hombres, más la tasa de informalidad de 2025. Se usan la PET y 2025 (no los ocupados de cada mes) porque el alza puede cambiar quién trabaja; un control afectado por el tratamiento absorbería parte del efecto. La tasa de informalidad de 2025 × `Post` controla que las áreas más informales sigan su propia tendencia de convergencia.
- **Ponderación:** por los ocupados del área en 2025 (peso fijo). El resultado es el del trabajador promedio y las áreas pequeñas, más ruidosas, pesan menos. Sin ponderar, como robustez.
- **Errores** agrupados por área y wild cluster bootstrap.
- **Frecuencia:** panel **mensual**, 32 × 44 = **1.408 observaciones**. La precisión no depende del número de filas sino de las 32 áreas (el tratamiento es fijo por área y los errores se agrupan por área). Promediar a trimestres daría casi el mismo `β`; se elige el mes porque no pierde filas y porque el periodo posterior (enero a agosto) no cierra en trimestres. El estudio de eventos se agrupa por trimestre en el cuerpo para que el gráfico se lea, y va por mes en el anexo.
- **Agosto de 2026 se queda.** El terremoto del 10 de agosto se refleja en septiembre, que está fuera de la muestra. No hay sensibilidad "sin agosto".

**Qué mide `β`.** El mínimo sube todos los años (16 % en 2023, 12,1 % en 2024, 9,5 % en 2025). Los años previos no son "sin tratamiento", sino alzas habituales. `β` mide el efecto de un alza **excepcionalmente grande** (23 %) frente a las habituales.

### 1.3 Tres formas de medir el resultado (alternativas metodológicas)

El criterio 4 de la rúbrica pide, para el nivel 5,0, justificar el método frente a alternativas. Se estiman las tres medidas y se comparan.

**Medida 1. Tasa de informalidad (resultado principal).** `Y = I / (I + F)`, informales sobre ocupados, en puntos porcentuales. Es la cifra oficial del DANE y la más fácil de comunicar. No dice si el cambio viene de los formales o de los informales.

**Medida 2. Descomposición en logaritmos.** Se estima el mismo modelo con tres resultados:

| Resultado | β responde |
| --- | --- |
| `ln(I / F)` | ¿Subió más la informalidad relativa donde la fracción afectada es alta? |
| `ln(F)`, formales ponderados | ¿Crecieron menos los formales? |
| `ln(I)`, informales ponderados | ¿Crecieron más los informales? |

Se cumple de forma exacta que `β[ln(I/F)] = β[ln I] − β[ln F]`. El efecto se reparte entre una contribución de los formales y otra de los informales. Su debilidad es que los niveles absorben el crecimiento de la población de cada área y son ruidosos en las áreas pequeñas.

**Medida 3. Tasas sobre la población en edad de trabajar (PET).** Se estima el modelo con:

| Resultado | β responde |
| --- | --- |
| Tasa de empleo formal `F / PET` | ¿Cayó más la proporción de la población con empleo formal? |
| Tasa de empleo informal `I / PET` | ¿Subió más la proporción de la población con empleo informal? |
| Tasa de ocupación `(F + I) / PET` | ¿Cambió el empleo total? |

Se cumple de forma exacta que `β[ocupación] = β[formal] + β[informal]`. Esta medida no depende del tamaño de la población del área y, además, distingue dos historias:

- **Reasignación:** la tasa formal baja, la informal sube y la ocupación no cambia. El empleo se mueve de formal a informal sin pérdida neta.
- **Destrucción:** la tasa formal baja, la informal no compensa y la ocupación cae. El alza costó empleo, no solo formalidad.

La tasa de informalidad (medida 1) no distingue entre estas dos historias, y por eso esta medida la complementa.

**Cómo se reporta.** En el texto: una tabla con la medida 1 y las descomposiciones 2 y 3, con y sin controles. Una gráfica de barras con las contribuciones de formales e informales. Si las tres medidas cuentan la misma historia, el resultado es robusto a cómo se mida. Si no coinciden, se explica por qué (población, áreas pequeñas).

### 1.4 Validación e inferencia

- **Supuesto de identificación:** sin el alza de 23 %, la informalidad habría evolucionado igual en áreas con fracción afectada alta y baja.
- **Tendencias paralelas:** la gráfica de áreas con fracción afectada alta frente a baja (corte en la mediana) y el estudio de eventos, con el último trimestre de 2025 como referencia (P1). El estudio de eventos va **por trimestre en el cuerpo** del documento (unos 14 coeficientes, más estables) y **por mes en el anexo** (sirve además para la robustez mes a mes de PE4). Se revisa si hay anticipación en diciembre de 2025, cuando se anunció el alza, y se marca que el tercer trimestre de 2026 solo tiene julio y agosto.
  - Lo que se prueba es que no haya una tendencia **distinta** entre áreas antes del alza: que la informalidad baje en todas no es problema, porque lo absorben los efectos fijos de mes. El supuesto se refiere a 2026 sin alza, que no se observa, así que se redacta como "consistente con tendencias paralelas" y no como "se cumple el supuesto".
- **Placebo 2024 y 2025:** con `Post` = 1 desde enero del año placebo.
- **Pocos clústeres:** wild cluster bootstrap y efecto mínimo detectable (E5, sección 2.3).
- **Sensibilidad:**
  - Kaitz como medida de intensidad.
  - Sin ponderar.
  - Colapsado a antes y después: enero–agosto de 2026 frente a enero–agosto de 2025. Son 64 observaciones y es robusto a la correlación serial (Bertrand, Duflo y Mullainathan, 2004).
  - Por departamento.
- **No se incluyen** sensibilidades por choques regionales (ciudades de frontera, terremoto).

### 1.5 Otras alternativas consideradas y descartadas

| Alternativa | Por qué no es la principal |
| --- | --- |
| Antes y después nacional | No tiene contrafactual: mezcla el alza con la coyuntura de 2026. Queda como contexto |
| Kaitz (mínimo / mediana) como intensidad | Casi no varía (11 áreas valen exactamente 1) y falla el placebo de 2024. Queda como alternativa reportada (sección 1.2) |
| Kaitz con la media | Varía más, pero se correlaciona aún más con la informalidad y el placebo falla igual. Se menciona en el texto |
| Intensidad binaria (alta o baja) | Pierde información y depende del punto de corte. Se usa solo en la gráfica de tendencias |
| Panel trimestral | Da casi el mismo `β` con menos filas y deja un trimestre incompleto en 2026. Solo se usa para agrupar el estudio de eventos |
| Controles de los ocupados mes a mes | Pueden estar afectados por el alza (malos controles). Se usan características de la PET de 2025 |
| Regresión individual con microdatos | No suma variación del tratamiento, que sigue siendo de 32 áreas. Queda como robustez de la medida 1 |

---

## 2. Matriz de retroalimentación

### 2.1 Comentarios de la presentación (18 de noviembre de 2026)

| # | Fuente | Comentario | Qué haremos | Dónde va | Depende de |
| --- | --- | --- | --- | --- | --- |
| P1 | Plenaria (co-evaluación) | Agregar la gráfica de diferencias en diferencias y de tendencias paralelas | Dos gráficas. (a) La informalidad mensual 2023-2026 de las áreas con fracción afectada alta frente a las de fracción afectada baja (por encima y debajo de la mediana), con una línea en enero de 2026. Antes de 2026 las líneas deberían moverse juntas. (b) Un estudio de eventos con los coeficientes por trimestre y sus intervalos. Antes de 2026 los coeficientes deberían ser cercanos a cero | (a) Metodología; (b) Resultados | Fracción afectada por área; script de modelos |
| E1 | Equipo pedagógico | Añadir mapas | Un mapa de la fracción afectada por área (dónde pesa más el mínimo) y otro del cambio de la informalidad 2025→2026. Las 32 áreas son capitales: se pinta el departamento de cada capital o se pone un punto por ciudad | Datos/EDA (fracción afectada); Resultados (cambio) | Shapefile del Marco Geoestadístico Nacional del DANE; paquete `sf` |
| E2 | Equipo pedagógico | Aclarar cuáles fueron los controles | **Resuelto:** características de la PET de 2025 × `Post` (participación por nivel educativo, edad media, proporción de hombres) más la tasa de informalidad de 2025 × `Post` (sección 1.2). Explicar por qué van (la intensidad puede coincidir con una mano de obra distinta o con áreas que convergen) y por qué se fijan en 2025 y en la PET (evitar malos controles). La tabla de resultados va con y sin controles | Metodología; tabla de resultados | — |
| E3 | Equipo pedagógico | Aclarar el hilo de la historia | **Resuelto:** una sola pregunta sobre la informalidad, descompuesta en empleo formal e informal (sección 1). Cada sección abre con su mensaje | Todo el documento | — |
| E4 | Equipo pedagógico | Hacer énfasis en cómo se usaron los datos | Diagrama del flujo con el número de observaciones en cada paso: microdatos mensuales → panel de 3.961.345 personas → agregación ponderada por área y mes → modelo. Incluir los filtros, el uso de `FEX_C18` y el paso de persona a área | Datos | Exportar conteos (script 02) |
| E5 | Equipo pedagógico | La muestra de 32 ciudades puede ser muy baja | Ver la sección 2.3 | Metodología; Resultados | Script de modelos |
| E6 | Equipo pedagógico | Añadir datos de la población | Reportar por área la población, la PET, los ocupados (ponderados y en muestra), los formales y los informales | Datos; anexo | Script 02 |

### 2.2 Comentarios de la primera entrega (`notas_primera_entrega.xlsx`)

| # | Criterio | Comentario | Qué haremos | Dónde va |
| --- | --- | --- | --- | --- |
| PE1 | Pregunta | Algo amplia porque abarca tres resultados | **Resuelto:** se acota a la informalidad (sección 1.1) | Introducción |
| PE2 | Motivación | El contexto jurídico se cita a través de la prensa | Citar el Decreto 1469 de 2025, el Decreto 159 de 2026 y el auto del Consejo de Estado (radicado 11001-03-25-000-2026-00004-00) | Introducción; Referencias |
| PE3 | Datos | No dicen cuántas ciudades hay ni con qué variable se definen | Decir que son 32 áreas, definidas con la variable `AREA`, y aclarar qué cifras son nacionales y cuáles de las 32 áreas | Datos |
| PE4 | Metodología | Falta discutir cuántas ciudades habrá (poder estadístico) y cómo tratar la incertidumbre jurídica | Poder estadístico: ver la sección 2.3. Incertidumbre: el mínimo de $1.750.905 rigió todo 2026 (el Decreto 159 mantuvo el valor durante la suspensión), así que se trata como parte del tratamiento; robustez con el efecto mes a mes | Metodología |
| PE5 | Análisis preliminar | Gráficos ilegibles; eje de 0-100 % que aplana la variación; ingresos en pesos corrientes; se muestra la media de los formales y la hipótesis habla de la parte baja | Rehacer las figuras con un tamaño legible y ejes ajustados. El ingreso deja de ser resultado: se responde que se acotó la pregunta y se conserva solo la gráfica de concentración en el mínimo, que muestra que el alza se cumplió y motiva la fracción afectada | Descriptivas; anexo |
| PE6 | Storytelling | Separar las tres explicaciones de la tensión con la hipótesis | (i) El efecto se concentra donde el mínimo pesa más: el DiD con la fracción afectada. (ii) Otras vías de ajuste: la descomposición en formales, informales y ocupación (sección 1.3). (iii) Periodo corto: el estudio de eventos mes a mes y la discusión de limitaciones | Resultados; Conclusiones |

### 2.3 Respuesta a "32 ciudades puede ser muy poco" (E5 y PE4)

Las 32 áreas son todas las que la GEIH identifica con `AREA`; no se pueden ampliar. La regresión tiene 1.408 observaciones (32 áreas × 44 meses), pero la información efectiva viene de 32 áreas: el tratamiento es fijo por área y los errores se agrupan por área. Cada celda área-mes tiene entre 94 y 1.450 ocupados encuestados (mediana 736), y la tasa mensual de un área se mueve unos 3,9 puntos solo por ruido. Card (1992) estimó este mismo diseño con 51 estados. La respuesta tiene cuatro partes:

1. **Cuantificar la limitación.** Reportar el efecto mínimo detectable (80 % de poder, 5 % de significancia). Un cálculo exploratorio con los cambios de 2024 y 2025 da **1,6 a 1,9 puntos de informalidad por una desviación estándar más de fracción afectada** (0,9 a 1,1 puntos con el Kaitz). Es decir, con 32 áreas se detectan diferencias de 1 a 2 puntos entre áreas más y menos expuestas; un efecto menor no se distingue del ruido, y así se dirá. Se recalcula con enero–agosto en el script de modelos.
2. **Inferencia para pocos clústeres.** Además de los errores agrupados por área, usar el wild cluster bootstrap, programado a mano con `fixest` (sección 4.1).
3. **Microdatos.** Estimar una regresión individual de la probabilidad de ser informal, ponderada con `FEX_C18`. Mejora la precisión de los controles, pero la variación del tratamiento sigue viniendo de 32 áreas, y así se dirá.
4. **Robustez por departamento.** La fracción afectada y los resultados por departamento incluyen cabeceras y zona rural y cubren todo el país, no solo las capitales.

Mensaje para el documento: con 32 áreas solo se detectan efectos de al menos 1 a 2 puntos; por eso se complementa con microdatos, inferencia para pocos clústeres y una versión departamental.

---

## 3. Estructura del documento

| Sección | Páginas aprox. | Insumos que ya existen | Pendiente |
| --- | --- | --- | --- |
| Introducción | 0,75 | Motivación y literatura de la primera entrega; tabla del alza nominal y real (script 06) | Pregunta nueva (sección 1.1), PE2 |
| Datos | 1 | Panel de 43 columnas, definición de informalidad del DANE, 32 áreas | PE3, E4, E6 |
| Estadísticas descriptivas y EDA | 0,75 + anexo | Gráficos del script 04 y cifras del script 05 | PE5, E1 (mapa de la fracción afectada), las 8 inconsistencias de la presentación (`Registro_de_cambios.md`, 17 de noviembre, sección 4) |
| Metodología | 1 | Especificación de diferencias en diferencias con intensidad continua (fracción afectada) | Secciones 1.2 a 1.5, E2, E5, P1(a), PE4 |
| Resultados | 1,25 | Nada todavía | Tabla de las tres medidas, gráfica de contribuciones, P1(b), E1 (mapa del cambio), PE6, placebo, sensibilidades |
| Conclusiones | 0,25 | — | Responder la pregunta: reasignación o destrucción |
| Referencias y anexo | Sin límite | — | Tablas completas, figuras secundarias y la tabla de respuesta a los comentarios |

Formato sugerido: Quarto o R Markdown (paquetes `quarto` o `rmarkdown`), para que las cifras salgan de los scripts y se exporte a PDF o Word.

---

## 4. Orden de trabajo

### 4.1 Paquetes

La entrega se construye con los paquetes vistos en clase (`docs/lista_de_paquetes_en_clase_r.md`):

| Parte de la entrega | Paquetes |
| --- | --- |
| Manipulación y agregación por área | `dplyr`, `tidyr`, `lubridate` |
| Modelo DiD, estudio de eventos, placebos | `fixest` (`feols`, `i()` para el estudio de eventos, errores agrupados por área) |
| Wild cluster bootstrap | Programado a mano con `fixest`: un bucle que reestima el modelo cambiando al azar el signo de los residuos de cada área (pesos de Rademacher, hipótesis nula impuesta). Reemplaza a `fwildclusterboot`, que no está en la lista y salió de CRAN |
| Tablas de resultados | `modelsummary` |
| Gráficas (tendencias, estudio de eventos, contribuciones) | `ggplot2`, `scales`, `ggrepel` |
| Mapas | `sf` + `geom_sf()`, `BAMMtools` (cortes de Jenks); `leaflet` en la app |
| Documento | `quarto` o `rmarkdown` |
| Shiny App | `shiny`, `shinydashboard`, `plotly`, `DT` |

Fuera de la lista se mantienen `arrow` (lectura de los parquet de la GEIH; el panel en CSV pesa 630 MB) y `here` (rutas relativas), que ya usan los scripts 01 a 06.

### 4.2 Pasos

1. ~~**Decisiones metodológicas**~~ **Resuelto (29 de noviembre de 2026):** fracción afectada de 2025 como intensidad y Kaitz como alternativa; panel mensual; ponderación por ocupados de 2025; controles de la PET de 2025 × `Post` (sección 1.2). Sigue abierto qué áreas incluir (la propuesta es las 32).
2. ~~**Script 02:** exportar por área y mes los formales, los informales, la PET y la población.~~ **Hecho (29 de noviembre de 2026)** en el script 09 (el 02 no se modifica): panel de área y mes, controles de la PET de 2025, población por área (E6), flujo de los datos (E4) y panel por departamento.
3. ~~**Fracción afectada y Kaitz por área** y mapas (E1).~~ **Hecho (29 de noviembre de 2026):** script 08. Falta el mapa del cambio de la informalidad, que va con los resultados.
4. ~~**Script de modelos (`fixest`).**~~ **Hecho (29 de noviembre de 2026):** script 10, con las tres medidas, tendencias, estudio de eventos, placebos, *wild bootstrap*, efecto mínimo detectable, sensibilidades y mapa del cambio (P1, E1, E2, E5). Las tablas se arman con `kable` a partir de los CSV, no con `modelsummary`.
5. ~~**Rehacer las figuras** del script 04 (PE5).~~ **Hecho (29 de noviembre de 2026):** script 07, con la tabla descriptiva nacional y de las 32 áreas (PE3).
6. **Redactar el documento** en `docs/Entrega_final.qmd`. El esqueleto (29 de noviembre de 2026) ya tiene redactadas las correcciones que no dependen de scripts (PE1, PE2, E2, E3 y parte de PE3, PE4 y E5) y marca el resto como `[Pendiente · código]`.
7. **Shiny App** con la historia, las series por área, los mapas, el gráfico de fracción afectada contra cambio y la descomposición.
8. **Tabla de respuesta a los comentarios** en el anexo, a partir de la sección 2 de este plan.

El script 03 de deflactación deja de ser necesario, porque el ingreso ya no es un resultado. La fracción afectada y el Kaitz comparan ingresos de 2025 con mínimos en pesos de su año, así que no requieren deflactar.
