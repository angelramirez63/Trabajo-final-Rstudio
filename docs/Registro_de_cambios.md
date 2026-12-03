# Registro de cambios de la documentación

Aquí se anota qué se cambió en los archivos de documentación, cuándo y por qué, para que cualquiera del grupo pueda reconstruir las decisiones. Cada entrada nueva va arriba.

---
## 1 de diciembre de 2026 · Shiny App

**Motivo.** La rúbrica del trabajo final califica la Shiny App junto con el script y las referencias (criterio 6, 10 %), y el enunciado pide que el script la incluya. Era lo único pendiente de la entrega.

| Archivo | Cambio | Por qué |
| --- | --- | --- |
| `entregables/replicacion.R` | Sección 8 nueva con la Shiny App; parámetro `abrir_app` al inicio; `shiny`, `shinydashboard`, `plotly` y `DT` en los paquetes; la lista de secciones del encabezado incluye la 8 | El enunciado pide que el script incluya la app. Va dentro del mismo archivo para que siga siendo autocontenido. Se abre al final y solo en una sesión interactiva |
| `scripts/segunda_entrega/12_shiny_app.R` | Script nuevo con la misma app, que lee `outputs/` | Mantener la convención del repositorio: cada sección de `replicacion.R` tiene su script |
| `scripts/00_replicacion.R` | Sección 5 nueva que abre la app (script 12) con el interruptor `abrir_app`; paquetes de la app en la revisión inicial; encabezado con los cinco integrantes | Para que la replicación termine con la app abierta. El encabezado solo listaba a tres integrantes |
| `scripts/segunda_entrega/11_armar_entregables.R` | Se quita la carpeta `entregables/app/` y `crear_zip` pasa a `TRUE`; encabezado con los cinco integrantes | La app quedó dentro de `replicacion.R`, así que el zip ya tiene todo lo que se entrega |
| `scripts/README_scripts.md` | Se documentan el script 12, la sección 8, los interruptores de `00_replicacion.R` y la lista completa de paquetes | La documentación decía que la app estaba pendiente |

**Cómo se verificó.** Se reconstruyeron con un código independiente (Python) las tablas de las secciones 4 a 7 a partir de los parquet de `data/procesada/`, y la app se abrió con ellas: la tabla 2, la 7 (filas principal, Kaitz, sin ponderar y placebos), el estudio de eventos y el flujo de los datos coinciden con el documento. Las pestañas se revisaron con capturas. Los mapas no se probaron porque el shapefile no estaba disponible; la app los muestra como los PNG que guardan las secciones 5 y 7.

**Diseño de la app.** Cinco pestañas que siguen el hilo del documento: la historia (alza, informalidad mensual y respuesta corta), por ciudad (fracción afectada, Kaitz, informalidad, cambio, posición en la dispersión y mapa de cada área), resultado (tabla 2 con y sin controles y cómo leerla), ¿es creíble? (tendencias, estudio de eventos, placebos y robustez) y datos y método. Usa los paquetes de la clase 9 (`shinydashboard`, `plotly` y `DT`).

---
## 30 de noviembre de 2026 · Revisión del script final: histograma y comentarios

**Por qué.** En la revisión de `entregables/replicacion.R` apareció un error en la figura 4 (anexo) y algunos comentarios imprecisos.

**Qué se hizo.**

- **Histograma del ingreso (figura 4):** el eje mostraba más o menos la mitad de los porcentajes. `after_stat(100 * count / sum(count))` dividía por el total de los dos años, no por el de cada panel, así que 2025 y 2026 sumaban cerca de 50 % cada uno, aunque la nota decía "cada panel suma 100 %". Ahora usa `after_stat(100 * density * width)`, que calcula la proporción dentro de cada panel. Por ejemplo, la barra del mínimo de 2025 pasa de 8,6 % a 17 %. Se corrigió en el script 07 y en la sección 4 de `replicacion.R`. Ninguna cifra del texto venía de la figura, así que no cambia nada más.
- **Comentarios de `replicacion.R`:**
  - el encabezado de la sección 5 numera el mapa de Kaitz (figura 5);
  - el de la sección 7 numera la tabla 7 y las figuras 6 a 10;
  - se corrigió la frase que decía que la sección 7 podía correrse sola: 7b usa los resultados de 7a y la versión con microdatos usa la base de personas.
- **Comparación de bases en la sección 2a:** si las bases reconstruidas difieren de las de `datos/`, ahora lanza un `warning()` y no solo un mensaje.

