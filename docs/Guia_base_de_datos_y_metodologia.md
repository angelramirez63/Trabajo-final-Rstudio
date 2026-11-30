# Guía técnica: qué tiene la base, cómo se construyó y cómo vamos a probar la hipótesis

Este documento describe con exactitud lo que hay hoy en el repositorio (datos, variables, scripts y gráficas) y separa lo que **ya está implementado** de lo que **todavía es un plan**. Está escrito para entender qué estamos haciendo, no para entregarlo.

Convención: `código` es un nombre de archivo, variable o función. Cuando algo es una decisión pendiente o una limitación, aparece marcado como **[Abierto]**.

---

## 0. Resumen en un minuto

- **Pregunta (acotada el 29 de noviembre de 2026, ver `Plan_entrega_final.md`):** ¿Las ciudades donde el salario mínimo pesaba más antes de 2026 tuvieron un aumento relativo mayor de la informalidad tras el alza de 23 % del salario mínimo (de $1.423.500 a $1.750.905)? La primera entrega incluía también el empleo formal y el ingreso como resultados; ahora el empleo formal e informal solo sirven para descomponer el cambio de la informalidad, y el ingreso solo se usa para medir cuánto pesaba el mínimo en cada área (fracción afectada y, como alternativa, el Kaitz).
- **Datos:** microdatos de la GEIH (DANE), enero de 2022 a agosto de 2026, una fila por persona y mes. Panel apilado de 3.961.345 filas y 43 columnas.
- **Flujo:** `data/raw` (parquet por mes y módulo) → script 01 → panel `geih_panel_2022_2026_clean.parquet` → script 02 → bases agregadas por departamento y por área (CSV) → script 04 → figuras y tabla descriptiva → script 05 → cifras de la presentación y del guion.
- **Hipótesis:** donde el mínimo pesa más (mayor fracción de ocupados entre el mínimo viejo y el nuevo), la informalidad subió más tras el alza de 2026. La descomposición dice si fue por menos empleo formal, por más empleo informal o por ambas cosas.
- **Estado:** la parte descriptiva está hecha. La **fracción afectada, el índice de Kaitz, el modelo de diferencias en diferencias y la Shiny App no existen todavía** en el repositorio. La sección 4 deja la especificación decidida.

| Etapa | Script | Estado |
| --- | --- | --- |
| Importar y apilar | `scripts/primera_entrega/01_importar_y_apilar.R` | Hecho |
| Construir variables y bases agregadas | `scripts/primera_entrega/02_limpieza_filtros.R` | Hecho |
| Deflactar con IPC | `scripts/03_deflactacion.R` | No existe; **ya no es necesario** (el ingreso dejó de ser un resultado) |
| Gráficas descriptivas | `scripts/primera_entrega/04_graficos_descriptivos.R` | Hecho (usa 2023-2026) |
| Cifras de la presentación y del guion | `scripts/primera_entrega/05_cifras_presentacion.R` | Hecho (usa 2023-2026) |
| Alza nominal y real del mínimo | `scripts/primera_entrega/06_alza_real_minimo.R` | Hecho (para la motivación) |
| Descriptivas de la entrega final | `scripts/segunda_entrega/07_descriptivas_entrega_final.R` | Hecho (tabla nacional y 32 áreas, dos figuras) |
| Fracción afectada, Kaitz y diferencias en diferencias | (sin nombre) | **No existe** |
| Shiny App | (sin nombre) | **No existe** |

---

## 1. La base de datos

### 1.1 Fuente y estructura de origen

La GEIH (Gran Encuesta Integrada de Hogares, DANE) es una encuesta mensual de hogares. Cada mes se publica en varios módulos, guardados en `data/raw/<año>/<mes>/` como parquet:

| Módulo | Qué contiene |
| --- | --- |
| Características generales, seguridad social en salud y educación | Todas las personas: sexo, edad, educación, afiliación a salud, ubicación, factor de expansión |
| Fuerza de trabajo | Personas en edad de trabajar: indicadores de PET, fuerza de trabajo y actividad |
| Ocupados | Solo ocupados: posición ocupacional, rama, oficio, ingreso, seguridad social laboral |
| No ocupados | Solo no ocupados: marca de desocupado |

**Unidad de observación:** persona dentro de su hogar en un mes. La llave que identifica a una persona en cada módulo es `DIRECTORIO` (vivienda), `SECUENCIA_P` (hogar) y `ORDEN` (persona). No hay seguimiento de las mismas personas entre meses: es una repetición de cortes transversales, no un panel de individuos.

**Cobertura:** enero de 2022 a agosto de 2026 (56 meses; 2026 solo hasta agosto, el último publicado). El script 01 recorre los 5 años y todos los meses, omitiendo septiembre a diciembre de 2026.

**Filas por año del panel:**

| 2022 | 2023 | 2024 | 2025 | 2026 (ene-ago) | Total |
| --- | --- | --- | --- | --- | --- |
| 919.459 | 860.802 | 829.683 | 817.550 | 533.851 | 3.961.345 |

De ellas, 1.695.040 son ocupados. La suma del factor de expansión en un mes es cercana a 51,5 millones de personas, que es la población nacional que representa la muestra.

### 1.2 Cómo se construyó el panel (script 01)

1. Lee los 4 módulos de cada mes y conserva solo las columnas de interés.
2. Convierte a número lo numérico (cambia la coma decimal por punto). `OFICIO_C8` y `RAMA2D_R4` se dejan como texto para no perder ceros a la izquierda.
3. Etiqueta variables: sexo (`P3271`), educación (`P3042` como factor), posición ocupacional (`P6430` como factor), `OCI` ("Ocupado"), `DSI` ("Desocupado"), etc.
4. Une los 4 módulos con `left_join` por la llave de persona, partiendo de Características generales.
5. Verifica en cada mes: que no haya duplicados en la llave, que ningún pegue aumente las filas y que la PET sea ocupados + no ocupados y la fuerza de trabajo sea ocupados + desocupados.
6. Apila los meses con `bind_rows` y guarda el parquet.

**Problemas de los datos originales que el script maneja** (descubiertos al incluir 2022):
- Los cuatro módulos de **enero de 2022** estaban convertidos a parquet con una sola columna, con todo separado por comas y con texto en latin1. `leer_modulo()` los detecta, convierte a UTF-8 y vuelve a separar al leerlos. Los archivos de `data/raw` no se modificaron.
- `PT` no existe en enero a marzo de 2022 y ningún script la usa, así que no se conserva.

