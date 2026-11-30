# Registro de cambios de la documentación

Aquí se anota qué se cambió en los archivos de documentación, cuándo y por qué, para que cualquiera del grupo pueda reconstruir las decisiones. Cada entrada nueva va arriba.

---

## 29 de noviembre de 2026 · Paquetes de la entrega final

**Qué se decidió.** La entrega se construye con los paquetes vistos en clase (`docs/lista_de_paquetes_en_clase_r.md`). El wild cluster bootstrap se programa a mano con `fixest` en lugar de `fwildclusterboot`, que no está en la lista y salió de CRAN. Se mantienen `arrow` y `here`, que ya usan los scripts 01 a 06.

**Archivos actualizados:** `Plan_entrega_final.md` (nueva sección 4.1 con la tabla de paquetes; 2.3 y 3) y `Guia_base_de_datos_y_metodologia.md` (secciones 4.4 y 4.6). Se agrega `lista_de_paquetes_en_clase_r.md` y su fila en `README_docs.md`.

**Shapefile del MGN (DANE).** Se versiona el de departamentos (`data/raw/shapefiles/MGN_DPTO_POLITICO.*`, 16 MB, 33 polígonos), que cruza directo con `AREA` por `DPTO_CCDGO`. El de municipios (93 MB) queda en `.gitignore` por su tamaño.

---

## 29 de noviembre de 2026 · Diseño del modelo de diferencias en diferencias

**Qué se decidió.** Se cierran las decisiones metodológicas abiertas del plan:

| Decisión | Qué queda | Motivo |
| --- | --- | --- |
| Intensidad del tratamiento | **Fracción afectada** (Card, 1992): proporción de ocupados de 2025 con $1.423.500 ≤ `INGLABO` < $1.750.905. El Kaitz (mínimo / mediana de todos los ocupados de 2025) queda como alternativa | Exploración con todo 2025: con el Kaitz, 11 de 32 áreas valen exactamente 1,00 y el placebo de 2024 falla (t ≈ −3,1); con la media falla igual (t ≈ −4,2). La fracción afectada varía de 8,6 % a 38,3 % y pasa los dos placebos |
| Auxilio de transporte | Umbrales y numerador con el mínimo solo | En 2025, 10 % reporta exactamente el mínimo y 1,2 % el mínimo más el auxilio |
| Ventana de la intensidad | Todo 2025 | Antes del tratamiento; fija la ventana que estaba abierta |
| Frecuencia | Panel mensual, 1.408 observaciones; estudio de eventos por trimestre en el cuerpo y por mes en el anexo | La precisión depende de las 32 áreas, no de las filas; el mes no pierde observaciones |
| Controles (E2) | Características de la PET de 2025 (educación, edad media, proporción de hombres) e informalidad de 2025, × `Post` | Evitar malos controles; controlar la convergencia de las áreas informales |
| Ponderación | Ocupados de 2025; sin ponderar como robustez | Resultado del trabajador promedio; las áreas ruidosas pesan menos |
| Agosto de 2026 | Se queda; se elimina la sensibilidad "sin agosto" | El terremoto se refleja en septiembre, fuera de la muestra |
| Choques regionales | No se incluyen sensibilidades (frontera, terremoto) | Decisión del grupo |

**Poder estadístico (E5, PE4).** El efecto mínimo detectable exploratorio es de 1,6 a 1,9 puntos de informalidad por una desviación estándar más de fracción afectada. Reemplaza el cálculo ilustrativo anterior ("12 puntos por unidad de Kaitz").

Los cálculos se hicieron con scripts temporales fuera del repositorio; se rehacen en el script de modelos.

**Archivos actualizados:**

- **`Plan_entrega_final.md`:** secciones 1.2 (especificación completa), 1.3, 1.4, 1.5 (nuevas alternativas descartadas), matriz (P1, E1, E2 resuelto, PE5, PE6), 2.3 (observaciones y efecto mínimo detectable), 3 y 4.
- **`Guia_base_de_datos_y_metodologia.md`:** secciones 0, 2.3 (auxilio), 2.6 (reescrita: fracción afectada y Kaitz), 4.1 a 4.7 y 5 (decisiones 2, 4, 6, 8 y 9 resueltas).
- **`README.md`** y **`scripts/README_scripts.md`:** la intensidad se mide con la fracción afectada.