- **Alternativas de la tabla 8 que no salían de ningún código:**
  - el script 10 y la sección 7c de `replicacion.R` estiman ahora el Kaitz con la media (mínimo de 2025 sobre el ingreso laboral medio, con su placebo de 2024) y el panel trimestral (32 áreas × 15 trimestres, efectos fijos de área y de trimestre);
  - las seis filas nuevas van al final de `10_robustez.csv` y de la tabla 7;
  - `10_kaitz_media.csv` compara los dos Kaitz, y la tabla 8 toma de ahí sus cifras (coeficiente de variación de 0,15 frente a 0,12; correlación con la informalidad de 0,78 frente a 0,69; 11 áreas en 1). Confirman lo que decía el texto: el placebo de 2024 con la media falla (−1,00, p = 0,003, sin controles), y el panel trimestral da −0,27 y −1,60 frente a −0,17 y −1,55 del mensual.

**Verificación.**

- La lectura de los microdatos en CSV (separador `;` y coma decimal, como los publica el DANE), que no se había probado, da exactamente la misma unión que el parquet en marzo de 2025 y agosto de 2026.
- Al correr de nuevo el 07 solo cambia el histograma.
- El documento sigue con el cuerpo en 5 páginas. Con las filas nuevas de la tabla 7, el anexo pasa a 15 páginas: la tabla 7 tiene anchos de columna fijos y A7 y A8 empiezan cada uno en su propia página, para que no se partan las tablas.

---

## 30 de noviembre de 2026 · `replicacion.R` con todo el tratamiento de los datos

**Por qué.** El documento citaba scripts que no se entregan ("script 02", "Script 10") y `replicacion.R` empezaba en las bases ya procesadas, así que la unión de los módulos y el algoritmo de informalidad no estaban en lo entregado. Lo que se evalúa es todo el tratamiento de los datos.

**Qué se hizo.**

- **`entregables/replicacion.R`** pasa a siete secciones: 1 = script 01 (importación y apilamiento, con sus verificaciones), 2 = script 02 (informalidad del DANE) más una validación contra las cifras oficiales, 3 = 06, 4 = 07, 5 = 08, 6 = 09 y 7 = 10.
  - Parámetro `construir_desde_microdatos`. Con `FALSE` (por defecto, la replicación) no corre las secciones 1 y 2 y usa las bases de `datos/`, que son su resultado; los microdatos pesan 360 MB. Con `TRUE` las rehace desde `carpeta_microdatos` (CSV como los publica el DANE, o parquet), las guarda en `outputs/bases/` y comprueba que sean idénticas a las de `datos/`.
  - La validación (sección 2b) corre siempre y guarda `02_validacion_dane.csv` y `02_serie_nacional_mensual.csv`. Solo existe en `replicacion.R`, porque el script 02 no se modifica.
  - Encabezado: 56 meses (decía 60); el histograma ya figura como la figura 4 del anexo.
- **Cifras que no salían de ningún código:**
  - el 10 % que reporta exactamente el mínimo, el 1,2 % que reporta el mínimo más el auxilio y el ingreso más frecuente de 2025 salen ahora de `08_ingreso_minimo_2025.csv` (script 08 y sección 5);
  - la tabla de variables del modelo (anexo A2) sale de `09_resumen_variables_modelo.csv` (script 09 y sección 6) y no de un cálculo dentro del `.qmd`. Da los mismos valores.
- **Documento:** las notas y el texto citan secciones de `replicacion.R` y no números de scripts. "Código y replicación" explica qué contiene el script y las dos formas de correrlo; ya no dice que reproduce "todas las tablas", sino las figuras y las tablas de las que salen las cifras. El cuerpo sigue en 5 páginas.
- `scripts/README_scripts.md`, `outputs/README_outputs.md` y el encabezado del script 11 describen lo anterior.

**Verificación.**