### 1.3 Variables del panel (43 columnas)

**Identificación y tiempo**

| Variable | Qué es |
| --- | --- |
| `DIRECTORIO`, `SECUENCIA_P`, `ORDEN` | Llave de la persona (vivienda, hogar, persona) |
| `PERIODO` | Fecha del mes con formato `AAAAMMDD` |
| `ANIO` | Año. Se calcula como los 4 primeros dígitos de `PERIODO` |
| `PER` | Año tal como viene de la encuesta. Es idéntica a `ANIO` en las 3,96 millones de filas |
| `MES` | Mes (1 a 12) |

**Ponderación**

| Variable | Qué es |
| --- | --- |
| `FEX_C18` | Factor de expansión: a cuántas personas del país representa la fila. **Toda estimación debe ponderarse con él.** Sin ponderar, las cifras no son representativas |

**Geografía**

| Variable | Qué es |
| --- | --- |
| `DPTO` | Código del departamento (33 códigos, incluye Bogotá = 11) |
| `AREA` | Ciudad o área metropolitana. **Solo está en las 32 capitales y sus áreas metropolitanas; es `NA` en el 28,7 % de las filas** (el resto de cada departamento) |
| `CLASE` | "Cabecera" o "Centros poblados y rural disperso" |

**Demografía y educación**

| Variable | Qué es |
| --- | --- |
| `P3271` | Sexo ("Hombre" o "Mujer") |
| `P6040` | Edad en años (0 a 111; los 38.801 ceros son menores de un año, no faltantes) |
| `P3042` | Nivel educativo máximo, factor de 14 niveles (ninguno, preescolar, primaria, secundaria, media académica, media técnica, normalista, técnica profesional, tecnológica, universitaria, especialización, maestría, doctorado, no sabe). Es `NA` solo para menores de 3 años |
| `P6160` | Sabe leer y escribir (Si/No) |

**Condición de actividad**

| Variable | Qué es |
| --- | --- |
| `PET` | 1 si está en edad de trabajar (15 años y más). `NA` para menores de 15 |
| `FT` | 1 si está en la fuerza de trabajo (ocupado o desocupado) |
| `FFT` | 1 si está fuera de la fuerza de trabajo |
| `P6240` | Actividad principal de la semana pasada (trabajando, buscando trabajo, estudiando, oficios del hogar, etc.) |
| `OCI` | "Ocupado" si tiene empleo; `NA` en el resto |
| `DSI` | "Desocupado" si busca trabajo; `NA` en el resto |

**Empleo y trabajo (solo ocupados; `NA` para los demás)**

| Variable | Qué es |
| --- | --- |
| `P6430` | Posición ocupacional: 1 obrero o empleado de empresa particular, 2 empleado del gobierno, 3 empleado doméstico, 4 cuenta propia, 5 patrón o empleador, 6 familiar sin remuneración, 7 jornalero o peón, 8 otro |
| `RAMA2D_R4` | Rama de actividad económica (2 dígitos, texto) |
| `OFICIO_C8` | Oficio (código de 4 dígitos, texto) |
| `INGLABO` | **Ingreso laboral mensual en pesos corrientes** (min 0, mediana $1.200.000, media $1.633.123, máx $200.000.000; 60.161 `NA` entre ocupados) |

**Seguridad social laboral** (insumos de formalidad)

| Variable | Qué es |
| --- | --- |
| `P6090` | Afiliado a seguridad social en salud (Si/No) |
| `P6100`, `P6110` | Régimen de afiliación en salud y quién paga la afiliación |
| `P6920` | Cotiza a pensión: 1 cotiza, 2 no cotiza, 3 ya pensionado |
| `P6930`, `P6940` | Tipo de fondo de pensiones y quién paga la cotización |

**Variables que solo se usan para clasificar informalidad** (tamaño de empresa, registro del negocio, contrato, oficio): `P3045S1`, `P3046`, `P3069` (tamaño de la empresa), `P6765`, `P3065`, `P3066`, `P3067`, `P3067S1`, `P3067S2`, `P6775`, `P3068`, `P6450`.

> **[Abierto]** El significado de algunas de estas variables (por ejemplo `P3045S1`, `P3065` a `P3068`, `P6765`) está tomado de cómo las usa el algoritmo del DANE en el script, no del diccionario oficial. Antes de citarlas en el documento final hay que confirmarlas con el diccionario de la GEIH.

### 1.4 Datos externos

| Archivo | Contenido | Uso |
| --- | --- | --- |
| `data/externos/anex-IPC-Indices-sep2026.xlsx` | Índice de precios al consumidor (IPC total, base dic. 2018 = 100) | Hoy solo para mensualizar la canasta básica del gráfico 5. **No se ha usado para deflactar ingresos** |

El salario mínimo está escrito a mano en los scripts 04 y 05 (el mismo vector en los dos) y las líneas de pobreza en el 04 (ver sección 3).

### 1.5 Bases agregadas que salen del script 02

Ambas tienen una fila por unidad geográfica, año y mes, con cálculos ponderados por `FEX_C18`.

| Archivo | Unidad | Filas | Notas |
| --- | --- | --- | --- |
| `Base_Departamentos_GEIH.csv` | `DPTO`, `ANIO`, `MES` | 1.848 | Toda la población del departamento (capital más resto) |
| `Base_Areas_GEIH.csv` | `AREA`, `ANIO`, `MES` | 1.696 | 24 áreas con los 56 meses y 8 áreas con 44 meses (ver abajo). Excluye las filas con `AREA` `NA`. **Es la unidad del modelo de diferencias en diferencias** (la fracción afectada y el Kaitz se calculan desde los microdatos del panel) |

**Cobertura de `AREA` en 2022.** En 2022 solo 24 áreas traen `AREA`. Las otras 8 (códigos 81 Arauca, 85 Casanare, 86 Putumayo, 91 Amazonas, 94 Guainía, 95 Guaviare, 97 Vaupés y 99 Vichada) tienen `AREA` vacía en 2022 y aparecen desde enero de 2023, de modo que tienen 44 meses y no 56. Si se usa 2022 como periodo previo, esas 8 áreas no tienen datos de ese año.

Columnas de ambas bases: `TGP (%)`, `Tasa Empleo (%)`, `Tasa Desempleo (%)`, `Tasa Formalidad (%)`, `Tasa Informalidad (%)`, `Edad_Media`, `Ingreso_Medio_Ocupados`, `Prop_Hombres`, `Prop_Mujeres` y siete `Prop_Educ_*`.

