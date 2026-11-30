# Plan de la entrega final y matriz de retroalimentación

Este documento organiza el documento final (máximo 5 páginas más anexo, semana 16), el script y la Shiny App. También registra cómo se responde a cada comentario recibido, porque la incorporación de la retroalimentación pesa 15 % de la nota (criterio 7 del enunciado). Para el nivel 5,0 hay que mostrar **cómo** se respondió a cada comentario, de la plenaria y del equipo pedagógico.

Estado: **propuesta**. Las decisiones abiertas están marcadas como **[Abierto]**.

---

## 1. Pregunta y estrategia (decidido el 29 de noviembre de 2026)

### 1.1 Pregunta

> ¿Las ciudades donde el salario mínimo pesaba más antes de 2026 tuvieron un aumento relativo mayor de la informalidad tras el alza de 23 % del salario mínimo?

La pregunta no menciona la descomposición en empleo formal e informal; esa explicación se desarrolla en el documento (secciones de metodología y resultados).

Frente a la primera entrega cambian tres cosas:

- **Un solo resultado: la informalidad.** El empleo formal e informal entran como su descomposición. El ingreso laboral deja de ser un resultado: solo se usa para construir el índice de Kaitz (ingreso mediano de 2025 por área).
- **El efecto que se estima es relativo.** Todas las áreas recibieron el alza al mismo tiempo, así que el efecto total no se puede identificar. Lo que se estima es cuánto más cambió la informalidad donde el mínimo pesaba más. El antes y el después nacional queda como contexto y motivación.
- **Cambios netos, no transiciones.** La GEIH encuesta hogares distintos cada mes y no sigue a las personas, así que no se observa a un formal que pasa a ser informal. Se observa cuántos formales e informales hay en cada área y mes. Los resultados se redactan como "compatibles con" un mecanismo.

### 1.2 Especificación principal

Panel de área `c` (32 áreas) y mes `t`, de enero de 2023 a agosto de 2026:

```
Y_ct = α_c + γ_t + β · (Kaitz_c × Post_t) + X_ct'δ + ε_ct
```

`α_c`: efectos fijos de área. `γ_t`: efectos fijos de año-mes. `Post_t` = 1 desde enero de 2026. `X_ct`: controles (**[Abierto]**, ver E2). Errores agrupados por área.

### 1.3 Tres formas de medir el resultado (alternativas metodológicas)

El criterio 4 de la rúbrica pide, para el nivel 5,0, justificar el método frente a alternativas. Se estiman las tres medidas y se comparan.

**Medida 1. Tasa de informalidad (resultado principal).** `Y = I / (I + F)`, informales sobre ocupados, en puntos porcentuales. Es la cifra oficial del DANE y la más fácil de comunicar. No dice si el cambio viene de los formales o de los informales.

**Medida 2. Descomposición en logaritmos.** Se estima el mismo modelo con tres resultados:

| Resultado | β responde |
| --- | --- |
| `ln(I / F)` | ¿Subió más la informalidad relativa donde el Kaitz es alto? |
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

- **Tendencias paralelas:** la gráfica de áreas con Kaitz alto frente a bajo y el estudio de eventos (P1).
- **Placebo 2024-2025:** con `Post` = 1 desde enero de 2025.
- **Pocos clústeres:** wild cluster bootstrap y efecto mínimo detectable (E5).
- **Sensibilidad:** sin agosto de 2026 (terremoto), con el Kaitz de otra ventana y por departamento.

### 1.5 Otras alternativas consideradas y descartadas

| Alternativa | Por qué no es la principal |
| --- | --- |
| Antes y después nacional | No tiene contrafactual: mezcla el alza con la coyuntura de 2026. Queda como contexto |
| Kaitz binario (alto o bajo) | Pierde información y depende del punto de corte. Se usa solo en la gráfica de tendencias |
| Regresión individual con microdatos | No suma variación del tratamiento, que sigue siendo de 32 áreas. Queda como robustez de la medida 1 |

---

## 2. Matriz de retroalimentación

### 2.1 Comentarios de la presentación (18 de noviembre de 2026)

