# =============================================================================

# Trabajo final - Shiny App #

# Alejandra Zakzuk
# David Grijalba
# Angel Ramírez
# Aldemar Figueroa
# Juan Marengo

# Aplicación que resume la historia, los resultados y las pruebas del trabajo.
# Lee solo las tablas y figuras que guardan los scripts 06 a 10 en outputs/,
# así que se puede abrir sin volver a correr los modelos. Es la misma app de la
# sección 8 de entregables/replicacion.R: si cambia aquí, hay que llevar el
# cambio allá. Tiene cinco pestañas:
#   1. La historia: el alza, la informalidad mes a mes y el resultado principal
#   2. Por ciudad: intensidad, informalidad y cambio de cada una de las 32 áreas
#   3. Resultado: efecto relativo del alza en las tres medidas (tabla 2)
#   4. ¿Es creíble?: tendencias, estudio de eventos, placebos y robustez
#   5. Datos y método: flujo de los datos y modelo
# Se abre en el navegador; para cerrarla, se detiene la ejecución en RStudio
# (botón Stop o Esc).

# Preparación

library(here)           # Rutas relativas a la raíz del repositorio
library(dplyr)          # Manejo de bases
library(tidyr)          # Tabla de resultados en formato ancho
library(ggplot2)        # Gráficos
library(shiny)          # Aplicación web
library(shinydashboard) # Diseño de tablero (menú lateral y cajas)
library(plotly)         # Gráficos interactivos (ggplotly)
library(DT)             # Tablas interactivas

# Abrir la app al correr el script (solo en una sesión interactiva, como RStudio)
abrir_app <- TRUE

carpeta_app <- here("outputs")   # donde los scripts 06 a 10 guardan tablas y figuras

# --- 1. Datos de la app ------------------------------------------------------

leer_app <- function(nombre) {
  archivo <- file.path(carpeta_app, "tablas", nombre)
  if (!file.exists(archivo)) {
    stop("Falta ", nombre, " en outputs/tablas/. Corra primero los scripts 06 a 10.")
  }
  read.csv(archivo, encoding = "UTF-8")
}

app_alza    <- leer_app("alza_minimo_nominal_real.csv")
app_desc    <- leer_app("07_descriptivas_nacional_32_areas.csv")
app_serie   <- leer_app("07_serie_informalidad_mensual.csv") |> mutate(fecha = as.Date(fecha))
app_panel   <- leer_app("09_panel_area_mes.csv") |> mutate(fecha = as.Date(fecha))
app_pob     <- leer_app("09_poblacion_por_area_2025.csv")
app_flujo   <- leer_app("09_flujo_datos.csv")
app_cambio  <- leer_app("10_cambio_por_area.csv")
app_res     <- leer_app("10_resultados_principales.csv") |> mutate(controles = as.logical(controles))
app_eventos <- leer_app("10_estudio_eventos.csv")
app_rob     <- leer_app("10_robustez.csv") |> mutate(controles = as.logical(controles))

# Formato con coma decimal y punto de miles, como el documento
fmt <- function(x, d = 1) {
  x <- as.numeric(x)
  ifelse(is.na(x), "n. d.", formatC(x, format = "f", digits = d, decimal.mark = ",", big.mark = "."))
}
fmt_ic <- function(e, li, ls, d = 2) paste0(fmt(e, d), " [", fmt(li, d), "; ", fmt(ls, d), "]")

# Cifra de la tabla descriptiva (ámbito, indicador y año)
desc <- function(ambito, indicador, anio) {
  app_desc[app_desc$ambito == ambito & app_desc$indicador == indicador, paste0("ene_ago_", anio)]
}

# Las 32 áreas con su intensidad, informalidad y cambio en una sola tabla
app_areas <- app_cambio |>
  left_join(select(app_pob, AREA, poblacion_2025, informalidad_2025, encuestados_2025), by = "AREA") |>
  arrange(area)

# Informalidad mensual del conjunto de las 32 áreas (totales ponderados)
app_total_32 <- app_panel |>
  group_by(fecha) |>
  summarise(tasa_informalidad = 100 * sum(informales) / sum(informales + formales), .groups = "drop")