**Por qué importa la unidad.** Con datos de enero a agosto de 2025, la informalidad difiere mucho entre el área y su departamento: Medellín 39,1 % frente a Antioquia 48,6 %; Cartagena 49,6 % frente a Bolívar 65,4 %; Popayán 57,5 % frente a Cauca 79,9 %; Pasto 56,3 % frente a Nariño 82,9 %. En Bogotá y en los departamentos de la Amazonía y la Orinoquía coinciden. Por eso la pregunta "por ciudad" se responde con `AREA`, no con `DPTO`.

---

## 2. Variables importantes y cómo se construyen

### 2.1 Condición de actividad y tasas laborales (script 02)

Se crean `ocupado` (1 si `OCI` es "Ocupado") y `desocupado` (1 si `DSI` es "Desocupado"). Con `FEX_C18` como peso `w`:

| Tasa | Fórmula |
| --- | --- |
| Tasa global de participación (`TGP`) | Σ(w · FT) / Σ(w · PET) × 100 |
| Tasa de ocupación (`Tasa Empleo`) | Σ(w · ocupado) / Σ(w · PET) × 100 |
| Tasa de desocupación (`Tasa Desempleo`) | Σ(w · desocupado) / Σ(w · FT) × 100 |
| Tasa de informalidad | Σ(w · informal) / Σ(w · ocupado) × 100 |
| Tasa de formalidad | Σ(w · formal) / Σ(w · ocupado) × 100 |

**Validación contra el DANE.** Los promedios de 2025 son desocupación 8,90 %, TGP 64,30 % y tasa de ocupación 58,58 %, frente a 8,9 %, 64,3 % y 58,6 % publicados. La desocupación de enero y diciembre de 2025 (11,6 % y 8,0 %), la informalidad de octubre de 2025 (56,1 %) y la desocupación anual de 2022 (11,2 %) y 2023 (10,2 %) también coinciden. La informalidad de diciembre de 2025 da 55,6 % frente a 55,5 % oficial. La tabla mensual completa se imprime al final del script 02 (sección 4 del script). La informalidad de junio a agosto también coincide con los boletines técnicos del DANE (2026 y 2025): total nacional 54,8 % y 55,2 %, 13 ciudades 40,7 % y 41,9 %, 23 ciudades 42,0 % y 43,3 %, y centros poblados y rural disperso 83,1 % y 83,0 %, con diferencias de hasta 0,1 puntos; también coincide la de ciudades sueltas (Bogotá, Sincelejo, Cúcuta, Tunja). Las 32 áreas de `AREA` son las 32 ciudades y áreas metropolitanas del DANE (23 ciudades, 8 capitales de la Amazonía y la Orinoquía y San Andrés). La desocupación de 2025 por departamento difiere del boletín departamental del DANE en 0,2 puntos en promedio y 0,6 como máximo (Córdoba), porque ese boletín publica series empalmadas anuales.

### 2.2 Informalidad: una sola definición, la del DANE

Toda la informalidad del trabajo (bases, gráficas y tabla descriptiva) usa la definición oficial del DANE para la GEIH Marco 2018, basada en la CIET 17 de la OIT. Se construye en el script 02 con la variable `EI` (1 = formal, 0 = informal), que es una traducción a R del código en Stata del DANE guardado en `docs/codigo_informalidad_stata.xlsx`. El script se comparó línea por línea con ese código y con las diapositivas "Nueva medición de informalidad laboral" (DANE, julio de 2022).

La definición combina dos ideas: el **sector informal** (la unidad económica no tiene registro mercantil ni contabilidad; el tamaño de la empresa funciona como variable proxy) y la **ocupación informal** (el trabajador no tiene seguridad social). Cada ocupado queda clasificado según su posición ocupacional (`P6430`):

| Posición ocupacional | Regla |
| --- | --- |
| Empleado del gobierno (2) | Siempre formal |
| Empleado particular, doméstico o jornalero (1, 3, 7) | Formal solo si cumple **a la vez** `SALUD` = 1 y `PENSION` = 1 (ver abajo); si no, informal. El sector y el tamaño de la empresa no cambian esto |
| Cuenta propia o patrón (4, 5) | Formal según la variable intermedia `FORMAL`: registro mercantil en Cámara de Comercio (`P3065`, `P3067`), contabilidad (`P3066`, `P3068`, `P6775`), renovación del registro (`P3067S1`, `P3067S2`), tamaño de la empresa (`P3069`: 6 o más personas formal, 1 a 5 informal) y, para cuenta propia, el oficio (dos primeros dígitos de `OFICIO_C8` entre 00 y 20 formal, 21 o más informal). Se distingue entre independientes con negocio (`P6765` = 7) y sin negocio |
| Familiar sin remuneración (6) y otro (8) | Informal |
| Cualquier posición (1, 2, 3, 4, 5, 7) en las ramas 84 (administración pública) y 99 (organizaciones extraterritoriales) | Formal |

- `SALUD` = 1 si está afiliado a salud en régimen contributivo o especial (`P6100` en 1 o 2) y el empleador paga una parte o el total (`P6110` en 1, 2 o 4); si no sabe el régimen o quién paga, cuenta como afiliado cuando el contrato es escrito (`P6450` = 2).
- `PENSION` = 1 si ya es pensionado (`P6920` = 3) o si cotiza (`P6920` = 1) a un fondo privado, Colpensiones o régimen especial (`P6930` en 1 a 3) y el empleador paga una parte o el total (`P6940` en 1 o 3).
- Para los asalariados el código también calcula `FORMAL` con el tamaño de la empresa, pero `EI` no lo usa: lo que decide es salud y pensión.
- En Stata un valor perdido cuenta como mayor que cualquier número. El script lo reproduce pasando los `NA` de las variables del algoritmo a `Inf`.

Ningún ocupado queda sin clasificar. La definición reproduce las cifras oficiales (sección 2.1).

**Cómo se usa en el resto del trabajo.** El script 02 guarda `data/procesada/geih_informalidad_2022_2026.parquet` (una fila por persona y mes con la llave y `EI`, 12 MB). El script 04 lo une con el panel por la llave `DIRECTORIO`, `SECUENCIA_P`, `ORDEN`, `ANIO` y `MES`, y define `informal` = `EI` = 0.

