# Trabajo Final – Primera Entrega

El aumento del salario mínimo de 2026 y el empleo en Colombia

## 1. Pregunta de investigación

¿Qué efecto tuvo el aumento de 23 % del salario mínimo de 2026 sobre el empleo formal, la informalidad y el ingreso laboral en Colombia, y cómo varió ese efecto según el peso del mínimo en el mercado laboral de cada ciudad?

**Hipótesis:** en las ciudades donde el mínimo está más cerca del ingreso mediano (índice de Kaitz alto), entre enero-agosto de 2025 y enero-agosto de 2026 la informalidad aumentó más y el empleo formal creció menos que en las ciudades con un índice bajo. A la vez, el ingreso de los asalariados formales de la parte baja de la distribución subió cerca del 23 %. El alza habría tenido ganadores, los formales que ganan el mínimo, y perdedores, quienes buscan un empleo formal.

## 2. Motivación

El salario mínimo pasó de $1.423.500 en 2025 a$1.750.905 en 2026 (Decreto 1469 de 2025), un alza de 23 %, más del doble de la de 2025 (9,5 %). El Consejo de Estado suspendió el decreto en febrero, pero un decreto transitorio mantuvo el mismo valor y en julio se levantó la suspensión.

En Colombia más de la mitad de los ocupados es informal y el mínimo coincide con el ingreso mediano, así que una empresa pequeña puede responder pagando más, contratando menos o contratando sin prestaciones. Arango y Pachón (2004) encontraron que en Colombia el mínimo protege a los trabajadores de ingresos medios a costa de los más pobres, pero con alzas mucho menores. Medir qué pasó con un aumento de 23 % es útil para negociar el mínimo de 2027 en diciembre de 2026.

## 3. Descripción de los datos

Usamos los microdatos de la Gran Encuesta Integrada de Hogares (GEIH) del DANE, de enero de 2023 a agosto de 2026 (último mes publicado), en formato CSV. La unidad de observación es la persona dentro de su hogar, y cada registro trae un factor de expansión (FEX_C18) que indica a cuántas personas del país representa. La base apilada tiene 3.041.886 observaciones (personas-mes) y 44 variables.

**Variables:** condición de actividad (ocupado, desocupado o inactivo; categórica), cotización a pensión como indicador de formalidad (dicotómica), ingreso laboral mensual y horas trabajadas (numéricas), y sector, edad, sexo, nivel educativo, ciudad y mes (categóricas).

Cada mes viene en varios módulos (Características generales, Ocupados, No ocupados, entre otros) que se unen con el identificador de persona DIRECTORIO, SECUENCIA_P y ORDEN; luego los meses se apilan.

## 4. Plan general del manejo de datos y metodología

- Lectura de los 44 meses con readr, unión de módulos con left_join por persona y apilamiento con bind_rows.

- Limpieza con janitor: variable formal/informal, ingreso en múltiplos del mínimo de cada año y en pesos constantes con el IPC, marcación de ingresos atípicos. No imputamos faltantes.

- Estimaciones ponderadas con srvyr para personas de 18 a 65 años, dividiendo el factor de expansión por el número de meses agregados.

- Índice de Kaitz por ciudad (mínimo de 2025 sobre ingreso mediano de 2025) y diferencias en diferencias con intensidad de tratamiento (fixest): informalidad ~ Kaitz × 2026, con efectos fijos de ciudad y mes. El cambio 2024-2025 sirve de placebo.

- Gráficos con ggplot2: histogramas del ingreso, series mensuales y dispersión de Kaitz contra cambio en informalidad.

## 5. Análisis preliminar y storytelling