- Por defecto (`FALSE`), desde `entregables/`: termina sin errores. Las 16 tablas que ya existían y los dos CSV nuevos son idénticos byte a byte a los de `outputs/`; las figuras también, salvo los dos mapas del 08, en los que solo cambia el suavizado del recuadro de San Andrés (como en la verificación anterior).
- Desde los microdatos (`TRUE`, con `carpeta_microdatos` apuntando a `data/raw/`, en una copia fuera del repositorio): los 56 meses pasan las verificaciones de la unión, el panel y la informalidad reconstruidos son idénticos a los de `datos/` y las 18 tablas son idénticas a las de la corrida por defecto. Tarda 9,5 minutos (2,5 de la sección 1).
- Validación contra el DANE: las 12 cifras oficiales (desocupación 2022-2025 y de agosto de 2026, ocupación y participación de 2025 y de agosto de 2026, informalidad de julio, agosto y noviembre de 2025) coinciden al redondear a un decimal.
- Los scripts 08 y 09 del repositorio se volvieron a correr: generan los dos CSV nuevos y el resto de `outputs/` no cambia.

---

## 30 de noviembre de 2026 · Correcciones de precisión en el texto del documento

Una revisión del documento contra las tablas de `outputs/` encontró frases que no coincidían con los resultados. Solo cambió `docs/Entrega_final.qmd` (y el PDF renderizado); ningún script ni cifra.

| Dónde | Decía | Dice ahora | Por qué |
| --- | --- | --- | --- |
| Resultados, validación | Después del alza ningún coeficiente es significativo, "y lo mismo se ve mes a mes" | Mes a mes son significativos enero y agosto de 2026, pero también 6 meses previos al alza (el 6 se calcula en el `.qmd` desde `10_estudio_eventos.csv`) | Enero (−2,30) y agosto de 2026 (−3,54) tienen intervalos que no cruzan el cero |
| Introducción | Alza real "la mayor de la década (Tabla 1)" | "cuatro veces la de 2025" | La Tabla 1 solo cubre 2023-2026; 17,0 % frente a 4,1 % |
| Metodología y nota de la Tabla 2 | Efectos fijos "de mes" | "de año-mes" | El modelo usa un efecto por cada uno de los 44 meses (`fecha`), no por mes calendario |
| Resultados y conclusiones | Descarta aumentos mayores a "1,0" / "un punto" | 1,03 | Es el límite superior del intervalo |
| Resultados | −1,5 (con controles), 1,4 (empleo informal), −1,3 (placebo 2025) | −1,55, 1,45 y −1,35 | Las tablas muestran dos decimales y el redondeo a uno no parecía coincidir |
| Robustez | "Con el Kaitz el efecto es negativo y significativo" | "Con el Kaitz sin controles…" | Con controles da −0,31 y p = 0,32 |
| Conclusiones | Diferencias "a finales de 2024" | "a fines de 2024 e inicios de 2025" | Los coeficientes significativos son 2024T4 y 2025T1 |

Para que el cuerpo siguiera en 5 páginas se acortaron las frases nuevas, la del Kaitz y la de la negociación de 2027.

**Pendiente.** `entregables/Entrega_final.pdf` sigue siendo la versión del 29 de noviembre: hay que copiar el PDF actual cuando se arme la entrega.

---

## 30 de noviembre de 2026 · Ajustes del documento a la rúbrica del trabajo final

Se calificó el documento con la rúbrica del enunciado: 4,28 sin la Shiny App. Se corrigió lo que bajaba la nota en cada criterio.

**Qué se hizo.**

- **Motivación (criterio 1):**
  - un párrafo con tres razones: económica, social y de política. La razón de política es la negociación del mínimo de 2027, que la primera entrega tenía y el equipo pedagógico elogió;
  - dos referencias nuevas: Maloney y Núñez Mendez (2004) y Mondragón-Vélez, Peña y Wills (2010).
- **Datos (criterio 2):** por qué se empieza en 2023: en 2022 la GEIH no identifica 8 de las 32 áreas.
- **Descriptivas (criterio 3):**
  - tabla nueva en el anexo A2 con las variables del modelo en las 32 áreas (media, desviación, mínimo, cuartiles y máximo), incluidas las tasas mensuales de ocupación, empleo formal y empleo informal sobre la PET. El texto da su lectura: la fracción afectada se correlaciona −0,49 con la informalidad de 2025 y 0,63 con la edad media de la PET;
  - el histograma del ingreso en múltiplos del mínimo vuelve, en el anexo A2;
  - el mapa de la fracción afectada queda flotante, a 42 % de ancho, para que el cuerpo quepa en 5 páginas;
  - en las figuras de tendencias y del estudio de eventos mensual ya no se corta la última etiqueta del eje;
  - el estudio de eventos por trimestre tiene ahora las etiquetas en horizontal. Este cambio y el anterior se hicieron en el script 10. En `entregables/replicacion.R` también se aplicaron, pero sin commit: esa carpeta se actualiza cuando todo esté listo;
  - los encabezados con "(%)" pasan a ", %", porque babel en español los imprimía como "( %)".