**Qué se descartó.** La primera entrega usaba una aproximación: informal = no cotiza a pensión (`P6920`). Se abandonó porque clasifica distinto al 7,1 % de los ocupados. En enero a agosto de 2025, el 3,9 % de los ocupados es informal para el DANE aunque cotiza pensión y el 3,2 % es formal para el DANE aunque no cotiza. Las diferencias grandes están en los patrones (44 % de informalidad con el DANE frente a 63 % con la aproximación). Si se quiere, la aproximación puede usarse solo como prueba de robustez.

### 2.3 Ingreso laboral

- `INGLABO` es el ingreso laboral mensual en **pesos corrientes** (no deflactado). Se calcula solo para ocupados.
- **`n_minimos`** (script 04) = `INGLABO` / salario mínimo del mismo año. Un valor de 1 significa ganar exactamente el mínimo vigente. Esto hace comparables años distintos sin deflactar.
- En todas las estimaciones de ingreso se usan solo ocupados con `INGLABO` > 0.
- **`Ingreso_Medio_Ocupados`** (script 02): media ponderada de `INGLABO` entre ocupados con ingreso positivo.
- **Uso en la entrega final:** el ingreso ya no es un resultado. Sirve para construir la fracción afectada y el índice de Kaitz (sección 2.6) y para las figuras descriptivas que muestran que el alza se cumplió (concentración en el mínimo). Como las dos medidas comparan ingresos de 2025 con mínimos en pesos de su año, no requieren deflactar.
- **Auxilio de transporte:** en 2025, el 10 % de los ocupados con ingreso reporta exactamente el mínimo ($1.423.500) y solo el 1,2 % reporta el mínimo más el auxilio ($1.623.500). Quien gana el mínimo lo reporta sin auxilio, así que las medidas de intensidad usan el mínimo solo.

**Calidad del ingreso.** Entre los ocupados, `INGLABO` es `NA` en 4,8 % (2022), 4,3 % (2023), 4,9 % (2024), 2,8 % (2025) y 2,3 % (2026), y es 0 en 0,9 % a 1,5 % según el año. Los familiares sin remuneración tienen `NA` el 100 % de las veces, lo cual es legítimo. El problema real está en independientes y patrones: en 2025, 5,0 % de los patrones tienen `NA` y 3,3 % tienen 0; entre cuenta propia, 1,0 % `NA` y 1,95 % cero. Contar esos casos como 0 bajaba la media 2025 de $1.906.078 a $1.836.389 (3,7 %), por eso se excluyen.

> **[Abierto]** El máximo de `INGLABO` es $200.000.000 y **no se ha tratado ningún ingreso atípico** (la propuesta de la primera entrega decía "marcación de ingresos atípicos"). Afecta las medias, no las medianas ni los percentiles. Como el ingreso ya no es un resultado y la fracción afectada y el Kaitz usan umbrales y la mediana, solo importa para las medias de las figuras descriptivas.

### 2.4 Educación (script 02)

Siete categorías **excluyentes**, calculadas sobre la población en edad de trabajar con nivel educativo informado (excluye 81 registros "no sabe"), de modo que las siete proporciones suman 100 %:

| Variable | Niveles de `P3042` que agrupa |
| --- | --- |
| `Prop_Educ_Ninguno` | Ninguno, preescolar |
| `Prop_Educ_Primaria` | Básica primaria |
| `Prop_Educ_Secundaria` | Básica secundaria |
| `Prop_Educ_Media` | Media académica, media técnica, normalista |
| `Prop_Educ_Tecnica_Tecnologica` | Técnica profesional, tecnológica |
| `Prop_Educ_Universitaria` | Universitaria |
| `Prop_Educ_Posgrado` | Especialización, maestría, doctorado |

El script usa el código numérico del nivel (`as.integer(P3042)`), no el texto.

### 2.5 Otras variables agregadas

- `Edad_Media`: edad promedio ponderada de la población, con denominador igual a la suma de pesos de quienes tienen edad.
- `Prop_Hombres`, `Prop_Mujeres`: proporción ponderada de la población total.
- `Ingreso_Medio_Ocupados`: ver 2.3.

### 2.6 Intensidad del tratamiento: fracción afectada y Kaitz (aún no implementados)

**Decisión (29 de noviembre de 2026):** la medida principal es la **fracción afectada** (Card, 1992) y el Kaitz queda como alternativa. Ambas se miden con todo 2025 (enero a diciembre), antes del tratamiento, ponderadas con `FEX_C18` y entre ocupados con `INGLABO` > 0. **Ninguna existe en el código; hay que construirlas.**

> `FA_c = proporción de ocupados del área c con $1.423.500 ≤ INGLABO < $1.750.905 en 2025`

Son los trabajadores a los que el alza obliga a subir el pago: quien ganaba menos que el mínimo viejo ya estaba por fuera de la norma (casi siempre en la informalidad) y quien ganaba más que el nuevo no se ve tocado.

> `Kaitz_c = $1.423.500 / mediana de INGLABO de todos los ocupados del área c en 2025`

**Cálculo exploratorio con todo 2025** (scripts temporales, no versionados):

| Medida | Rango | Mitad central | Correlación con la informalidad de 2025 | Placebo 2024 (t) | Placebo 2025 (t) |
| --- | --- | --- | --- | --- | --- |
| Fracción afectada | 8,6 % – 38,3 % | 17 % – 27 % | −0,49 | −0,3 | −0,5 |
| Kaitz con mediana | 0,79 – 1,42 | 0,95 – 1,00 | 0,69 | −3,1 | −0,7 |
| Kaitz con media | 0,49 – 1,01 | 0,67 – 0,83 | 0,78 | −4,2 | −1,1 |

El placebo es la regresión del cambio anual de la informalidad por área sobre la medida, ponderada por ocupados. Con el Kaitz falla el de 2024: las áreas con Kaitz alto, que son las más informales, ya reducían su informalidad más rápido antes del alza. Las dos medidas ordenan distinto a las áreas (correlación −0,17).

**Hallazgo anterior sobre la ventana del Kaitz (enero a agosto de 2025, 32 áreas):** el Kaitz va de 0,84 (Bogotá, San Andrés, Mocoa) a 1,58 (Sincelejo). Pero en **10 áreas la mediana es exactamente el mínimo ($1.423.500) y el Kaitz vale 1,00** (otra queda en 0,998), y varias otras comparten los mismos valores (por ejemplo 1,095 en cinco áreas). Eso pasa porque muchos trabajadores ganan justo el mínimo y la mediana cae sobre ese valor.

