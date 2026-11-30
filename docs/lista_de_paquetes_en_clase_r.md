# Catálogo y Organización de Paquetes de R por Clase

Este documento contiene la lista consolidada de los **19 paquetes de R** utilizados a lo largo de las 12 clases/scripts analizados, organizados por su propósito general, el script específico en el que aparecen y la función detallada que cumplen dentro del código.

---

## 1. Catálogo Global de Paquetes

| Paquete | Categoría / Dominio | Propósito Principal |
| :--- | :--- | :--- |
| **`dplyr`** | Manipulación de Datos | Verbos clave (`select`, `filter`, `mutate`, `arrange`, `group_by`, `summarise`) y tuberías (`%>%`). |
| **`tidyr`** | Manipulación de Datos | Remodelación de tablas entre formatos ancho (*wide*) y largo (*long*). |
| **`readr`** | Entrada / Salida | Lectura rápida de datos tabulares y CSV estructurados. |
| **`readxl`** | Entrada / Salida | Lectura de archivos de Microsoft Excel (`.xlsx`). |
| **`openxlsx`** | Entrada / Salida | Lectura y exportación de archivos Excel multijoja sin dependencias externas. |
| **`lubridate`** | Manejo de Fechas | Manipulación, conversión y extracción de componentes temporales (años, meses, semanas, días). |
| **`stringr`** | Manipulación de Texto | Procesamiento de cadenas de texto y expresiones regulares. |
| **`ggplot2`** | Visualización Estática | Gramática de gráficos por capas (histogramas, dispersión, líneas, mapas, etc.). |
| **`ggthemes`** | Visualización Estática | Temas prediseñados y paletas de colores estilo Stata, Excel, *The Economist*, etc. |
| **`ggrepel`** | Visualización Estática | Ajuste automático de etiquetas de texto sobre gráficos para evitar solapamientos. |
| **`scales`** | Visualización Estática | Formateo dinámico de escalas numéricas, porcentajes y monedas en ejes. |
| **`BAMMtools`** | Análisis Geoespacial / Mapas | Cálculo de intervalos y cortes naturales (algoritmo de Jenks) para mapas coropléticos. |
| **`sf`** | Análisis Geoespacial / SIG | Manejo de geometrías espaciales (*Simple Features*), proyecciones (CRS) y uniones espaciales. |
| **`leaflet`** | Mapas Interactivos | Construcción de mapas web interactivos por capas (polígonos, marcadores, leyendas). |
| **`plotly`** | Gráficos Interactivos | Conversión de gráficos estáticos a HTML interactivo y creación de gráficos nativos en JS. |
| **`gganimate`** | Animación | Creación de animaciones basadas en ggplot2 agregando dimensiones temporales. |
| **`gifski`** | Renderizado | Motor de renderizado para exportar animaciones a formato `.gif`. |
| **`DT`** | Tablas Interactivas | Renderizado de DataTables interactivas con paginación, búsqueda y ordenamiento. |
| **`crosstalk`** | Interactividad Lado-Cliente | Comunicación y filtrado cruzado entre widgets interactivos (*plotly*, *DT*) sin servidor R. |
| **`modelsummary`** | Econometría / Reportes | Tablas descriptivas, de balance, correlación y presentación de modelos econométricos. |
| **`lmtest`** | Econometría / Diagnóstico | Pruebas de hipótesis econométricas sobre supuestos de MCO (ej. Breusch-Pagan). |
| **`sandwich`** | Econometría / Varianza | Estimación de matrices de covarianza robustas a heterocedasticidad (`vcovHC`). |
| **`fixest`** | Econometría Avanzada | Estimación rápida de modelos con múltiples efectos fijos y errores agrupados (*cluster*). |
| **`AER`** | Econometría Avanzada | Estimación de modelos de Variables Instrumentales (MC2E / IV) con `ivreg()`. |
| **`estimatr`** | Econometría | Herramientas complementarias de estimación lineal con errores robustos. |
| **`robotstxt`** | Web Scraping Ético | Inspección e interpretación del archivo `robots.txt` para scraping respetuoso. |
| **`httr2`** | Web Scraping / Red | Construcción y ejecución de peticiones HTTP con control de velocidad (*throttling*) y *User-Agent*. |
| **`httr`** | Consumo de APIs | Peticiones HTTP a servicios API (`GET`, manejo de códigos de respuesta). |
| **`rvest`** | Web Scraping | Extracción y consulta de nodos de documentos HTML usando selectores CSS. |
| **`chromote`** | Web Scraping Dinámico | Control automatizado de Google Chrome sin interfaz (*headless*) para páginas dinámicas con JavaScript. |
| **`jsonlite`** | Parsing de Datos | Conversión de estructuras de datos en formato JSON a *data frames* nativos de R. |
| **`rmarkdown`** | Reportería Dinámica | Generación de documentos HTML/PDF/Word combinando código R ejecutable y Markdown. |
| **`quarto`** | Reportería Dinámica | Sistema de publicación técnica y científica de última generación. |
| **`shiny`** | Aplicaciones Web | Creación de tableros y aplicaciones web interactivas alimentadas por R en tiempo real. |
| **`shinydashboard`** | Diseño Web | Estructuración de tableros de control profesionales (*dashboards*) dentro de Shiny. |
| **`gapminder`** | Base de Datos | Datos socioeconómicos globales utilizados con fines pedagógicos. |

