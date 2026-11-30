# =============================================================================

# Trabajo final - Función de mapas por área #

# Angel David Ramirez Torres - 202112704
# Juan Mario Marengo Orozco - 200615120
# Aldemar Figueroa - 202021091

# No se corre solo: lo cargan con source() los scripts 08 (mapas de la
# intensidad) y 10 (mapa del cambio de la informalidad). Prepara el shapefile
# de departamentos del MGN y define mapa_areas(), que pinta cada una de las 32
# áreas sobre el departamento de su capital (AREA coincide con el código DANE
# del departamento). Cundinamarca no tiene área propia (Bogotá es el código 11)
# y queda en gris. San Andrés, que está a 700 km de la costa, va en un
# recuadro arriba a la izquierda.
# Requiere que antes se hayan cargado ggplot2, ggrepel, sf, BAMMtools y here.

#============================ GEOMETRÍAS =====================================#

shape <- st_read(file.path(here(), "data", "raw", "shapefiles", "MGN_DPTO_POLITICO.shp"),
                 quiet = TRUE) |>
  mutate(AREA = as.integer(DPTO_CCDGO)) |>
  select(AREA)

geo_continente <- shape |>
  filter(AREA != 88) |>
  st_transform(3116) |>                                  # MAGNA-SIRGAS / Bogotá (metros)
  st_simplify(dTolerance = 1000, preserveTopology = TRUE)     # aligera los bordes

# Solo la isla de San Andrés (el área es la ciudad); Providencia queda 80 km al
# norte y haría la isla demasiado pequeña en el recuadro. Sin simplificar
sf_use_s2(FALSE)                                         # recorte en grados, sin geometría esférica
geo_isla <- shape |>
  filter(AREA == 88) |>
  st_transform(4326) |>
  st_crop(c(xmin = -81.76, ymin = 12.46, xmax = -81.66, ymax = 12.63)) |>
  st_transform(3116)
sf_use_s2(TRUE)
rm(shape)

# Ubicación del recuadro: esquina superior izquierda del mapa (mar Caribe)
caja <- st_bbox(geo_continente)
ancho_caja <- 0.15 * (caja[["xmax"]] - caja[["xmin"]])
alto_caja  <- 0.24 * (caja[["ymax"]] - caja[["ymin"]])

tema_mapa <- theme_void(base_size = 9) +
  theme(plot.caption = element_text(hjust = 0, color = "grey40", size = 7),
        legend.position = "right",
        legend.title = element_text(size = 8))

#============================== FUNCIÓN ======================================#

# Mapa coroplético con el valor de cada área.
#   datos:   una fila por área, con AREA, area (nombre) y la variable
#   cortes:  límites de las clases; si es NULL, cortes naturales de Jenks
#   paleta:  paleta de ColorBrewer; invertir = TRUE la usa al revés
mapa_areas <- function(datos, variable, titulo_leyenda, formato, nota, fuente,
                       cortes = NULL, paleta = "YlOrRd", invertir = FALSE) {
  valores <- datos[[variable]]
  if (is.null(cortes)) cortes <- unique(getJenksBreaks(valores, k = 6))   # hasta 5 clases
  etiquetas_clase <- paste(formato(head(cortes, -1)), "a", formato(cortes[-1]))
  escala <- function(guia) {
    scale_fill_brewer(palette = paleta, direction = if (invertir) -1 else 1,
                      drop = FALSE, guide = guia)
  }

  clasificar <- function(geometria) {
    geometria |>
      left_join(datos, by = "AREA") |>
      mutate(clase = cut(.data[[variable]], breaks = cortes, labels = etiquetas_clase,
                         include.lowest = TRUE),
             etiqueta = if_else(is.na(.data[[variable]]), NA_character_,
                                paste0(area, "\n", formato(.data[[variable]]))))
  }
  continente <- clasificar(geo_continente)
  isla       <- clasificar(geo_isla)

  # Recuadro de San Andrés con la misma escala de colores
  recuadro <- ggplot(isla) +
    geom_sf(aes(fill = clase), color = "grey30", linewidth = 0.2) +
    escala("none") +
    labs(title = isla$etiqueta) +
    theme_void(base_size = 6) +
    theme(plot.title = element_text(hjust = 0.5, size = 5.5, lineheight = 0.85),
          plot.background = element_rect(fill = "white", color = "grey50", linewidth = 0.3),
          plot.margin = margin(2, 2, 2, 2))

  ggplot(continente) +
    geom_sf(fill = "grey85", color = "white", linewidth = 0.2) +        # base: Cundinamarca en gris
    geom_sf(data = filter(continente, !is.na(clase)), aes(fill = clase), show.legend = TRUE,
            color = "white", linewidth = 0.2) +
    geom_text_repel(aes(geometry = geometry, label = etiqueta), stat = "sf_coordinates",
                    size = 1.9, lineheight = 0.85, min.segment.length = 0,
                    segment.size = 0.2, segment.color = "grey40", max.overlaps = Inf,
                    seed = 2026, na.rm = TRUE) +
    annotation_custom(ggplotGrob(recuadro),
                      xmin = caja[["xmin"]], xmax = caja[["xmin"]] + ancho_caja,
                      ymin = caja[["ymax"]] - alto_caja, ymax = caja[["ymax"]]) +
    escala("legend") +
    labs(fill = titulo_leyenda,
         caption = paste0(fuente, "\n", nota)) +
    tema_mapa
}

#===============================================================================