**La ventana importa.** Con todo 2025 (enero a diciembre) el rango es 0,79 (Mocoa) a 1,42 (Sincelejo) y 11 áreas valen exactamente 1,00. El Kaitz cambia en 17 de las 32 áreas según se use enero-agosto o el año completo, Por eso se fija la ventana en todo 2025 para las dos medidas (decisión 4 de la sección 5).

> **Resuelto (29 de noviembre de 2026):** la mediana discrimina poco y el Kaitz falla el placebo, así que la fracción afectada es la medida principal. La ventana es todo 2025. El Kaitz con mediana se reporta como alternativa y el Kaitz con media se menciona en el texto.

---

## 3. Las gráficas y la tabla: cómo se obtuvieron

Todas salen de `scripts/primera_entrega/04_graficos_descriptivos.R`, que guarda en `outputs/figuras/` a 300 dpi y en `outputs/tablas/`. Lee del panel solo 8 columnas (`ANIO`, `MES`, `DIRECTORIO`, `SECUENCIA_P`, `ORDEN`, `FEX_C18`, `OCI`, `INGLABO`), filtra `ANIO >= 2023` y une la variable `EI` de `geih_informalidad_2022_2026.parquet` por la llave de persona. Ya no usa `P6920`.

### 3.1 Parámetros fijos del script (escritos a mano)

- **Salario mínimo:** 2023 = $1.160.000, 2024 = $1.300.000, 2025 = $1.423.500, 2026 = $1.750.905.
- **Periodo comparable:** enero a agosto de cada año (para comparar periodos iguales, porque 2026 solo llega a agosto).
- **Línea de pobreza monetaria nacional del DANE por persona:** 2023 = $435.375, 2024 = $460.198, 2025 = $482.041.
- **Ocupados** = filas con `OCI` = "Ocupado". Todos los cálculos usan `FEX_C18` como peso.
- **Cuantiles ponderados** con `cuantil_p()` (se ordena el valor y se toma el primero cuyo peso acumulado alcanza el cuantil).

> **[Abierto]** Estos valores no se leen de ninguna fuente dentro del repositorio; si cambian hay que editar el script.

### 3.2 Gráfico 1 y 2: histogramas del ingreso en mínimos (`01_...png`, `02_...png`)

- **Datos:** ocupados con ingreso positivo, enero a agosto, 2025 y 2026, con `n_minimos` ≤ 4.
- **Cálculo:** histograma ponderado con `weight = FEX_C18`, en densidad, con barras de 0,05 (gráfico 1) y de 0,25 (gráfico 2) mínimos, centradas para que el mínimo exacto caiga en la barra de 1. Cada año se divide por su propio mínimo.
- **Qué muestra:** el ingreso se concentra alrededor del mínimo (en 2026, el 10,1 % de los ocupados con ingreso gana $1.750.905 o $1.750.000) y aparece un segundo pico en 1,14 mínimos ($2.000.000, el mínimo más el auxilio de transporte). Cuidado con decir "exactamente un mínimo": en 2026 solo el 4,4 % reporta $1.750.905 y el valor exacto más frecuente es $2.000.000 (9,1 %); en 2025 sí lo es el mínimo ($1.423.500, 9,2 %).

### 3.3 Gráfico 3: box plot del ingreso por año (`03_...png`)

- **Datos:** ocupados con ingreso positivo, enero a agosto de cada año, 2023 a 2026, en mínimos.
- **Cálculo:** percentiles 5, 25, 50, 75 y 95 ponderados (calculados a mano y dibujados con `stat = "identity"`) y la media ponderada como rombo. No se dibujan atípicos.

### 3.4 Gráfico 4: tasa de informalidad mensual (`04_...png`)

- **Datos:** todos los ocupados, mes a mes, enero de 2023 a agosto de 2026.
- **Cálculo:** media ponderada de `informal` (definición del DANE, ver 2.2) por mes. Líneas verticales en cada enero con el porcentaje de alza del mínimo (2023 = 16 %, escrito a mano; 2024, 2025 y 2026 se calculan de la serie del mínimo).

### 3.5 Gráfico 5: ingreso de formales e informales frente a la canasta (`05_...png`)

- **Ingresos:** media ponderada de `INGLABO` (con `INGLABO` > 0) por mes, separada en formal e informal (definición del DANE), en millones de pesos **corrientes**, más el salario mínimo vigente.
- **Canasta básica** (es una **estimación propia, no un dato oficial mensual**):
  1. Línea de pobreza anual del DANE por persona (2023 a 2025).
  2. Se mensualiza multiplicándola por el IPC del mes sobre el IPC promedio del año, de modo que el promedio anual queda igual al oficial.
  3. Se multiplica por las personas por hogar de cada año, calculadas en la GEIH (hogar = `DIRECTORIO` + `SECUENCIA_P` por mes, ponderado con el factor del hogar).
  4. Para 2026 no hay línea publicada: se proyecta la de 2025 con el IPC.

### 3.6 Tabla de estadísticas descriptivas (`outputs/tablas/estadisticas_descriptivas.csv`)

Por año (enero a agosto): ingreso mediano y medio, ingreso medio de formales e informales, porcentaje que gana alrededor de un mínimo (entre 0,95 y 1,05 mínimos), porcentaje que gana menos de 0,95 mínimos, ocupados en millones (promedio mensual) y tasa de informalidad. Es la base de los números de la Tabla 1 de la primera entrega.

> **[Abierto, parcialmente resuelto]** El script 05 reproduce los ocupados formales e informales en millones (con la definición del DANE: 10,41 y 13,19 en 2025) y el 4,2 % y 9,1 % que reporta exactamente $2.000.000. La media del ingreso en mínimos (1,32 y 1,28) y el percentil 25 (0,56 y 0,53) salen del script 04 (objeto `cajas`: se imprimen pero no se guardan en CSV). Sigue abierta la fila "ocupados con menos de 1 mínimo" (46,4 % y 45,7 %): no sale de "menos de 1 mínimo", sino de un umbral de 0,995 mínimos. Con menos de 1 mínimo da 48,2 % y 51,9 %, y con menos de 0,95 da 43,4 % y 44,4 %. La diferencia viene de que el 5,8 % de los ocupados de 2026 reporta $1.750.000, que queda justo debajo del mínimo. Hay que escoger un umbral y escribirlo en la tabla.