**Pendiente.** Qué áreas incluir (propuesta: las 32).

---

## 29 de noviembre de 2026 · Plan de la entrega final y matriz de retroalimentación

**Qué se agregó.** `docs/Plan_entrega_final.md` y su fila en `docs/README_docs.md`. No se tocó ningún otro archivo.

**Por qué.** El criterio 7 de la rúbrica (incorporación de la retroalimentación, 15 %) exige mostrar cómo se respondió a cada comentario. El plan reúne los comentarios de la presentación (plenaria: gráfica de diferencias en diferencias y de tendencias paralelas; equipo pedagógico: mapas, controles, hilo de la historia, uso de los datos, 32 ciudades y datos de población) y los de la primera entrega (`notas_primera_entrega.xlsx`). A cada uno le asigna una acción, una sección del documento y sus dependencias. También deja la estructura del documento y el orden de trabajo.

**Decisión del mismo día: la pregunta se acota a la informalidad.** El ingreso laboral deja de ser un resultado y solo se usa para construir el Kaitz. La informalidad se descompone para saber si el cambio viene de menos empleo formal o de más empleo informal. Hay tres medidas, que además sirven como alternativas metodológicas para el criterio 4 de la rúbrica:

1. La tasa de informalidad.
2. La descomposición en logaritmos: `β[ln(I/F)] = β[ln I] − β[ln F]`.
3. Las tasas de empleo formal e informal sobre la PET: `β[ocupación] = β[formal] + β[informal]`. Esta medida distingue entre reasignación y destrucción de empleo.

Con esto quedan resueltos E3 (hilo de la historia) y PE1 (pregunta amplia), y el script 03 de deflactación deja de ser necesario. Se aclara que la GEIH no sigue a las personas, así que solo se observan cambios netos.

**Guía actualizada para que coincida con el plan** (`Guia_base_de_datos_y_metodologia.md`):

- **Sección 0:** pregunta acotada, hipótesis, script 03 marcado como "ya no es necesario" y script 06 en la tabla de estado.
- **Sección 2.3:** el ingreso solo se usa para el Kaitz y las figuras descriptivas; se precisa el alcance de los ingresos atípicos.
- **Sección 4.1:** una hipótesis principal más la descomposición; se eliminan H2 y H3.
- **Sección 4.3:** las tres medidas del resultado y la descripción de los controles.
- **Sección 4.4:** se agregan la gráfica de tendencias, el wild bootstrap y las sensibilidades.
- **Sección 4.5:** cambia de "Resultados individuales (ingreso)" a "Robustez con microdatos y alternativas descartadas".
- **Sección 4.6:** pendientes sin el script 03.
- **Sección 4.7:** el tratamiento de la incertidumbre jurídica y la limitación de "cambios netos".
- **Sección 5:** decisiones 7 (resuelta) y 8 (controles).
- **Sección 6:** se agregan el plan y la tabla del script 06.

**README actualizados:**

- **`README.md`:** pregunta acotada, el IPC solo para el alza real y la canasta, el script 03 como "ya no es necesario" y el script 06 en la tabla de estado.
- **`scripts/README_scripts.md`:** el script 03 no se va a crear y se conserva su número; el paso 7 menciona la descomposición.

**Pendiente.** Sigue abierta la lista de controles (E2). *(Resuelto en la entrada de arriba.)*

---

## 18 de noviembre de 2026 · Tabla del alza nominal y real del salario mínimo

**Qué se agregó.** `scripts/06_alza_real_minimo.R` y su salida `outputs/tablas/alza_minimo_nominal_real.csv`. También se actualizaron `scripts/README_scripts.md` (script 06, paquete `readxl`, nota de `smmlv` en tres scripts) y `outputs/README_outputs.md` (descripción de la tabla). No se tocó ningún otro archivo.