---

## 2. Uso de Paquetes por Sección y Script

### **Clase 4: Manipulación de Datos en R**
* **Script:** `04_Clase_4 (1).R`
* **Paquetes:**
  * `openxlsx`: Carga de datos almacenados en formato Excel (`.xlsx`).

---

### **Clase 6: Manipulación de Datos en R - EDA con `dplyr`**
* **Script:** `06_Clase_6.R`
* **Paquetes:**
  * `dplyr`: Verbos principales de transformación (`select`, `mutate`, `filter`, `group_by`, `summarise`, `arrange`) y operador pipe (`%>%`).
  * `tidyr`: Remodelación de datos con `pivot_longer()` y `pivot_wider()`.
  * `readr`: Carga rápida de archivos de datos estructurados CSV (`read_csv`).
  * `openxlsx`: Exportación de tablas consolidadas y data frames a archivos Excel con múltiples pestañas.

---

### **Clase 7: Introducción a Gráficas en R**
* **Script:** `07_Clase_7.R`
* **Paquetes:**
  * `ggplot2`: Construcción de gráficas fundamentales (histogramas, boxplots, dispersión, curvas de densidad, facetas con `facet_wrap` y `facet_grid`).
  * `dplyr`: Filtrado y agregación previa de datos para graficar.
  * `lubridate`: Manejo básico de variables temporales.
  * `openxlsx`: Carga de páneles de datos socioeconómicos desde Excel.

---

### **Clase 8: Visualización Avanzada con `ggplot2`**
* **Script:** `08_Clase_8.R`
* **Paquetes:**
  * `ggplot2`: Gráficos complejos (mapas de calor con `geom_tile`, transformaciones y gráficos de doble eje $y$).
  * `dplyr`: Preparación de series de tiempo y llenado de combinaciones faltantes en fechas con `expand.grid()`.
  * `lubridate`: Manipulación avanzada de fechas (`year`, `month`, `week`, `wday`).
  * `ggthemes`: Estilos visuales prediseñados (*Stata*, *Excel*, *The Economist*).
  * `ggrepel`: Anotaciones de picos máximos con `geom_label_repel()` evitando solapamientos.
  * `scales`: Formateo de etiquetas en los ejes numéricos (`label_dollar`, `label_number`).
  * `plotly`: Conversión de gráficos estáticos a dinámicos con `ggplotly()`.
  * `gganimate`: Creación de animaciones de series de tiempo (`transition_reveal`, `transition_time`).
  * `gifski`: Renderizado de las animaciones a formato GIF.
  * `gapminder`: Conjunto de datos socioeconómicos globales de demostración.

---

### **Clase 9 (Parte 1): Documentos Interactivos con RMarkdown, Quarto y `htmlwidgets`**
* **Script:** `09_Clase_9_1_RMarkdown (1).R`
* **Paquetes:**
  * `rmarkdown`: Compilación de archivos dinámicos `.Rmd` hacia HTML usando `render()`.
  * `quarto`: Renderizado de documentos dinámicos Quarto (`.qmd`).
  * `plotly`: Gráficos interactivos nativos (`plot_ly()`) y personalización de *tooltips*.
  * `DT`: Tablas de datos interactivas con filtrado, búsqueda y formato condicional (`datatable()`).
  * `leaflet`: Creación de mapas web interactivos con capas e íconos.
  * `crosstalk`: Filtrado dinámico en paralelo entre gráficos de *plotly* y tablas de *DT* sin requerir un servidor Shiny.
  * `dplyr` / `ggplot2` / `gapminder`: Procesamiento de datos y fuente temática de los reportes.