> **[Abierto]** La Tabla 1 y los gráficos 4 y 5 de `Primera_entrega.md` se hicieron con la aproximación por pensión. Con la definición del DANE cambian: la tasa de informalidad de enero a agosto pasa a 55,9 % en 2025 y 54,9 % en 2026 (antes 55,2 % y 54,1 %); el ingreso medio de los formales a $2,82 y $3,35 millones (antes 2,85 y 3,37) y el de los informales a $1,11 y $1,31 millones (antes 1,06 y 1,26). La mediana, la media, el porcentaje en el mínimo y los ocupados no cambian. Hay que actualizar esos números y las dos figuras en el documento de la entrega.

### 3.7 Lo que las gráficas muestran hasta ahora

La mediana del ingreso es 1 mínimo en 2025 ($1.423.500) y casi 1 en 2026 ($1.750.000, o sea 0,9995 mínimos); el ingreso medio baja de 1,32 a 1,28 mínimos de 2025 a 2026 (el mínimo creció más que el ingreso medio); la informalidad promedio (definición del DANE) cae de 55,9 % a 54,9 % entre enero-agosto de 2025 y 2026; el ingreso medio de los formales sube 18,6 % y el de los informales 18,2 %. A nivel nacional **no se ve** el salto de informalidad que plantea la hipótesis, lo cual es la razón de pasar al análisis por ciudad.

---

## 4. Cómo probaremos la hipótesis: metodología y especificación

> Nada de esto está implementado, salvo los insumos descriptivos. Se basa en el plan de la primera entrega (diferencias en diferencias con intensidad de tratamiento, `fixest`, placebo 2024-2025) y lo detalla. Desde el 29 de noviembre de 2026 sigue la pregunta acotada y la especificación decidida en `Plan_entrega_final.md` (secciones 1.1 a 1.5). Las decisiones que faltan están marcadas como **[Abierto]**.

### 4.1 Hipótesis

Sea `FA_c` la intensidad del tratamiento en el área `c` (fracción afectada, sección 2.6), y `Post_t` = 1 desde enero de 2026.

- **Hipótesis principal:** las áreas con mayor fracción afectada tuvieron mayor aumento relativo de la informalidad tras el alza. Coeficiente esperado: β > 0.
- **Descomposición (no es una hipótesis aparte):** si β > 0, se analiza si el cambio vino de menos empleo formal, de más empleo informal o de ambas cosas, y si la ocupación total cambió (reasignación frente a destrucción de empleo).

La GEIH encuesta hogares distintos cada mes y no sigue a las personas, así que no se observan transiciones de formal a informal: solo cambios netos en el número de formales e informales de cada área. Los resultados se redactan como "compatibles con" un mecanismo.

Las hipótesis de la primera entrega sobre el empleo formal (como resultado propio) y el ingreso (alza de cerca de 23 % en la parte baja y efecto faro) salen de la pregunta.

### 4.2 Idea central: diferencias en diferencias con intensidad continua

Todas las áreas recibieron el alza, así que no hay grupo de control "puro". La identificación viene de que el alza obliga a subir el pago de una proporción distinta de trabajadores en cada área. Se compara el cambio entre antes y después de enero de 2026 **entre áreas con distinta fracción afectada**. En la regresión no hay grupos: cada área tiene su intensidad continua. Los grupos (fracción afectada alta o baja, corte en la mediana) solo se usan en la gráfica de tendencias. El efecto común a todas las áreas (el alza misma, la inflación, la coyuntura nacional) lo absorben los efectos fijos de tiempo.

**Supuesto de identificación:** sin el alza de 23 %, la informalidad habría evolucionado igual en áreas con fracción afectada alta y baja.

**Qué mide β:** el mínimo sube todos los años (16 % en 2023, 12,1 % en 2024, 9,5 % en 2025), así que los años previos no son "sin tratamiento". β mide el efecto de un alza excepcionalmente grande frente a las habituales.

### 4.3 Especificación principal (panel área-mes)

Unidad: área `c` (32 áreas de `Base_Areas_GEIH.csv`) y mes `t`. Periodo: enero de 2023 a agosto de 2026 (las 32 áreas tienen datos completos desde 2023; en 2022 faltan 8). Son **1.408 observaciones** (32 × 44), con 32 grupos para los errores.

```
Y_ct = α_c + γ_t + β · (FA_c × Post_t) + (Z_c,2025 × Post_t)'δ + ε_ct
```

- `Y_ct`: resultado del área en el mes, medido de tres formas (son las alternativas metodológicas del plan, sección 1.3). Con `F` = formales ponderados, `I` = informales ponderados y `PET` = población en edad de trabajar:

  | Medida | Resultados | Identidad | Para qué |
  | --- | --- | --- | --- |
  | 1. Principal | Tasa de informalidad `I / (I + F)` (`Tasa Informalidad (%)`, ya está en la base) | — | Cifra oficial del DANE y la más fácil de comunicar |
  | 2. Logaritmos | `ln(I / F)`, `ln F`, `ln I` | `β[ln(I/F)] = β[ln I] − β[ln F]` | Reparte el efecto entre formales e informales. Los niveles son sensibles al crecimiento de la población y ruidosos en las áreas pequeñas |
  | 3. Tasas sobre la PET | `F / PET`, `I / PET`, `(F + I) / PET` | `β[ocupación] = β[formal] + β[informal]` | No depende de la población. Distingue reasignación (cae la tasa formal, sube la informal y la ocupación no cambia) de destrucción de empleo (cae la ocupación) |

  **No están en la base** `F`, `I` ni la PET por área y mes: el script 02 calcula `Formales_Pond` y `PET_Pond` pero no los exporta. Hay que agregarlos, junto con los informales y los conteos sin ponderar.