- **Metodología (criterio 4):** por qué se pondera por los ocupados de 2025 y la fórmula del efecto mínimo detectable ((1,96 + 0,84) × error estándar). La sección se acortó para que el cuerpo quepa en 5 páginas:
  - la definición de la fracción afectada pasa al texto;
  - la descomposición queda dentro del párrafo del modelo;
  - salen las 999 repeticiones del *bootstrap*, el placebo del Kaitz (está en resultados) y las regiones de menor intensidad.
- **Resultados (criterio 5):**
  - se citan las figuras de la dispersión, del mapa del cambio y del estudio de eventos mensual, que antes no se citaban;
  - "aumento" → "aumento significativo" (la versión por departamentos da +0,85 con p = 0,08);
  - se explica el Kaitz negativo y significativo: su placebo de 2024 da lo mismo;
  - en las conclusiones, el efecto mínimo detectable exacto y una frase sobre la negociación de 2027.
- **Referencias y replicación (criterio 6):**
  - sección "Código y replicación", de tres líneas, que menciona `fixest` sin citarlo. No se citan R ni los paquetes;
  - se quitó Bertrand, Duflo y Mullainathan (2004), que no se citaba en el texto;
  - los autos del Consejo de Estado (12 de febrero y julio de 2026) y los *Diario Oficial* de los decretos 1470 y 159. Del auto de julio no se da el día ni el radicado, porque solo aparecen en la prensa.
- **Retroalimentación (criterio 7):** la tabla A1 de la primera entrega incluye ahora el subpunto "media de los formales frente a la parte baja" y los autos.
- **Forma:** en el anexo, cada título queda en la misma página que su tabla o figura (figuras fijas y `\needspace` antes de cada título).

**Ojo.**

- La sección "Código y replicación" no menciona la Shiny App, porque todavía no existe; cuando esté, hay que agregar una frase.

---

## 30 de noviembre de 2026 · Carpeta de entregables y script de replicación autocontenido

**Qué se hizo.**

- **Carpeta `entregables/`:** es lo único que se entrega y funciona sin clonar el repositorio. Contiene:
  - `replicacion.R`;
  - `Entrega_final.pdf`;
  - `datos/`, que se describe abajo;
  - más adelante, la Shiny App.
- **`replicacion.R`:** un solo script con el código de los scripts 06 a 10 y de `funciones_mapa.R`, con los mismos cálculos.
  - Ubica solo su carpeta.
  - Instala los paquetes que falten.
  - Lee la GEIH una sola vez.
  - Rehace en `outputs/` todas las tablas, figuras y modelos. No genera el PDF, porque el `.qmd` no se entrega.
  - El encabezado lleva las instrucciones de uso y los cinco integrantes.
- **Verificación:** se descomprimió la carpeta fuera del repositorio y se corrió `replicacion.R` desde cero (6 minutos).
  - Las 14 tablas y 8 de las 10 figuras salieron idénticas byte a byte a las del repositorio.
  - En los dos mapas del 08 solo cambia el suavizado de los bordes del recuadro de San Andrés; a simple vista son iguales.
- **`datos/`:**
  - el panel de la GEIH (ene 2022 - ago 2026), con solo las 15 variables que usa el script (37 MB frente a 58 MB);
  - la informalidad del DANE;
  - el IPC;
  - el shapefile de departamentos del MGN.
  - No se incluyen los microdatos crudos (360 MB) ni los scripts 01 y 02 que construyen el panel: la replicación parte de las bases procesadas.
- **Script 11 (`11_armar_entregables.R`):** llena la carpeta. El zip (`entregables_G8.zip`) solo se crea cuando esté la Shiny App (`crear_zip <- TRUE`). Es opcional en `00_replicacion.R`. Los datos, el PDF copiado y los resultados no se versionan (`.gitignore`).
- **La Shiny App no se incluye por ahora**, por decisión del grupo.

**Ojo.** `replicacion.R` duplica el código de los scripts 06 a 10. Si cambia alguno, hay que llevar el cambio a `replicacion.R` y volver a correr el 11.

---

## 29 de noviembre de 2026 · Panel de área y mes, modelos y resultados

**Qué se hizo.**