---

### **Clase 9 (Parte 2): Introducción a Shiny para Aplicaciones Web Interactivas**
* **Script:** `09_Clase_9_2_Shiny.R`
* **Paquetes:**
  * `shiny`: Desarrollo de la interfaz de usuario (`ui`) y lógica de servidor (`server`) reactiva.
  * `shinydashboard`: Estructuración visual de páneles con menú lateral, cajas de valor (`valueBox`) y módulos.
  * `plotly` / `DT`: Integración de componentes interactivos reactivos dentro del dashboard (`renderPlotly`, `renderDT`).
  * `dplyr` / `ggplot2` / `gapminder`: Manipulación reactiva de los datos y gráficos de la aplicación.

---

### **Clase 11: Econometría en R**
* **Script:** `11_Clase_11 - Copy.R`
* **Paquetes:**
  * `modelsummary`: Generación y exportación de tablas descriptivas, de balance de aleatorización (RCT) y resumen comparativo de modelos econométricos en HTML y LaTeX.
  * `lmtest`: Diagnósticos de especificación y heterocedasticidad (`bptest`, `coeftest`).
  * `sandwich`: Matriz de covarianza robusta `vcovHC()`.
  * `fixest`: Estimación de modelos lineales con múltiples niveles de efectos fijos e inferencia agrupada (*cluster*) mediante `feols()`.
  * `AER`: Estimación de variables instrumentales (MC2E / LATE) mediante `ivreg()`.
  * `estimatr`: Estimaciones lineales ajustadas con varianzas robustas.
  * `dplyr` / `ggplot2`: Procesamiento de datos e ilustración de tendencias paralelas en diseños de Diferencias en Diferencias (DiD).

---

### **Clase 12 (Parte 1): Web Scraping Ético, Estático y Dinámico**
* **Script:** `12_Clase_12_1_WebScraping.R`
* **Paquetes:**
  * `robotstxt`: Validación de permisos de scraping mediante el parsing de políticas en `robots.txt`.
  * `httr2`: Manejo dinámico de solicitudes HTTP, pausas entre solicitudes (`req_throttle`), tiempos de espera (`req_timeout`) y definición de *User-Agent*.
  * `rvest`: Parseo de código HTML estático y lectura de componentes mediante selectores CSS.
  * `chromote`: Automatización de una sesión de Google Chrome para procesar y renderizar páginas con contenido dinámico (JavaScript / Oracle Analytics).
  * `readxl`: Lectura de archivos de Excel descargados automáticamente durante el flujo de trabajo.
  * `stringr`: Extracción y limpieza de texto y cadenas numéricas (`str_extract`, `str_remove_all`).
  * `dplyr` / `ggplot2`: Limpieza, estructuración final de series macroeconómicas y gráficos comparativos.

---

### **Clase 12 (Parte 2): Consumo de APIs**
* **Script:** `12_Clase_12_2_API.R`
* **Paquetes:**
  * `httr`: Envío de peticiones GET con parámetros estructurados a la API del Banco Mundial.
  * `jsonlite`: Decodificación y conversión de respuestas JSON a data frames.
  * `dplyr` / `ggplot2`: Unificación de los datos consumidos por API con la serie generada por scraping y su respectiva validación gráfica.

---

### **Clase 13: Datos Geoespaciales**
* **Script:** `13_Clase_13.R`
* **Paquetes:**
  * `sf`: Lectura de Shapefiles (`st_read`), gestión de geometrías espaciales, transformación de Sistemas de Referencia de Coordenadas (`st_transform`), uniones espaciales (`st_join`) y cálculo de áreas (`st_area`).
  * `BAMMtools`: Cálculo de puntos de corte bajo el método de cortes naturales de Jenks (`getJenksBreaks`).
  * `leaflet`: Creación de mapas interactivos por capas compuestas (UPZ y accidentes con puntos de calor), con menús interactivos de selección.
  * `ggrepel`: Ubicación de etiquetas sin solapamiento sobre centros geométricos de polígonos.
  * `dplyr` / `ggplot2`: Procesamiento espacial tabular e integración de objetos de mapa estáticos mediante `geom_sf()`.