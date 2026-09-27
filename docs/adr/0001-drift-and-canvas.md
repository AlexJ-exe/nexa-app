# ADR 0001: Elección de Drift (SQLite) y Canvas Custom Único

* **Estado:** Aceptado
* **Fecha:** 2025-02-23
* **Contexto SPEC:** v2.2.0 (Secciones 2.1, 7)

## Contexto
El proyecto requiere persistir perfiles de dashboards complejos con relaciones entre widgets, bindings de datos y reglas de automatización con múltiples acciones. Además, requiere un Canvas interactivo donde posicionar widgets de control y monitoreo en modos Grilla y Flotante.

## Decisión
1. **Base de Datos Local:** Se elige **Drift (SQLite type-safe)** en lugar de Hive/Isar.
   * **Justificación:** Hive/Isar presentan incertidumbre de mantenimiento en versiones comunitarias. Drift provee un esquema relacional fuertemente tipado, migraciones seguras y codegen maduro.
2. **Canvas de Dashboard:** Se elige una **capa custom única** (`GestureDetector` + `Stack` + `Positioned`) con algoritmo de snapping a grilla interno.
   * **Justificación:** Se descarta el uso simultáneo de `flutter_staggered_grid_view` y paquetes externos de canvas como `stack_board` para evitar la inconsistencia entre dos motores de layout distintos.

## Consecuencias
* Drift requiere un paso de generación de código (`build_runner` / `drift_dev`).
* El algoritmo de snapping a grilla y reflow responsivo será implementado en código propio, garantizando control total de la serialización al perfil JSON.