# Escala de los logaritmos: el documento los reporta multiplicados por 100
app_res <- app_res |>
  mutate(factor   = if_else(medida == "2. Logaritmos", 100, 1),
         efecto_e = efecto * factor, ic_inf_e = ic_inferior * factor, ic_sup_e = ic_superior * factor,
         nombre   = if_else(medida == "2. Logaritmos", paste(etiqueta, "× 100"), etiqueta))

principal <- function(con_controles) {
  filter(app_res, resultado == "tasa_informalidad", controles == con_controles)
}

tema_app <- theme_minimal(base_size = 12) +
  theme(legend.position = "bottom", panel.grid.minor = element_blank())

# Línea del alza (enero de 2026). Va como número (días desde 1970) porque así
# guarda ggplotly las fechas del eje
linea_alza <- geom_vline(xintercept = as.numeric(as.Date("2026-01-01")), linetype = "dashed",
                         color = "grey40")
# Meses en español sin depender del idioma del computador
meses_cortos <- c("ene", "feb", "mar", "abr", "may", "jun", "jul", "ago", "sep", "oct", "nov", "dic")
eje_fechas <- scale_x_date(
  breaks = seq(as.Date("2023-01-01"), as.Date("2026-07-01"), by = "6 months"),
  labels = function(x) paste(meses_cortos[as.integer(format(x, "%m"))], format(x, "%Y")))

# Tablas interactivas en español
opciones_dt <- function(...) {
  list(..., scrollX = TRUE,
       language = list(search = "Buscar:", lengthMenu = "Mostrar _MENU_ filas",
                       info = "Filas _START_ a _END_ de _TOTAL_", zeroRecords = "Sin resultados",
                       paginate = list(previous = "Anterior", `next` = "Siguiente")))
}

# Figuras que los scripts 08 y 10 guardan como PNG (los mapas necesitan el
# shapefile, así que la app los muestra como imagen)
mapas <- c("Fracción afectada (2025)"        = "08_mapa_fraccion_afectada.png",
           "Índice de Kaitz (2025)"          = "08_mapa_kaitz.png",
           "Cambio de la informalidad (pp)"  = "10_mapa_cambio_informalidad.png")

# --- 2. Interfaz ---------------------------------------------------------------

