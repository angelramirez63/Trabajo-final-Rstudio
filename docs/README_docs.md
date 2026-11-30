# Documentación y entregas (`/docs`)

## Archivos

| Archivo | Contenido |
| --- | --- |
| `Primera_entrega.md` / `.pdf` | Primera entrega: pregunta, motivación, datos, plan de manejo y análisis preliminar. Ya se presentó: no se modifica (las cifras actualizadas están en la presentación v3 y en la guía) |
| `enunciado_trabajo_final.md` | Enunciado del trabajo final y rúbrica del documento |
| `rubrica_presentaciones.md` | Rúbrica de las presentaciones |
| `G8_salario_minimo_2026_v3.pptx` | Presentación del grupo (versión vigente, enviada). La `v2` se conserva como versión anterior |
| `Guion_G8_salario_minimo_2026_v2.docx` | Guion de la presentación (versión vigente). `Guion_G8_salario_minimo_2026.docx` es la versión anterior |
| `Guia_base_de_datos_y_metodologia.md` | Guía técnica de la base, las variables, los scripts y la metodología propuesta |
| `codigo_informalidad_stata.xlsx` | Código oficial del DANE para la informalidad (insumo del script 02) |
| `notas_primera_entrega.xlsx` | Retroalimentación del equipo pedagógico a la primera entrega |
| `Registro_de_cambios.md` | Cambios hechos a la documentación y su motivo |
| `lista_de_paquetes_en_clase_r.md` | Paquetes de R vistos en clase, por clase y uso. La entrega final se construye con ellos (ver `Plan_entrega_final.md`, sección 4.1) |
| `Entrega_final.qmd` | Documento final en Quarto (esqueleto). Las marcas `[Pendiente · código]` indican qué falta y a qué comentario responde. Se renderiza con `quarto render docs/Entrega_final.qmd --to pdf` (clase `article`; también sale en Word o HTML); las salidas no se versionan |
| `Plan_entrega_final.md` | Plan del documento final y matriz de respuesta a los comentarios de la presentación y de la primera entrega |

## Entregables del trabajo final

1. **Presentación (15 %)**: 15 minutos de exposición (la rúbrica de presentaciones fija 15; el enunciado general menciona 20), más 10 de retroalimentación (4 del grupo co-evaluador y 3 de cada profesor). Debe incluir pregunta problema, motivación, diapositiva de resumen al inicio, datos y fuentes, estadísticas descriptivas, análisis y metodología. Se envía 24 horas antes al equipo pedagógico y al grupo co-evaluador.
2. **Documento (15 %)**: máximo **5 páginas** sin contar el anexo (gráficos y tablas), entregado en la semana 16. Secciones: introducción, datos, metodología, resultados y análisis, referencias.
3. **Script replicable y comentado** (carpeta `/scripts`).
4. **Shiny App** que resuma resultados, análisis e historia.

La nota combina siete criterios (ver el enunciado). La incorporación de la retroalimentación de la plenaria y del equipo pedagógico pesa 15 %, así que conviene dejar visible cómo se respondió a cada comentario.

## Reglas de redacción

- Contar una historia con los datos, no listar estadísticas sueltas.
- Figuras y tablas autocontenidas (ver `outputs/README_outputs.md`).
- Para insertar figuras, usar la ruta relativa a `outputs/figuras/`, por ejemplo `![Título](../outputs/figuras/04_tasa_informalidad.png)`.
- Exportar a PDF (Pandoc, VS Code o R Markdown) una vez revisado por todo el equipo.