| # | Fuente | Comentario | Qué haremos | Dónde va | Depende de |
| --- | --- | --- | --- | --- | --- |
| P1 | Plenaria (co-evaluación) | Agregar la gráfica de diferencias en diferencias y de tendencias paralelas | Dos gráficas. (a) La informalidad mensual 2023-2026 de las áreas con Kaitz alto frente a las de Kaitz bajo (por terciles o por encima y debajo de la mediana), con una línea en enero de 2026. Antes de 2026 las líneas deberían moverse juntas. (b) Un estudio de eventos con los coeficientes por trimestre y sus intervalos. Antes de 2026 los coeficientes deberían ser cercanos a cero | (a) Metodología; (b) Resultados | Kaitz por área; script de modelos |
| E1 | Equipo pedagógico | Añadir mapas | Un mapa del Kaitz por área (dónde pesa más el mínimo) y otro del cambio de la informalidad 2025→2026. Las 32 áreas son capitales: se pinta el departamento de cada capital o se pone un punto por ciudad | Datos/EDA (Kaitz); Resultados (cambio) | Shapefile del Marco Geoestadístico Nacional del DANE; paquete `sf` |
| E2 | Equipo pedagógico | Aclarar cuáles fueron los controles | Listar los controles de `X_ct` (participación por nivel educativo, edad media, proporción de hombres) y explicar por qué van: el Kaitz alto puede coincidir con una mano de obra menos educada. La tabla de resultados va con y sin controles | Metodología; tabla de resultados | **[Abierto]** lista final de controles |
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
| PE5 | Análisis preliminar | Gráficos ilegibles; eje de 0-100 % que aplana la variación; ingresos en pesos corrientes; se muestra la media de los formales y la hipótesis habla de la parte baja | Rehacer las figuras con un tamaño legible y ejes ajustados. El ingreso deja de ser resultado: se responde que se acotó la pregunta y se conserva solo la gráfica de concentración en el mínimo, que muestra que el alza se cumplió y motiva el Kaitz | Descriptivas; anexo |
| PE6 | Storytelling | Separar las tres explicaciones de la tensión con la hipótesis | (i) El efecto se concentra donde el mínimo pesa más: el DiD con Kaitz. (ii) Otras vías de ajuste: la descomposición en formales, informales y ocupación (sección 1.3). (iii) Periodo corto: el estudio de eventos mes a mes y la discusión de limitaciones | Resultados; Conclusiones |

### 2.3 Respuesta a "32 ciudades puede ser muy poco" (E5 y PE4)

Las 32 áreas son todas las que la GEIH identifica con `AREA`; no se pueden ampliar. La respuesta tiene cuatro partes:

1. **Cuantificar la limitación.** Reportar el efecto mínimo detectable. Un cálculo ilustrativo da cerca de 12 puntos de informalidad por unidad de Kaitz.
2. **Inferencia para pocos clústeres.** Además de los errores agrupados por área, usar el wild cluster bootstrap (`fwildclusterboot`).
3. **Microdatos.** Estimar una regresión individual de la probabilidad de ser informal, ponderada con `FEX_C18`. Mejora la precisión de los controles, pero la variación del tratamiento sigue viniendo de 32 áreas, y así se dirá.
4. **Robustez por departamento.** El Kaitz y los resultados por departamento incluyen cabeceras y zona rural y cubren todo el país, no solo las capitales.

Mensaje para el documento: con 32 áreas solo se detectan efectos grandes; por eso se complementa con microdatos, inferencia para pocos clústeres y una versión departamental.

---

## 3. Estructura del documento

| Sección | Páginas aprox. | Insumos que ya existen | Pendiente |
| --- | --- | --- | --- |
| Introducción | 0,75 | Motivación y literatura de la primera entrega; tabla del alza nominal y real (script 06) | Pregunta nueva (sección 1.1), PE2 |
| Datos | 1 | Panel de 43 columnas, definición de informalidad del DANE, 32 áreas | PE3, E4, E6 |
| Estadísticas descriptivas y EDA | 0,75 + anexo | Gráficos del script 04 y cifras del script 05 | PE5, E1 (mapa del Kaitz), las 8 inconsistencias de la presentación (`Registro_de_cambios.md`, 17 de noviembre, sección 4) |
| Metodología | 1 | Especificación de diferencias en diferencias con Kaitz continuo | Secciones 1.2 a 1.5, E2, E5, P1(a), PE4 |
| Resultados | 1,25 | Nada todavía | Tabla de las tres medidas, gráfica de contribuciones, P1(b), E1 (mapa del cambio), PE6, placebo, sensibilidades |
| Conclusiones | 0,25 | — | Responder la pregunta: reasignación o destrucción |
| Referencias y anexo | Sin límite | — | Tablas completas, figuras secundarias y la tabla de respuesta a los comentarios |

Formato sugerido: Quarto o R Markdown, para que las cifras salgan de los scripts y se exporte a PDF o Word.

---

## 4. Orden de trabajo

1. **Decisiones metodológicas [Abierto]:** ventana y medida del Kaitz; dos periodos o panel 2023-2026; ponderación de las áreas; lista de controles (E2).
2. **Script 02:** exportar por área y mes los formales, los informales, la PET y la población ponderados, y los conteos sin ponderar (E4, E6, medidas 2 y 3).
3. **Kaitz por área** y mapas (E1).
4. **Script de modelos (`fixest`):** las tres medidas, gráfica de tendencias, estudio de eventos, placebo, wild bootstrap, versión departamental, sensibilidad sin agosto de 2026 (P1, E2, E5).
5. **Rehacer las figuras** del script 04 (PE5).
6. **Redactar el documento.**
7. **Shiny App** con la historia, las series por área, los mapas, el gráfico de Kaitz contra cambio y la descomposición.
8. **Tabla de respuesta a los comentarios** en el anexo, a partir de la sección 2 de este plan.

El script 03 de deflactación deja de ser necesario, porque el ingreso ya no es un resultado. El Kaitz usa el mínimo y la mediana del mismo año, así que no requiere deflactar.