|  |  |  |
| --- | --- | --- |
| Indicador | 2025 | 2026 |
| Salario mínimo mensual | \(1.423.500 | \)1.750.905 |
| Ocupados formales (millones, promedio mensual) | 10,58 | 11,09 |
| Ocupados informales (millones, promedio mensual) | 13,02 | 13,06 |
| Tasa de informalidad (% de ocupados) | 55,2% | 54,1% |
| Ingreso medio formales (millones, corrientes) | 2,85 | 3,37 |
| Ingreso medio informales (millones, corrientes) | 1,06 | 1,26 |
| Media del ingreso (en mínimos) | 1,32 | 1,28 |
| Percentil 25 del ingreso (en mínimos) | 0,56 | 0,53 |
| Ocupados con menos de 1 mínimo | 46,4% | 45,7% |
| Ocupados que reportan exactamente \\(2.000.000 | 4,2% | 9,1% |

Tabla 1. Estadísticas descriptivas de los ocupados, enero-agosto, ponderadas con el factor de expansión

Fuente: elaboración propia con la GEIH (DANE). Informal: ocupado que no cotiza a pensión. Ingresos: ocupados con ingreso laboral positivo; mediana de 1 mínimo en ambos años.

![](assets/364a929c48a32b32dc0a704480e8043f9d4a644afbeaa4c3257a9aea77b6077b.png)

Fuente: Elaboración propia con datos de la GEIH (DANE). Ocupados con ingreso laboral positivo, hasta 4 mínimos. Gráfico 1. Distribución del ingreso laboral en múltiplos del mínimo, 2025 y 2026.

![](assets/f1e3a9043fa56e65c2d1ec1c1a2d97626fb97d3317870d9727d607490b91b26c.png)

Gráfico 2. Tasa de informalidad mensual, 2023-2026.

![](assets/4c7a8f08a006c65ef58fccb4e1c15c592d715be78c6054f1b7b4e04db8a75e38.png)

Gráfico 3. Ingreso de formales e informales frente a la

canasta básica.

El alza sí llegó a los ingresos. El Gráfico 1 muestra que el mínimo es el ingreso más frecuente del país: la mediana es exactamente un mínimo en ambos años (Tabla 1). En 2026 aparece un segundo pico en 1,14 mínimos, que equivale a \$2.000.000, es decir, el mínimo más el auxilio de transporte: la proporción de ocupados que reporta esa cifra exacta pasó de 4,2 % a 9,1 %. Esto sugiere que muchos trabajadores recibieron el nuevo valor y lo reportan con el auxilio incluido. Pero el alza no llegó a todos: cerca de 46 % de los ocupados sigue ganando menos de un mínimo, la cola más baja creció (el percentil 25 bajó de 0,56 a 0,53 mínimos) y la media pasó de 1,32 a 1,28 mínimos, porque el mínimo subió más rápido que los demás ingresos.

La informalidad no subió y el empleo formal creció. El Gráfico 2 muestra una tasa estable, entre 53 % y 59 % desde 2023, sin un salto en enero de 2026. Entre enero y agosto pasó de 55,2 % a 54,1 %, una caída parecida a la de años anteriores (56,5 % en 2023 y 55,6 % en 2024). Además, los ocupados formales aumentaron de 10,58 a 11,09 millones, mientras los informales se mantuvieron en unos 13 millones. A nivel nacional, los datos no muestran el paso a la informalidad que plantea la hipótesis.

Los ingresos subieron para formales e informales. En el Gráfico 3 el ingreso promedio de los formales salta en enero de 2026 y pasa de 2,85 a 3,37 millones entre enero y agosto (18 %); el de los informales sube en proporción similar, de 1,06 a 1,26 millones (19 %). Que el ingreso informal crezca tanto, aunque el mínimo no le aplica, es consistente con el llamado efecto faro: el mínimo sirve de referencia también fuera del empleo formal. Aun así, el informal promedio sigue ganando menos que la canasta básica de un hogar.

La tensión. Los datos agregados apoyan la parte de la hipótesis sobre ingresos, pero no la de informalidad ni la de empleo formal. Hay tres explicaciones que la entrega final debe separar: (i) el efecto existe pero se concentra en las ciudades donde el mínimo pesa más y se diluye en el promedio nacional, lo que mediremos con el índice de Kaitz por ciudad; (ii) las empresas se ajustaron por otras vías, como menos horas o salarios por debajo del mínimo, que la tasa de informalidad no captura; y (iii) ocho meses pueden ser poco tiempo para ver el ajuste. También quedan abiertos el papel de la incertidumbre jurídica entre febrero y julio y si el auxilio de transporte debe contarse como costo laboral.

Cómo nos encamina. Estos resultados confirman que el mínimo es vinculante para una parte muy grande de los trabajadores, lo que justifica la pregunta; muestran que los ingresos sí respondieron, y que el efecto sobre la informalidad, si existe, no se ve en el promedio nacional. Por eso el siguiente paso es comparar ciudades con distinto índice de Kaitz, que es donde la hipótesis puede probarse de verdad.

## Fuentes

• Decreto 1469 de 2025 con el mínimo de $1.750.905 y el auxilio de$249.095 (Consultorsalud)

• Consejo de Estado revoca la suspensión del aumento (El Universal, julio de 2026)

• Suspensión provisional del decreto (Publimetro, febrero de 2026)

• Arango, C. y Pachón, A. (2004). Minimum Wages in Colombia: Holding the Middle with a Bite on the Poor. Borradores de Economía 280, Banco de la República.