ui_app <- dashboardPage(
  skin = "black",
  dashboardHeader(title = "Mínimo 2026 · G8", titleWidth = 260),
  dashboardSidebar(
    width = 260,
    sidebarMenu(
      menuItem("1. La historia",     tabName = "historia",  icon = icon("book-open")),
      menuItem("2. Por ciudad",      tabName = "ciudad",    icon = icon("city")),
      menuItem("3. Resultado",       tabName = "resultado", icon = icon("chart-bar")),
      menuItem("4. ¿Es creíble?",    tabName = "creible",   icon = icon("check-double")),
      menuItem("5. Datos y método",  tabName = "metodo",    icon = icon("database"))
    ),
    tags$p(style = "padding: 15px; color: #b8c7ce; font-size: 12px;",
           "Grupo 8: Alejandra Zakzuk, David Grijalba, Angel Ramírez, Aldemar Figueroa y Juan Marengo.",
           tags$br(), tags$br(),
           "Datos: GEIH (DANE), enero de 2023 a agosto de 2026.")
  ),
  dashboardBody(
    tabItems(

      # 1. La historia
      tabItem(tabName = "historia",
        fluidRow(
          box(width = 12, status = "primary",
              tags$h3("¿Las ciudades donde el mínimo pesaba más se volvieron más informales tras el alza de 23 %?"),
              tags$p("El mínimo pasó de $1.423.500 a $1.750.905 en 2026. Si el alza empujó trabajadores a la ",
                     "informalidad, el efecto debería ser mayor donde más ocupados ganaban entre el mínimo viejo ",
                     "y el nuevo. Comparamos las 32 ciudades y áreas metropolitanas de la GEIH antes y después del alza."))
        ),
        fluidRow(
          valueBoxOutput("vb_alza", width = 3),
          valueBoxOutput("vb_informalidad", width = 3),
          valueBoxOutput("vb_2m", width = 3),
          valueBoxOutput("vb_efecto", width = 3)
        ),
        fluidRow(
          box(width = 9, title = "Tasa de informalidad mensual, enero de 2023 a agosto de 2026",
              plotlyOutput("g_serie", height = "380px")),
          box(width = 3, title = "Opciones",
              radioButtons("ambito", "Ámbito:", choices = c("32 áreas", "Nacional", "Ambos"),
                           selected = "32 áreas"),
              tags$p(style = "font-size: 12px; color: grey;",
                     "El total nacional incluye las cabeceras pequeñas y la zona rural, por eso su ",
                     "informalidad es más alta. La línea punteada marca enero de 2026."))
        ),
        fluidRow(
          box(width = 12, status = "success", title = "La respuesta corta",
              uiOutput("texto_respuesta"))
        )
      ),

      # 2. Por ciudad
      tabItem(tabName = "ciudad",
        fluidRow(
          box(width = 4,
              selectInput("area", "Escoja un área:", choices = app_areas$area, selected = "Bogotá"),
              tags$p(style = "font-size: 12px; color: grey;",
                     "Fracción afectada: porcentaje de ocupados que en 2025 ganaba entre el mínimo viejo y ",
                     "el nuevo, a quienes el alza obliga a subir el pago.")),
          valueBoxOutput("vb_fa", width = 2),
          valueBoxOutput("vb_kaitz", width = 2),
          valueBoxOutput("vb_inf25", width = 2),
          valueBoxOutput("vb_cambio", width = 2)
        ),
        fluidRow(
          box(width = 6, title = "Informalidad mensual del área frente al total de las 32 áreas",
              plotlyOutput("g_area", height = "350px")),
          box(width = 6, title = "Cambio de la informalidad frente a la fracción afectada (cada punto, un área)",
              plotlyOutput("g_dispersion", height = "350px"))
        ),
        fluidRow(
          box(width = 5, title = "Mapa",
              selectInput("mapa", NULL, choices = names(mapas)),
              uiOutput("img_mapa")),
          box(width = 7, title = "Las 32 áreas", DTOutput("tabla_areas"))
        )
      ),

      # 3. Resultado
      tabItem(tabName = "resultado",
        fluidRow(
          box(width = 12, status = "primary",
              tags$p("Diferencias en diferencias con intensidad continua: cuánto más cambió cada resultado en un ",
                     "área del percentil 75 de fracción afectada que en una del percentil 25, con efectos fijos ",
                     "de área y de año-mes, ponderado por los ocupados de 2025 y errores agrupados por área."),
              radioButtons("controles_res", NULL, inline = TRUE,
                           choices = c("Sin controles" = "FALSE", "Con controles de 2025" = "TRUE")))
        ),
        fluidRow(
          box(width = 7, title = "Efecto relativo del alza (intervalos de 95 %)",
              plotlyOutput("g_coef", height = "420px")),
          box(width = 5, title = "Cómo leerlo", uiOutput("texto_resultado"))
        ),
        fluidRow(
          box(width = 12, title = "Tabla 2 del documento", DTOutput("tabla_resultados"))
        )
      ),

      # 4. ¿Es creíble?
      tabItem(tabName = "creible",
        fluidRow(
          box(width = 6, title = "Antes del alza, ¿las áreas iban por el mismo camino?",
              plotlyOutput("g_tendencias", height = "340px"),
              tags$p(style = "font-size: 12px; color: grey;",
                     "Áreas por encima y por debajo de la mediana de la fracción afectada (16 y 16).")),
          box(width = 6, title = "Estudio de eventos",
              radioButtons("frecuencia", NULL, inline = TRUE, choices = c("Trimestre", "Mes")),
              plotlyOutput("g_eventos", height = "300px"),
              tags$p(style = "font-size: 12px; color: grey;",
                     "Referencia: cuarto trimestre de 2025 o noviembre de 2025. Sin controles."))
        ),
        fluidRow(
          box(width = 12, title = "Robustez y placebos: efecto sobre la tasa de informalidad (pp)",
              radioButtons("controles_rob", NULL, inline = TRUE,
                           choices = c("Sin controles" = "FALSE", "Con controles de 2025" = "TRUE")),
              plotlyOutput("g_robustez", height = "420px"),
              tags$p(style = "font-size: 12px; color: grey;",
                     "Los placebos ubican el alza en enero de 2024 o de 2025: si el método funciona, deberían dar ",
                     "cerca de cero. Un efecto parecido en el placebo indica una tendencia previa, no el alza."))
        )
      ),

      # 5. Datos y método
      tabItem(tabName = "metodo",
        fluidRow(
          box(width = 6, title = "De personas a áreas", tableOutput("tabla_flujo"),
              tags$p("Cada persona trae un factor de expansión (FEX_C18). Las tasas de cada área y mes son ",
                     "totales poblacionales ponderados. La informalidad sigue la definición oficial del DANE ",
                     "(CIET 17 de la OIT) y reproduce sus cifras con diferencias de hasta 0,1 puntos.")),
          box(width = 6, title = "Modelo",
              tags$p(style = "font-size: 16px; text-align: center; font-family: serif;",
                     "Y", tags$sub("ct"), " = α", tags$sub("c"), " + γ", tags$sub("t"), " + β (FA",
                     tags$sub("c"), " × Post", tags$sub("t"), ") + (Z", tags$sub("c,2025"), " × Post",
                     tags$sub("t"), ")′δ + ε", tags$sub("ct")),
              tags$ul(
                tags$li("FA: fracción afectada de 2025 (ocupados entre $1.423.500 y $1.750.905)."),
                tags$li("Post: 1 desde enero de 2026."),
                tags$li("Z: educación, edad media y proporción de hombres de la PET, e informalidad de 2025."),
                tags$li("Efectos fijos de área y de año-mes; errores agrupados por área y wild cluster bootstrap."),
                tags$li("Código: replicacion.R, secciones 1 a 7.")))
        )
      )
    )
  )
)