- **Script 09 (`09_panel_area_mes.R`):** panel de 32 áreas × 44 meses con totales ponderados de población, PET, formales, informales y desocupados, y las tres medidas del resultado. Guarda además los controles de la PET de 2025 (educación media y superior, edad media, proporción de hombres e informalidad), la población por área (E6), el flujo de los datos (E4) y el panel por departamento. Reemplaza el paso "exportar desde el script 02", que no se modifica.
  - Ningún ocupado queda sin clasificar como formal o informal. La fracción afectada coincide con la del script 08.
  - Educación: se agrupó en básica o menos (referencia), media y superior, para no usar seis controles con 32 áreas.
- **Script 10 (`10_modelos_did.R`):** diferencias en diferencias con `fixest`, *wild cluster bootstrap* programado a mano (999 repeticiones), efecto mínimo detectable, estudio de eventos, placebos, sensibilidades y figuras. Se comprobaron las identidades de la descomposición.
- **`funciones_mapa.R`:** el código de los mapas del 08 pasó a una función compartida, para hacer el mapa del cambio con el mismo formato. El mapa de la fracción afectada sale idéntico (se comparó el archivo).
- **Resultados principales** (efecto de un rango intercuartil de fracción afectada, 10,1 puntos):
  - Sin controles: −0,17 puntos [−1,38; 1,03], p *wild* = 0,78. Efecto mínimo detectable: 1,7 puntos.
  - Con controles: −1,55 puntos [−3,02; −0,08], p agrupado = 0,04 y *wild* = 0,09. Viene de los informales (tasa informal sobre la PET −1,45); el empleo formal no se mueve.
  - Placebo 2025 con controles: −1,35. El estudio de eventos muestra coeficientes negativos y significativos en 2024T4 y 2025T1. Por eso el efecto con controles no se lee como causado por el alza.
  - Ninguna sensibilidad muestra un aumento significativo. El Kaitz falla el placebo de 2024 (−0,37; p = 0,04), como se esperaba.
- **Documento:** resultados, conclusiones, flujo de los datos, frase de resultado en la introducción y anexos A3 a A7 (población, tendencias y eventos mensual, descomposición y mapa del cambio, robustez, alternativas). Los comentarios P1, E1, E4, E5, E6, PE4 y PE6 quedan como incorporados.
- **Replicación:** el 09 y el 10 se agregan a `00_replicacion.R`, y `fixest` a la lista de paquetes.

**Ajuste a 5 páginas.** Se quitó del documento el histograma del ingreso en múltiplos del mínimo (el texto conserva sus cifras; el script 07 aún genera el PNG) y se condensó el texto sin mover figuras al anexo. Además, márgenes de 2 cm, figuras más pequeñas, encabezados de la Tabla 1 más cortos y figuras flotantes (`fig-pos: htbp`) que no salen de su sección (`placeins`). Se agregaron a las referencias Cameron, Gelbach y Miller (2008), el IPC y el MGN del DANE. El cuerpo termina en la página 5.

**Pendiente.** Faltan la Shiny App, un párrafo de replicación en el documento, la cita de `fixest` y las fechas de los autos del Consejo de Estado.

---

## 29 de noviembre de 2026 · Fracción afectada, Kaitz y mapas

**Qué se hizo.**

- **Script 08 (`scripts/segunda_entrega/08_intensidad_y_mapas.R`):** calcula por área la fracción afectada y el Kaitz con todo 2025 y guarda `outputs/tablas/08_intensidad_por_area.csv`.
  - La fracción afectada va de 8,6 % (Mitú) a 38,3 % (San Andrés); la mitad central, de 17,1 % a 27,2 %.
  - En 11 áreas el Kaitz vale exactamente 1. Su correlación con la informalidad de 2025 es 0,69 y con la fracción afectada, −0,17. Todo coincide con el cálculo exploratorio.
- **Dos mapas** (`sf`, cortes de Jenks con `BAMMtools`, etiquetas con `ggrepel`):
  - Cada área se pinta sobre el departamento de su capital.
  - Cundinamarca queda en gris porque no tiene área propia.
  - San Andrés va en un recuadro, solo la isla.
- **Ubicación en el documento:** el mapa de la fracción afectada va en Metodología, después de la definición, y el del Kaitz en el anexo A2. Las cifras del texto se leen de la tabla del script 08.
- **Script de replicación:** el 08 se agrega a `00_replicacion.R`, con sus paquetes.
- **Portada:** queda más compacta, con el título en `\large` y el subtítulo sin negrita (paquete `titling`).
- **Respuesta a los comentarios:** el comentario de los mapas queda como parcial, porque falta el mapa del cambio de la informalidad.