**Por qué.** Para la motivación del trabajo: la presentación solo cita el 23 % nominal, y el alza real de 2026 (cerca de 17 %) es casi el doble del acumulado real de 2023-2025 (9,5 %) y cuatro veces la de 2025.

**Resultados** (pesos corrientes; real = alza nominal descontada la inflación del año anterior, dic/dic):

| Año | Mínimo | Alza nominal | Inflación del año previo | Alza real | Alza real con el promedio ene-ago |
| --- | --- | --- | --- | --- | --- |
| 2023 | $1.160.000 | 16,00 % | 13,12 % | 2,54 % | 3,08 % |
| 2024 | $1.300.000 | 12,07 % | 9,28 % | 2,56 % | 4,51 % |
| 2025 | $1.423.500 | 9,50 % | 5,20 % | 4,09 % | 4,21 % |
| 2026 | $1.750.905 | 23,00 % | 5,10 % | 17,03 % | 16,29 % |
| 2023-2025 acumulado | $1.423.500 | 42,35 % | 30,04 % | 9,46 % | 12,26 % |

**Cómo se calculó y por qué hay dos medidas del alza real.** El mínimo es una cifra fija desde el 1 de enero y los precios siguen subiendo durante el año, así que su valor real no es un solo número. La medida principal descuenta la inflación que ya se conocía al fijarlo (dic/dic del año anterior). La alternativa compara el promedio de enero-agosto de cada año, que es la ventana de los ingresos de la GEIH. Otras ventanas con el mismo IPC dan 15,8 % (ago/ago) y 16,8 % (ene/ene) para 2026. Cambiar de índice (IPC de pobres, vulnerables, clase media o ingresos altos, según los boletines del DANE) mueve el resultado menos de 0,5 puntos: 16,95 % a 17,18 % con dic/dic y 15,61 % a 16,06 % con ago/ago.

**Fuentes.**