# --- 3. Servidor ---------------------------------------------------------------

server_app <- function(input, output, session) {

  # 1. La historia
  output$vb_alza <- renderValueBox({
    fila <- app_alza[app_alza$anio == "2026", ]
    valueBox(paste0(fmt(fila$alza_nominal_pct), " %"),
             paste0("Alza del mínimo en 2026 (", fmt(fila$alza_real_pct), " % real)"),
             icon = icon("arrow-up"), color = "yellow")
  })
  output$vb_informalidad <- renderValueBox({
    valueBox(paste0(fmt(desc("32 áreas", "tasa_informalidad", 2025)), " → ",
                    fmt(desc("32 áreas", "tasa_informalidad", 2026)), " %"),
             "Informalidad de las 32 áreas, enero-agosto 2025 → 2026", icon = icon("briefcase"),
             color = "orange")
  })
  output$vb_2m <- renderValueBox({
    valueBox(paste0(fmt(desc("32 áreas", "pct_exactamente_2_millones", 2025)), " → ",
                    fmt(desc("32 áreas", "pct_exactamente_2_millones", 2026)), " %"),
             "Ocupados que reportan $2.000.000 (mínimo + auxilio)", icon = icon("money-bill"),
             color = "green")
  })
  output$vb_efecto <- renderValueBox({
    p <- principal(FALSE)
    valueBox(paste0(fmt(p$efecto, 1), " pp"),
             paste0("Efecto relativo sobre la informalidad, IC 95 % [", fmt(p$ic_inferior, 1), "; ",
                    fmt(p$ic_superior, 1), "]"),
             icon = icon("balance-scale"), color = "blue")
  })

  output$g_serie <- renderPlotly({
    datos <- if (input$ambito == "Ambos") app_serie else filter(app_serie, ambito == input$ambito)
    g <- ggplot(datos, aes(fecha, tasa_informalidad, color = ambito,
                           text = paste0(format(fecha, "%m/%Y"), ": ", fmt(tasa_informalidad), " %"))) +
      linea_alza +
      geom_line(aes(group = ambito), linewidth = 0.8) +
      geom_point(size = 1) +
      scale_color_manual(values = c("Nacional" = "#ff7f0e", "32 áreas" = "#1f77b4")) +
      eje_fechas +
      labs(x = NULL, y = "Informales (% de los ocupados)", color = NULL) +
      tema_app
    ggplotly(g, tooltip = "text")
  })

  output$texto_respuesta <- renderUI({
    p0 <- principal(FALSE)
    tags$p(paste0(
      "No. Entre un área del percentil 75 de fracción afectada y una del percentil 25, la informalidad ",
      "cambió ", fmt(p0$efecto, 2), " puntos (IC 95 % de ", fmt(p0$ic_inferior, 2), " a ",
      fmt(p0$ic_superior, 2), "), así que los datos descartan aumentos mayores a ",
      fmt(p0$ic_superior, 2), " puntos. Ninguna prueba de robustez muestra un aumento significativo. ",
      "Son los primeros ocho meses de 2026: el ejercicio debe repetirse con el resto del año."))
  })

  # 2. Por ciudad
  area_sel <- reactive(filter(app_areas, area == input$area))

  output$vb_fa <- renderValueBox(
    valueBox(paste0(fmt(area_sel()$fraccion_afectada), " %"), "Fracción afectada", color = "red"))
  output$vb_kaitz <- renderValueBox(
    valueBox(fmt(area_sel()$kaitz, 2), "Índice de Kaitz", color = "purple"))
  output$vb_inf25 <- renderValueBox(
    valueBox(paste0(fmt(area_sel()$inf_2025), " %"), "Informalidad ene-ago 2025", color = "orange"))
  output$vb_cambio <- renderValueBox({
    cambio <- area_sel()$cambio_informalidad
    valueBox(paste0(if (cambio > 0) "+" else "", fmt(cambio), " pp"), "Cambio a ene-ago 2026",
             color = if (cambio > 0) "red" else "blue")
  })

  output$g_area <- renderPlotly({
    datos <- bind_rows(
      app_panel |> filter(AREA == area_sel()$AREA) |>
        transmute(fecha, tasa_informalidad, serie = input$area),
      app_total_32 |> mutate(serie = "Total de las 32 áreas"))
    g <- ggplot(datos, aes(fecha, tasa_informalidad, color = serie,
                           text = paste0(serie, ", ", format(fecha, "%m/%Y"), ": ",
                                         fmt(tasa_informalidad), " %"))) +
      linea_alza +
      geom_line(aes(group = serie), linewidth = 0.7) +
      geom_point(size = 0.8) +
      scale_color_manual(values = setNames(c("#d62728", "grey50"),
                                           c(input$area, "Total de las 32 áreas"))) +
      eje_fechas +
      labs(x = NULL, y = "Informales (% de los ocupados)", color = NULL) +
      tema_app
    ggplotly(g, tooltip = "text") |>
      layout(legend = list(orientation = "h", y = -0.15))
  })

  output$g_dispersion <- renderPlotly({
    datos <- mutate(app_areas, elegida = area == input$area)
    g <- ggplot(datos, aes(fraccion_afectada, cambio_informalidad)) +
      geom_hline(yintercept = 0, color = "grey60") +
      geom_smooth(aes(weight = ocupados_2025), method = "lm", formula = y ~ x, se = FALSE,
                  color = "grey40", linewidth = 0.6) +
      geom_point(aes(size = ocupados_2025, color = elegida,
                     text = paste0(area, "<br>Fracción afectada: ", fmt(fraccion_afectada), " %",
                                   "<br>Cambio: ", fmt(cambio_informalidad), " pp")),
                 alpha = 0.8) +
      scale_color_manual(values = c("FALSE" = "#1f77b4", "TRUE" = "#d62728"), guide = "none") +
      scale_size_area(max_size = 10, guide = "none") +
      labs(x = "Fracción afectada en 2025 (%)", y = "Cambio de la informalidad (pp)") +
      tema_app
    ggplotly(g, tooltip = "text") |> layout(showlegend = FALSE)
  })

  # Los mapas son los PNG de los scripts 08 y 10, que necesitan el shapefile
  output$mapa_png <- renderImage({
    list(src = file.path(carpeta_app, "figuras", mapas[[input$mapa]]), width = "100%",
         alt = paste("Mapa:", input$mapa))
  }, deleteFile = FALSE)
  output$img_mapa <- renderUI({
    if (file.exists(file.path(carpeta_app, "figuras", mapas[[input$mapa]]))) {
      imageOutput("mapa_png", height = "auto")
    } else {
      tags$p(style = "color: grey;", "El mapa aparece cuando los scripts 08 y 10 encuentran el shapefile ",
             "del MGN en data/raw/shapefiles/.")
    }
  })

  output$tabla_areas <- renderDT({
    datatable(
      app_areas |>
        transmute(`Área` = area,
                  `Población (miles)` = round(poblacion_2025 / 1000),
                  `Fracción afectada (%)` = round(fraccion_afectada, 1),
                  `Kaitz` = round(kaitz, 2),
                  `Informalidad 2025 (%)` = round(inf_2025, 1),
                  `Informalidad 2026 (%)` = round(inf_2026, 1),
                  `Cambio (pp)` = round(cambio_informalidad, 1)),
      rownames = FALSE, class = "compact stripe", options = opciones_dt(pageLength = 8)) |>
      formatRound(c("Fracción afectada (%)", "Informalidad 2025 (%)", "Informalidad 2026 (%)", "Cambio (pp)"),
                  digits = 1, dec.mark = ",", mark = ".") |>
      formatRound("Kaitz", digits = 2, dec.mark = ",") |>
      formatRound("Población (miles)", digits = 0, mark = ".")
  })

  # 3. Resultado
  res_sel <- reactive(filter(app_res, controles == as.logical(input$controles_res)))

  output$g_coef <- renderPlotly({
    datos <- res_sel() |> mutate(nombre = factor(nombre, levels = rev(unique(app_res$nombre))))
    g <- ggplot(datos, aes(efecto_e, nombre,
                           text = paste0(nombre, ": ", fmt_ic(efecto_e, ic_inf_e, ic_sup_e),
                                         "<br>p wild bootstrap: ", fmt(p_wild, 2)))) +
      geom_vline(xintercept = 0, color = "grey50") +
      geom_errorbar(aes(xmin = ic_inf_e, xmax = ic_sup_e), width = 0.2, color = "#1f77b4",
                    orientation = "y") +
      geom_point(size = 2.5, color = "#1f77b4") +
      facet_wrap(~medida, ncol = 1, scales = "free") +
      labs(x = "Efecto de un rango intercuartil más de fracción afectada", y = NULL) +
      tema_app
    ggplotly(g, tooltip = "text") |> layout(margin = list(l = 200))
  })

  output$texto_resultado <- renderUI({
    con <- as.logical(input$controles_res)
    p <- principal(con)
    tags$div(
      tags$p(tags$b("Tasa de informalidad: "), fmt_ic(p$efecto, p$ic_inferior, p$ic_superior),
             " puntos, p = ", fmt(p$p_cluster, 2), " con errores agrupados y ", fmt(p$p_wild, 2),
             " con wild bootstrap."),
      tags$p("Efecto mínimo detectable: ", fmt(p$efecto_minimo, 1),
             " puntos (80 % de poder, 5 % de significancia)."),
      if (con) {
        tags$p("Con controles el efecto es negativo, pero el placebo de 2025 da casi lo mismo ",
               "(pestaña 4): refleja un patrón que ya existía, no el alza.")
      } else {
        tags$p("Sin controles el efecto es casi cero y el intervalo incluye el cero: las áreas más ",
               "expuestas no se volvieron relativamente más informales.")
      },
      tags$p("Descomposición: si el alza moviera empleo de formal a informal, subiría el empleo informal y ",
             "bajaría el formal; si lo destruyera, caería la ocupación. Ninguno de los dos patrones aparece."))
  })

  output$tabla_resultados <- renderDT({
    tabla <- app_res |>
      mutate(estimacion = fmt_ic(efecto_e, ic_inf_e, ic_sup_e), p = fmt(p_wild, 2),
             columna = if_else(controles, "con", "sin")) |>
      select(nombre, columna, estimacion, p) |>
      pivot_wider(names_from = columna, values_from = c(estimacion, p)) |>
      transmute(Resultado = nombre,
                `Sin controles` = estimacion_sin, `p (sin)` = p_sin,
                `Con controles` = estimacion_con, `p (con)` = p_con)
    datatable(tabla, rownames = FALSE, class = "compact stripe",
              options = opciones_dt(dom = "t", pageLength = 10, ordering = FALSE),
              caption = "Intervalos de 95 % con errores agrupados por área; p-valores del wild cluster bootstrap.")
  })

  # 4. ¿Es creíble?
  output$g_tendencias <- renderPlotly({
    mediana_fa <- median(app_areas$fraccion_afectada)
    datos <- app_panel |>
      left_join(select(app_areas, AREA, fraccion_afectada), by = "AREA") |>
      mutate(grupo = if_else(fraccion_afectada > mediana_fa, "Fracción afectada alta",
                             "Fracción afectada baja")) |>
      group_by(grupo, fecha) |>
      summarise(tasa = 100 * sum(informales) / sum(informales + formales), .groups = "drop")
    g <- ggplot(datos, aes(fecha, tasa, color = grupo,
                           text = paste0(grupo, ", ", format(fecha, "%m/%Y"), ": ", fmt(tasa), " %"))) +
      linea_alza +
      geom_line(aes(group = grupo), linewidth = 0.7) +
      scale_color_manual(values = c("Fracción afectada alta" = "#d62728",
                                    "Fracción afectada baja" = "#1f77b4")) +
      eje_fechas +
      labs(x = NULL, y = "Tasa de informalidad (%)", color = NULL) +
      tema_app
    ggplotly(g, tooltip = "text") |> layout(legend = list(orientation = "h", y = -0.15))
  })

  output$g_eventos <- renderPlotly({
    datos <- filter(app_eventos, frecuencia == input$frecuencia) |>
      mutate(momento = if_else(substr(periodo, 1, 4) == "2026", "Después del alza", "Antes del alza"),
             periodo = factor(periodo, levels = sort(unique(periodo))))
    g <- ggplot(datos, aes(periodo, efecto, color = momento,
                           text = paste0(periodo, ": ", fmt_ic(efecto, ic_inferior, ic_superior)))) +
      geom_hline(yintercept = 0, color = "grey50") +
      geom_errorbar(aes(ymin = ic_inferior, ymax = ic_superior), width = 0.2) +
      geom_point(size = 1.8) +
      scale_color_manual(values = c("Antes del alza" = "#1f77b4", "Después del alza" = "#d62728")) +
      labs(x = NULL, y = "Puntos de informalidad", color = NULL) +
      tema_app +
      theme(axis.text.x = element_text(angle = 90, size = 8))
    ggplotly(g, tooltip = "text") |> layout(legend = list(orientation = "h", y = -0.35))
  })

  output$g_robustez <- renderPlotly({
    datos <- app_rob |>
      filter(controles == as.logical(input$controles_rob)) |>
      mutate(tipo = case_when(grepl("con la media|trimestral", especificacion) ~ "Alternativa descartada",
                              grepl("Placebo", especificacion) ~ "Placebo",
                              especificacion == "Principal" ~ "Principal",
                              TRUE ~ "Robustez"),
             especificacion = factor(especificacion, levels = rev(unique(app_rob$especificacion))))
    g <- ggplot(datos, aes(efecto, especificacion, color = tipo,
                           text = paste0(especificacion, ": ", fmt_ic(efecto, ic_inferior, ic_superior),
                                         "<br>p (errores agrupados): ", fmt(p_cluster, 2),
                                         "<br>Observaciones: ", fmt(observaciones, 0)))) +
      geom_vline(xintercept = 0, color = "grey50") +
      geom_errorbar(aes(xmin = ic_inferior, xmax = ic_superior), width = 0.2, orientation = "y") +
      geom_point(size = 2.2) +
      scale_color_manual(values = c("Principal" = "#d62728", "Placebo" = "#ff7f0e",
                                    "Robustez" = "#1f77b4", "Alternativa descartada" = "grey60")) +
      labs(x = "Efecto sobre la tasa de informalidad (pp, rango intercuartil de la intensidad)",
           y = NULL, color = NULL) +
      tema_app
    ggplotly(g, tooltip = "text") |> layout(legend = list(orientation = "h", y = -0.2))
  })

  # 5. Datos y método
  output$tabla_flujo <- renderTable(
    app_flujo |> transmute(Paso = paso, Registros = fmt(filas, 0)),
    striped = TRUE)
}

# --- 4. Abrir la app -----------------------------------------------------------

app <- shinyApp(ui = ui_app, server = server_app)
if (abrir_app && interactive()) runApp(app, launch.browser = TRUE)