---

## 29 de noviembre de 2026 · Script de replicación

**Qué se hizo.** Nuevo `scripts/00_replicacion.R`, el script que se entrega para replicar el trabajo (criterio 6 de la rúbrica):

- Revisa que estén los paquetes necesarios.
- Corre en orden los scripts 01 y 02 (opcional, con `construir_panel`), 06 y 07, cada uno en su propio entorno.
- Genera `docs/Entrega_final.pdf` con Quarto.

Se probó con `construir_panel <- FALSE`: tarda unos 40 segundos y deja las tablas del script 06 idénticas. Con `TRUE` no se ha probado de punta a punta. Cada script nuevo de `segunda_entrega/` debe agregarse a este archivo.

---

## 29 de noviembre de 2026 · Scripts organizados por entrega

**Qué se hizo.** Los scripts se separan en dos carpetas:

- `scripts/primera_entrega/` (01, 02, 04, 05, 06): se movieron con `git mv`, así que conservan su historial. No se modifican, porque reproducen lo que ya se entregó.
- `scripts/segunda_entrega/` (07 en adelante): la entrega final. Si necesita algo nuevo de los microdatos, se hace en un script nuevo de esta carpeta y no editando el 02.

La numeración sigue siendo continua. Como los scripts usan `here()`, no cambió ninguna ruta interna; el script 07 se volvió a correr desde su nueva carpeta. Se actualizaron `scripts/README_scripts.md`, `README.md` (árbol y pasos) y la tabla de estado de la guía (sección 0).

---

## 29 de noviembre de 2026 · Estadísticas descriptivas de la entrega final

**Qué se hizo.** Nuevo script `07_descriptivas_entrega_final.R` y sección 2.1 de `Entrega_final.qmd`:

- **Tabla descriptiva** de enero-agosto de 2025 y 2026, con columnas separadas para el total nacional y las 32 áreas (PE3). En las 32 áreas la informalidad pasó de 43,7 % a 42,2 %; en el país, de 55,9 % a 54,9 %, igual que en el script 05.
- **Figura de la informalidad mensual:** un panel por ámbito, cada uno con su propio eje, en lugar del eje de 0 a 100 % que aplanaba la variación (PE5).
- **Figura de la distribución del ingreso** en múltiplos del mínimo, solo las 32 áreas, un panel por año. Se marcan el mínimo y los $2.000.000 (PE5).
- **Gráfica de ingresos en pesos corrientes eliminada**, porque el ingreso dejó de ser un resultado (PE5).
- Las figuras se guardan a 16 cm de ancho, el del texto, para que la letra se lea impresa.
- Las tablas de respuesta a los comentarios del anexo ya no usan códigos: se dividen en comentarios de la presentación (con su fuente) y de la primera entrega (con su criterio). Los títulos del cuerpo tampoco los llevan.

**Por qué no se modificó el script 04.** Reproduce las figuras de la primera entrega, que ya se presentó.

---

## 29 de noviembre de 2026 · Esqueleto del documento final

**Qué se hizo.** Se crea `docs/Entrega_final.qmd` (Quarto, salida en Word y HTML) con las secciones del enunciado. Se redactan primero las correcciones que no dependen de scripts:

| Comentario | Qué quedó en el documento |
| --- | --- |
| PE1, E3 | Pregunta acotada a la informalidad, con su descomposición en empleo formal e informal |
| PE2 | Contexto jurídico con los decretos 1469 y 1470 de 2025, el 159 de 2026 y el auto del Consejo de Estado, en lugar de la prensa |
| PE3 (parcial) | 32 áreas definidas con `AREA`; las cifras nacionales solo como contexto |
| E2 | Controles de la PET de 2025 × `Post` y por qué se eligen así |
| E5 y PE4 (parcial) | Respuesta sobre las 32 áreas e incertidumbre jurídica tratada como parte del tratamiento |

Lo demás (figuras, mapas, tablas de resultados) queda marcado como `[Pendiente · código]`. El anexo A1 tiene la tabla de respuesta a los comentarios con su estado. Las salidas renderizadas se agregan al `.gitignore`.

**Por qué.** Es una entrega grupal: el esqueleto deja a la vista qué falta y quién responde a cada comentario.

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