- `α_c`: efectos fijos de área. Absorben el nivel de `FA_c`, por eso **no se incluye `FA_c` solo**.
- `γ_t`: efectos fijos de **año-mes**. Absorben `Post_t` y la estacionalidad común. Debe ser año-mes (por ejemplo 2026-03), no solo el mes del año; si fuera solo el mes del año, `Post_t` no queda absorbido y se confunde con la tendencia.
- `β`: coeficiente de interés. Es el efecto diferencial del alza por punto de fracción afectada. Se reporta como la diferencia entre un área del percentil 75 y una del percentil 25 de `FA_c`.
- `Z_c,2025 × Post_t`: controles (comentario E2 del plan, **resuelto**). Características de la **PET** de 2025 por área (participación por nivel educativo, edad media, proporción de hombres) y la tasa de informalidad de 2025, fijas e interactuadas con `Post_t`. Se usan la PET y 2025, y no los ocupados de cada mes, porque el alza puede cambiar quién trabaja: un control afectado por el tratamiento absorbería parte del efecto. La informalidad de 2025 × `Post` controla que las áreas más informales sigan su propia tendencia de convergencia. Los resultados se reportan con y sin controles. Las variables de la base (`Edad_Media`, `Prop_Hombres`, educación) están calculadas sobre toda la población; hay que calcularlas sobre la PET de 2025.
- Estimación con `fixest::feols`, **ponderando por los ocupados del área en 2025** (peso fijo; el script 02 no exporta los ocupados ponderados por área) y con errores agrupados por área. Sin ponderar, como robustez.
- **Frecuencia mensual.** La precisión de β depende de las 32 áreas, no del número de filas: promediar a trimestres daría casi el mismo β. Se usa el mes porque no pierde filas y porque el periodo posterior (enero a agosto) no cierra en trimestres.

### 4.4 Prueba de supuestos y falsificación

1. **Placebo 2024-2025.** Repetir la especificación con `Post` = 1 desde enero de 2025 sobre los datos de 2024 a 2025 (el mínimo subió 9,5 %). Un β placebo cercano a cero apoya que el resultado de 2026 no es una diferencia de tendencia entre áreas.
2. **Estudio de eventos.** Reemplazar `Post_t` por interacciones de `FA_c` con cada periodo, con el último trimestre de 2025 como referencia: **por trimestre en el cuerpo** del documento y **por mes en el anexo**. Se revisa si hay anticipación en diciembre de 2025, cuando se anunció el alza. El tercer trimestre de 2026 solo tiene julio y agosto. Los coeficientes antes de 2026 deben ser cercanos a cero (tendencias paralelas); lo que cambie en 2026 es el efecto.
3. **Estacionalidad.** El comparable natural es enero-agosto de cada año; usar efectos fijos de mes del año además de año-mes, o comparar solo esos meses.
4. **Gráfica de tendencias paralelas.** La informalidad mensual 2023-2026 de las áreas con fracción afectada alta frente a las de fracción afectada baja (corte en la mediana), con una línea en enero de 2026 (comentario P1 de la plenaria).
5. **Pocos clústeres.** Wild cluster bootstrap programado a mano con `fixest` (pesos de Rademacher por área, hipótesis nula impuesta; `fwildclusterboot` no está en los paquetes de clase y salió de CRAN) y efecto mínimo detectable. Cálculo exploratorio con los cambios de 2024 y 2025: 1,6 a 1,9 puntos de informalidad por una desviación estándar más de fracción afectada (0,9 a 1,1 con el Kaitz). Se recalcula con enero–agosto en el script de modelos.
6. **Sensibilidades.** El Kaitz como intensidad; sin ponderar; colapsado a antes y después (enero–agosto de 2026 frente a enero–agosto de 2025, 64 observaciones, robusto a la correlación serial); por departamento. **No se incluyen** sensibilidades por choques regionales (ciudades de frontera, terremoto). Agosto de 2026 se queda en la muestra: el terremoto se refleja en septiembre, que está fuera.

### 4.5 Robustez con microdatos y alternativas descartadas

- **Regresión individual:** la probabilidad de ser informal (`EI` = 0) sobre `FA_c × Post_t`, con controles individuales (educación, sexo, edad), efectos fijos de área y de año-mes, ponderada con `FEX_C18` y con errores agrupados por área. Mejora la precisión de los controles, pero la variación del tratamiento sigue viniendo de 32 áreas. Es robustez de la medida 1.
- **Alternativas descartadas como especificación principal** (detalle en `Plan_entrega_final.md`, sección 1.5): el antes y el después nacional (no tiene contrafactual); el Kaitz con mediana o con media (casi no varía o se confunde con la informalidad, y falla el placebo de 2024); la intensidad binaria (pierde información; solo se usa en la gráfica de tendencias); el panel trimestral (casi el mismo β con menos filas); los controles de los ocupados mes a mes (malos controles).
- **Ingreso:** ya no se estima. Se conserva la gráfica descriptiva de concentración en el mínimo (gráficos 1 y 3), que muestra que el nuevo mínimo "llegó" al ingreso reportado y justifica medir la exposición con la fracción afectada.

### 4.6 Qué falta para implementarlo

| Pendiente | Dónde |
| --- | --- |
| Fracción afectada y Kaitz por área (2025) | Nuevo script o sección en 02 |
| Formales, informales, ocupados, PET y población por área y mes (ponderados y sin ponderar) | Script 02 (exportar `Formales_Pond`, `PET_Pond`, `Poblacion_Total`, los ocupados y los informales) |
| Controles: características de la PET de 2025 por área | Script 02 o el de intensidad |
| Estimación de las tres medidas, placebo, estudio de eventos y wild bootstrap | Script de modelos (`fixest`) |
| Tabla de resultados, gráfica de contribuciones de formales e informales y figura de coeficientes | Script de modelos |
| Mapas de la fracción afectada y del cambio de la informalidad | Script de modelos o de figuras (`sf`) |

**Paquetes.** Se usan los vistos en clase (`docs/lista_de_paquetes_en_clase_r.md`): `dplyr`, `tidyr` y `lubridate` para la agregación; `fixest` para el modelo, el estudio de eventos y el wild bootstrap programado a mano; `modelsummary` para las tablas; `ggplot2`, `scales` y `ggrepel` para las gráficas; `sf`, `BAMMtools` y `leaflet` para los mapas; `quarto` o `rmarkdown` para el documento; `shiny`, `shinydashboard`, `plotly` y `DT` para la app. Fuera de la lista se mantienen `arrow` y `here`, que ya usan los scripts. Detalle en `Plan_entrega_final.md`, sección 4.1.

### 4.7 Limitaciones que debemos reconocer