- Niveles del mínimo: [Decreto 2613 de 2022](https://normativa.colpensiones.gov.co/colpensiones/compilacion/docs/decreto_2613_2022.htm) ($1.160.000), [Decreto 2292 de 2023](https://normativa.colpensiones.gov.co/colpensiones/compilacion/docs/decreto_2292_2023.htm) ($1.300.000), [Decreto 1572 de 2024](https://normativa.colpensiones.gov.co/colpensiones/compilacion/docs/decreto_1572_2024.htm) ($1.423.500) y [Decreto 1469 de 2025](https://normativa.colpensiones.gov.co/compilacion/docs/decreto_1469_2025.htm) ($1.750.905). Se abrió el texto de los tres primeros; el de 2026 ya se verificó en la revisión del 17 de noviembre.
- IPC total nacional (base diciembre de 2018 = 100): `data/externos/anex-IPC-Indices-sep2026.xlsx`. Coincide con los boletines del DANE: [dic-2025](https://www.dane.gov.co/files/operaciones/IPC/dic2025/bol-IPC-dic2025.pdf) da 5,10 % y el anexo también; [ago-2026](https://www.dane.gov.co/files/operaciones/IPC/ago2026/bol-IPC-ago2026.pdf) da 6,24 % y el índice del anexo da 6,25 % (redondeo de los índices).

**Advertencias.**

- **2025: 9,50 % o 9,54 %.** El Gobierno anunció 9,54 % ([La República](https://www.larepublica.co/economia/incremento-del-salario-minimo-se-decreto-por-9-54-y-quedo-en-1-623-000-millones-4028474), [Bancolombia](https://www.bancolombia.com/empresas/capital-inteligente/actualidad-economica-sectorial/salario-minimo-colombia-2025)), pero los niveles del decreto dan 9,50 %. Ninguna fuente explica la diferencia. La tabla usa los niveles, igual que la Primera entrega (9,5 %). En el alza real la diferencia es de una centésima.
- **El salario de 2022 ($1.000.000)** sale de un recuento de prensa ([Blu Radio](https://www.bluradio.com/economia/bolsillo/salario-minimo-en-ultimos-10-anos-en-colombia-asi-ha-subido-con-diferentes-presidentes-so35)); no se abrió el Decreto 1724 de 2021, que lo fijó.
- **La inflación de la fila acumulada** (30,04 %) va de diciembre de 2021 a diciembre de 2024, es decir, la de los tres años previos a cada alza. No es la inflación de 2023 a 2025.
- Es un deflactor nacional. No sirve para comparar el costo de vida entre ciudades, y el IPC por ciudad cubre 22 de las 32 áreas.
- El mínimo está escrito a mano en el script 06 (y en los 04 y 05): si cambia, hay que editar los tres.

---

## 17 de noviembre de 2026 · Revisión de consistencia de cifras y datos

**Motivo.** Antes de la entrega final se revisaron los scripts, las bases, los CSV de `outputs/`, la presentación v3, el guion y los documentos, contra los datos del panel y contra las cifras oficiales del DANE. Lo que se encontró se separa en tres grupos: lo que ya se corrigió (sección 2), lo que no se tocó porque la presentación ya se envió (sección 4) y lo que afecta a los modelos (sección 5).

**Qué no se modificó, a propósito.**

- `docs/Primera_entrega.md` y `.pdf`: ya se presentó.
- `docs/G8_salario_minimo_2026_v3.pptx`, `v2` y los dos guiones: la presentación ya se envió. Sus correcciones quedan en la sección 4 para la entrega final.
- `docs/notas_primera_entrega.xlsx`, `docs/enunciado_trabajo_final.md` y `docs/rubrica_presentaciones.md`: son material del curso.

### 1. Qué se verificó y contra qué

| Verificación | Resultado | Fuente |
| --- | --- | --- |
| Desocupación nacional 2022-2025 (11,2 %, 10,2 %, 10,2 %, 8,9 %), ocupación 2025 (58,6 %) y participación 2025 (64,3 %) | Coincide | Boletines del DANE (ver nota del script 02) |
| Agosto de 2026: desocupación 9,4 %, ocupación 57,4 %, participación 63,3 %, 23.685.000 ocupados | Coincide (23.685.338 ocupados) | [Forbes, 30-sep-2026](https://forbes.co/2026/09/30/economia-y-finanzas/desempleo-subio-a-94-en-agosto-con-126-000-ocupados-menos-que-hace-un-ano/) |
| Informalidad nacional mensual 2025 (jul 54,8 %, ago 55,7 %, nov 55,4 % y 13,6 millones de informales) | Coincide (nov: 55,43 % y 13,64 millones) | [Valora Analitik](https://www.valoraanalitik.com/tasa-desempleo-colombia/) (noviembre) y [Portafolio](https://www.portafolio.co/economia/empleo/desempleo-en-colombia-volvio-a-caer-pero-la-informalidad-sigue-alta-641055) (julio y agosto, citando al DANE) |
| Informalidad de junio a agosto: nacional, 13 ciudades, 23 ciudades y rural, 2025 y 2026 | Coincide con diferencias de hasta 0,1 puntos | Boletines del DANE: [2026](https://www.dane.gov.co/files/operaciones/GEIH/bol-GEIHEISS-jun-ago2026.pdf) y [2025](https://www.dane.gov.co/files/operaciones/GEIH/bol-GEIHEISS-jun-ago2025.pdf) |
| Informalidad de Bogotá, Sincelejo, Cúcuta y Tunja (jun-ago 2026) | Coincide | Mismo boletín de 2026 |
| Las 32 áreas de `AREA` | Son las 32 ciudades y áreas metropolitanas del DANE, con 44 meses cada una desde 2023 | Anexo del boletín de 2025 |
| Desocupación 2025 de 23 departamentos | Diferencia media 0,2 puntos, máxima 0,6 (Córdoba). No es un error: el DANE publica series empalmadas anuales | [Boletín departamental 2025](https://www.dane.gov.co/files/operaciones/GEIH/bol-GEIHDepartamentos-2025.pdf) |
| Código de informalidad del script 02 | Equivale línea por línea al Stata del DANE, incluido el tratamiento de valores perdidos | `docs/codigo_informalidad_stata.xlsx` |
| Bases `Base_Areas` y `Base_Departamentos` frente al panel | Mismas tasas (diferencia de 6e-14); las proporciones suman 100 % | Cálculo propio |
| Script 05 | Se volvió a ejecutar y reproduce exactamente los cuatro CSV versionados | Cálculo propio |
| Scripts 04 y 05 | Dan las mismas cifras (ingresos, tasa de informalidad, ocupados) | Cálculo propio |
| Números de la guía: filas por año, 1.695.040 ocupados, `INGLABO` sin dato, medias de 2025, 7,1 % de diferencia con la aproximación por pensión | Coinciden | Cálculo propio |
| IPC (variación anual de sep-2026 6,29 %, dic-2025 5,10 %, dic-2024 5,20 %) | Coincide | [RCN](https://www.noticiasrcn.com/economia/inflacion-anual-en-colombia-llego-al-6-29-en-septiembre-1069516) |
| Líneas de pobreza 2023-2025 ($435.375, $460.198, $482.041) | Coincide | [DANE](https://www.dane.gov.co/files/operaciones/PM/pres-PM-2025.pdf) |
| Decreto 1469 (mínimo $1.750.905), Decreto 1470 (auxilio $249.095; suma $2.000.000), Decreto 159 de 2026 (transitorio) y levantamiento de la suspensión en julio | Coincide con la presentación | [Decreto 1469](https://normativa.colpensiones.gov.co/compilacion/docs/decreto_1469_2025.htm), [Decreto 159](https://normativa.colpensiones.gov.co/colpensiones/compilacion/docs/decreto_0159_2026.htm), [El Universal](https://www.eluniversal.com.co/colombia/2026/07/17/asi-queda-el-salario-minimo-2026-tras-el-fallo-del-consejo-de-estado/) |

Las comprobaciones se hicieron con código de apoyo que no está en el repositorio. Si se quieren reproducir, la parte de las tasas nacionales ya está en la sección 4 del script 02.

### 2. Cambios hechos

| Archivo | Cambio | Por qué |
| --- | --- | --- |
| `README.md` | La presentación pasa de "20 min" a "15 min según la rúbrica" y se separa del documento final en la tabla de estado | La rúbrica de presentaciones fija 15 minutos de exposición (25 con la retroalimentación). El "20" viene del enunciado general |
| `README.md` | Se aclara que el panel incluye 2022 pero los análisis usan 2023-2026 (44 meses) | El README hablaba de 2022-2026 y la presentación de 44 meses; sin aclaración parecía una contradicción |
| `README.md` | Se agrega la sección "Trazabilidad" con un enlace a este registro | Para que el registro se encuentre |
| `docs/README_docs.md` | "20 minutos" pasa a "15 minutos de exposición" y se explican los 10 minutos de retroalimentación (4 + 3 + 3) | Misma razón que en `README.md`; los 10 minutos salen de la rúbrica |
| `docs/README_docs.md` | Se agregan a la tabla la presentación v3, el guion v2, la guía, el código Stata, las notas de la primera entrega y este registro, y se anota que `Primera_entrega` no se modifica | La tabla no listaba los archivos nuevos |
| `scripts/README_scripts.md` | El script 05 "guarda cinco CSV" pasa a "cuatro" | El script escribe cuatro: `cifras_datos`, `tabla1_presentacion`, `serie_informalidad_ene_ago` y `cambio_ingreso_figura10` |
| `scripts/README_scripts.md` | Nota nueva: `smmlv` está escrito a mano en los scripts 04 y 05 | Si cambia el valor hay que editar los dos; antes no estaba dicho |
| `docs/Guia_base_de_datos_y_metodologia.md` | Se agrega el script 05 al flujo y a la tabla de estado (sección 0) y los CSV, la presentación v3 y el guion v2 a la referencia de archivos (sección 6) | La guía no los mencionaba |
| Guía, sección 1.4 | El salario mínimo está en los scripts 04 y 05, no solo en el 04 | El script 05 repite el vector |
| Guía, sección 1.5 | Popayán 51,8 % y Cauca 75,0 % pasan a 57,5 % y 79,9 %; Pasto 56,4 % pasa a 56,3 % | Con enero-agosto de 2025 y la definición del DANE, el panel da 57,51 / 79,89 y 56,34. Los otros pares (Medellín, Cartagena, Bogotá) sí coincidían |
| Guía, sección 2.1 | Se agrega la validación de junio a agosto contra el DANE, el hecho de que las 32 áreas son las del DANE y la nota sobre las diferencias departamentales | Es la evidencia más fuerte de que la base reproduce las cifras oficiales y no estaba escrita |
| Guía, sección 2.6 (Kaitz) | "11 áreas" pasa a "10 áreas (otra queda en 0,998)" para enero-agosto, y se agrega que con todo 2025 son 11 y que el Kaitz cambia en 17 de 32 áreas según la ventana | El "11" mezclaba dos ventanas. La ventana cambia la medida y hay que fijarla |
| Guía, sección 3 (inicio) | Se quita `P6920` de las columnas que lee el script 04, se agrega `ORDEN` y se explica que `EI` viene del parquet del script 02 | El script 04 ya no usa `P6920`; la guía describía una versión anterior |
| Guía, sección 3.2 | "El mínimo es el ingreso más frecuente" se matiza con las cifras exactas | En 2026 el valor exacto más frecuente es $2.000.000 (9,1 %), no $1.750.905 (4,4 %). En el histograma sí domina la barra de 1 porque suma $1.750.905 y $1.750.000 (10,1 %) |
| Guía, sección 3.6 | La nota abierta sobre números de la Tabla 1 "que no salen de ningún script" pasa a "parcialmente resuelta" | El script 05 ya reproduce los formales e informales y el 4,2 % y 9,1 %. Queda abierta la fila "menos de 1 mínimo" (ver sección 4) |
| Guía, sección 3.7 | "La mediana es 1 mínimo en 2025 y 2026" pasa a "1 mínimo en 2025 y casi 1 en 2026" | La mediana de 2026 es $1.750.000 (0,9995 mínimos) |
| Guía, secciones 4.3 y 4.6 | Se anota que `PET_Pond` y `Poblacion_Total` no se exportan en `Base_Areas_GEIH.csv` | La guía propone usarlos como pesos y la base no los tiene |
| Guía, sección 4.7 | Se amplía el punto de muestra pequeña con las desviaciones por área y las celdas extremas | Dato nuevo: las áreas de la Amazonía y la Orinoquía varían 8 a 9 puntos al mes, frente a menos de 2 en Medellín |
| Guía, sección 4.7 | Punto nuevo sobre el terremoto del 10 de agosto de 2026 | Agosto es el último mes del periodo posterior y su ocupación cae 2,2 puntos frente a julio (en 2025, 0,5). Ver sección 5 |

### 3. Cambios en archivos que no son MD

| Archivo | Cambio | Por qué |
| --- | --- | --- |
| `scripts/01_importar_y_apilar.R` | El encabezado "Taller 2" pasa a "Trabajo final - Importación y apilamiento de la GEIH" | Era el título de un taller anterior. No cambió ningún cálculo |
| `.gitignore` | Se agrega `~$*` | Los archivos de bloqueo de Office se habían subido por accidente |
| `docs/~$G8_salario_minimo_2026_v3.pptx` y `docs/~$notas_primera_entrega.xlsx` | Se sacan del repositorio (`git rm --cached`); los archivos locales no se borran | Son temporales de PowerPoint y Excel, sin contenido útil |

### 4. Inconsistencias que NO se corrigieron (presentación ya enviada; para la entrega final)

| # | Dónde | Dice | Los datos dan |
| --- | --- | --- | --- |
| 1 | Diap. 7 (tabla), diap. 8 y guion | Menos de 1 mínimo: 46,4 % → 45,7 % ("cerca del 46 %") | Ese par solo sale con un umbral de 0,995 mínimos. Con menos de 1 mínimo es 48,2 % → 51,9 %; con menos de 0,95 es 43,4 % → 44,4 %. En 2026, el 5,8 % reporta $1.750.000, que queda justo bajo el mínimo, y por eso el sentido del cambio depende del umbral |
| 2 | Diap. 4, imagen de los puntos | 54 informales y 46 formales | 54,9 % de informales: 55 y 45. La imagen quedó con la definición antigua por pensión (54,1 %). Las notas de la diapositiva ya dicen 55 |
| 3 | Diap. 8 | "El ingreso más común del país sigue siendo exactamente un mínimo" | En 2026 el valor exacto más frecuente es $2.000.000 (9,1 %); $1.750.905 lo reporta el 4,4 % y $1.750.000 el 5,8 %. La mediana de 2026 es $1.750.000 |
| 4 | Diap. 6 y guion | 44 variables | El panel tiene 43 columnas. El 44 era el CSV antiguo, que incluía `PT` |
| 5 | Diap. 6 (tabla de variables) | Lista "horas trabajadas" y "pesos constantes" | No hay horas en el panel (falta importar `P6800`) y el script 03 de deflactación no existe. Las diapositivas 11 y 13 prometen analizar horas |
| 6 | Diap. 3 | Ámbito "las 32 ciudades y áreas metropolitanas" | Las cifras de la tabla 1 son nacionales: 24,15 millones de ocupados, de los cuales 4,97 millones son rurales y 6,42 millones están en cabeceras sin `AREA`. Solo en las 32 áreas la informalidad es 43,7 % → 42,2 % |
| 7 | Diap. 12 | Esquema con 23 puntos, "cada punto, una ciudad" | Son 32 áreas (el esquema es ilustrativo) |
| 8 | Diap. 9 y diap. 7 | "Siguió bajando como venía"; "+4,9 p.p." | La caída fue de 0,1 puntos en 2024-2025 y de 1,0 en 2025-2026. El cambio exacto de la fila de $2.000.000 es +4,95 p.p. |

Detalle menor: el guion, en su tabla de entregas, resume las frases de transición de David y Aldemar de forma un poco distinta a las notas de las diapositivas. No cambia ninguna cifra.

### 5. Hallazgos que afectan a los modelos (pendientes)

- **Ventana del Kaitz.** Hay que escoger entre enero-agosto de 2025 y todo 2025. Cambia el valor en 17 de 32 áreas. Con la mediana hay empates: 10 u 11 áreas valen exactamente 1,00.
- **Áreas pequeñas.** Leticia, Inírida, Mocoa y Puerto Carreño tienen una desviación mensual de la informalidad de 8 a 9 puntos; hay celdas extremas (Leticia, agosto de 2025: desocupación 0 %; Inírida, septiembre de 2025: informalidad 90,7 %). Conviene agregar por periodo y ponderar.
- **Terremoto del 10 de agosto de 2026** (magnitud 7,4, epicentro en Chocó; [informe de la OPS](https://www.paho.org/es/documentos/informe-situacion-1-colombia-terremoto-agosto-2026-10-agosto-2026)). En agosto, la ocupación nacional cae 2,2 puntos frente a julio y la de Pereira, 5,0. Hace falta una sensibilidad sin agosto de 2026. Está por confirmar en el boletín del DANE si ajustó los factores de expansión de ese mes.
- **Bases agregadas sin pesos.** `Base_Areas_GEIH.csv` no trae población ni formales ponderados; hay que exportarlos desde el script 02 para ponderar y para modelar el empleo formal.
- **Archivos sin script.** `outputs/tablas/informalidad_por_zona.csv` (informalidad por tres zonas) no tiene script ni está versionado. El CSV local `data/procesada/geih_panel_2022_2026_clean.csv` (630 MB, 44 columnas) está obsoleto frente al parquet.
- **Fuentes jurídicas.** Para el documento final conviene citar las fuentes oficiales y no la prensa: Decreto 1469 de 2025 (Diario Oficial 53.350, 29 de diciembre de 2025), Decreto 1470 de 2025, Decreto 159 de 2026 y el auto del Consejo de Estado (radicado 11001-03-25-000-2026-00004-00).
