# 📊 Visualizaciones y Gráficos (`/img`)

Esta carpeta es el repositorio central para todas las imágenes, gráficos y diagramas generados por los scripts de R (particularmente `04_modelos_mco_graficos.R`).

## Requisitos de la Rúbrica (¡Muy Importante!)
Según los criterios de evaluación de la primera entrega, **todos los gráficos guardados aquí deben ser completamente autocontenidos**. Antes de guardar una imagen, verifica que cumpla con:

*   [ ] **Título claro:** Que explique qué se está mostrando (ej. "Evolución de la Tasa de Ocupación Formal (2022-2026)").
*   [ ] **Ejes correctamente rotulados:** Nada de variables como `ing_lab_mensual_deflac`, usa nombres legibles como "Ingreso Laboral Real (Pesos)".
*   [ ] **Unidades explícitas:** Indicar si son porcentajes, miles de pesos, millones de personas, etc.
*   [ ] **Leyendas:** Si hay colores diferenciando sector formal e informal, la leyenda debe ser clara.
*   [ ] **Fuente:** Siempre incluir "Fuente: Elaboración propia con datos de la GEIH (DANE)".

## Formato y Nomenclatura
*   Guardar preferiblemente en formato `.png` con buena resolución (ej. `dpi = 300` en `ggsave()`).
*   Usar nombres descriptivos sin espacios (ej: `densidad_ingresos_2026.png`, **no** `grafico 1 final final.png`).

Estas imágenes serán llamadas directamente desde el documento Markdown en la carpeta `/docs`.