- **Pocos clústeres.** Con 32 áreas, los errores estándar agrupados por área son poco confiables; hay que ser prudentes con la significancia (bootstrap tipo wild cluster).
- **Efecto relativo, no absoluto.** Esta especificación identifica la diferencia entre áreas, no el efecto promedio del alza en el país (lo común lo absorben `γ_t`).
- **Intensidad correlacionada con otras cosas.** Un Kaitz alto va con ciudades más pobres e informales, que ya venían convergiendo (por eso falla su placebo y no es la medida principal). La fracción afectada pasa los placebos, pero también se correlaciona con la informalidad (−0,49). El estudio de eventos, los placebos y el control de informalidad de 2025 × `Post` se ocupan de esto.
- **Muestra pequeña en algunas áreas.** Cada área-mes tiene entre 94 y 1.503 ocupados observados (mediana 765); las áreas que corresponden a departamentos enteros pequeños (Amazonas, Guainía, Vaupés, Vichada, San Andrés, Arauca, Casanare, Putumayo, Guaviare) son más ruidosas. **[Abierto]** decidir si se excluyen o se trabaja solo con las ciudades principales. Con datos de 2023 a 2026, la desviación típica mensual de la informalidad es de 8 a 9 puntos en Leticia, Inírida, Mocoa y Puerto Carreño y menor de 2 en Medellín y Villavicencio, y hay celdas extremas (por ejemplo, Leticia en agosto de 2025 con desocupación de 0 %). Conviene agregar por periodo (enero-agosto) en vez de usar el mes suelto.
- **Periodo corto.** Solo hay 8 meses posteriores al alza y puede ser poco para ver el ajuste.
- **Terremoto del 10 de agosto de 2026.** Un sismo de magnitud 7,4, con epicentro en Chocó, afectó a Cali, Manizales y Pereira. En agosto de 2026, el último mes del periodo posterior, la tasa de ocupación nacional cae 2,2 puntos frente a julio (en 2025 había caído 0,5), y entre las áreas la caída es de 5,0 puntos en Pereira y 2,0 en Cali. **Decisión (29 de noviembre de 2026):** agosto se queda en la muestra y no hay sensibilidad sin agosto, porque los efectos del sismo se reflejan en septiembre, que está fuera del periodo. **[Abierto]** confirmar en el boletín técnico del DANE si ajustó los factores de expansión de ese mes: una fuente lo menciona y no se pudo verificar.
- **Incertidumbre jurídica.** El Consejo de Estado suspendió el decreto en febrero y se levantó la suspensión en julio. El mínimo de $1.750.905 rigió todo 2026 (el Decreto 159 de 2026 mantuvo el valor durante la suspensión), así que la incertidumbre se trata como parte del tratamiento; como robustez, se estima el efecto mes a mes.
- **Auxilio de transporte.** Quien gana el mínimo lo reporta sin auxilio (en 2025, 10 % reporta exactamente el mínimo y 1,2 % el mínimo más el auxilio), así que la fracción afectada y el Kaitz usan el mínimo solo (sección 2.3).
- **Cambios netos, no transiciones.** La GEIH no sigue a las personas: la descomposición muestra cambios netos de formales e informales, no flujos de un estado a otro.

---

## 5. Decisiones que necesitamos tomar antes de implementar

1. ~~¿Una sola definición de informalidad?~~ **Resuelto:** se usa la del DANE en todo el trabajo (sección 2.2).
2. ~~¿Cómo medimos el peso del mínimo?~~ **Resuelto (29 de noviembre de 2026):** fracción afectada de 2025 como medida principal y Kaitz con mediana de todos los ocupados como alternativa (sección 2.6).
3. ¿Qué áreas incluimos? Las 32, o solo las ciudades principales. Propuesta: las 32.
4. ~~¿Qué periodo y qué ventana?~~ **Resuelto (29 de noviembre de 2026):** panel mensual de enero de 2023 a agosto de 2026; intensidad medida con todo 2025; el colapsado compara enero–agosto.
5. ¿Cómo tratamos los ingresos atípicos (recorte por percentil, por ejemplo)? Pierde importancia: el ingreso ya no es un resultado y las medidas de intensidad usan umbrales y la mediana; solo afecta las medias de las figuras descriptivas.
6. ~~¿Qué incluye el costo laboral?~~ **Resuelto (29 de noviembre de 2026):** el mínimo solo, porque el ingreso reportado en el mínimo no incluye el auxilio (sección 2.3).
7. ~~¿Qué resultados estudiamos?~~ **Resuelto (29 de noviembre de 2026):** solo la informalidad, con su descomposición en empleo formal e informal (sección 4.1 y `Plan_entrega_final.md`).
8. ~~¿Qué controles entran?~~ **Resuelto (29 de noviembre de 2026):** características de la PET de 2025 y la informalidad de 2025, interactuadas con `Post` (sección 4.3).
9. ~~¿Cómo se ponderan las áreas?~~ **Resuelto (29 de noviembre de 2026):** por los ocupados de 2025; sin ponderar como robustez.

---

## 6. Referencia rápida de archivos

| Archivo | Qué es |
| --- | --- |
| `data/raw/<año>/<mes>/*.parquet` | Microdatos originales de la GEIH, 4 módulos por mes |
| `data/externos/anex-IPC-Indices-sep2026.xlsx` | IPC del DANE |
| `data/procesada/geih_panel_2022_2026_clean.parquet` | Panel persona-mes (3.961.345 filas, 43 columnas) |
| `data/procesada/Base_Departamentos_GEIH.csv` | Indicadores por departamento, año y mes |
| `data/procesada/Base_Areas_GEIH.csv` | Indicadores por ciudad o área metropolitana, año y mes |
| `data/procesada/geih_informalidad_2022_2026.parquet` | Clasificación formal/informal (`EI`) por persona y mes |
| `docs/codigo_informalidad_stata.xlsx` | Código oficial del DANE para la informalidad (insumo del script 02) |
| `outputs/figuras/01` a `05` | Gráficos de la primera entrega |
| `outputs/tablas/estadisticas_descriptivas.csv` | Tabla descriptiva por año |
| `outputs/tablas/tabla1_presentacion.csv`, `serie_informalidad_ene_ago.csv`, `cambio_ingreso_figura10.csv` y `cifras_datos.csv` | Cifras de la presentación y del guion (script 05) |
| `docs/Primera_entrega.md` | Primera entrega |
| `docs/notas_primera_entrega.xlsx` | Observaciones del equipo pedagógico |
| `docs/G8_salario_minimo_2026_v3.pptx` y `docs/Guion_G8_salario_minimo_2026_v2.docx` | Presentación enviada y su guion (versiones vigentes) |
| `docs/Registro_de_cambios.md` | Qué se cambió en la documentación y por qué |
| `docs/Plan_entrega_final.md` | Plan del documento final, pregunta acotada y matriz de retroalimentación |
| `outputs/tablas/alza_minimo_nominal_real.csv` | Alza nominal y real del mínimo 2023-2026 (script 06) |

