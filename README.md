# xtoxicojr powder project

Sandbox 3D de físicas de partículas (vóxeles) inspirado en **The Powder Toy**, hecho con **Godot 4**.

## Qué incluye esta primera versión (v0.1)

- **Pecera 3D de `32 × 32 × 32` vóxeles** renderizada en un solo *draw call* con `MultiMeshInstance3D`.
- **6 elementos interactivos + borrador:**
  - `[1]` **Arena**: cae por gravedad, forma montañitas 3D y se hunde en el agua.
  - `[2]` **Piedra**: bloque sólido estático para construir paredes, embudos y castillos.
  - `[3]` **Agua**: cae y fluye lateralmente rellenando huecos; apaga el fuego convirtiéndolo en vapor/humo.
  - `[4]` **Madera**: bloque sólido inflamable.
  - `[5]` **Fuego**: arde, sube ligeramente, enciende la madera y al apagarse genera humo.
  - `[6]` **Humo**: gas ligero que sube y se disipa poco a poco.
  - `[0]` **Borrar**: elimina vóxeles.
- **Dos modos de pincel (`M`):**
  - **Superficie:** pinta directamente sobre el suelo o encima de otros bloques.
  - **Grifo aéreo:** elige una altura (`Q` / `E`) y suelta arena, agua o fuego desde el aire.

## Controles

| Acción | Control |
| --- | --- |
| Pintar / Borrar | Clic izquierdo |
| Girar cámara | Arrastrar clic derecho (o rueda) / `WASD` / Flechas |
| Zoom | Rueda del ratón |
| Resetear cámara | `R` |
| Elegir elemento | Teclas `1`–`6` y `0` (o clic en el menú) |
| Tamaño de pincel | `[` / `]` o barra deslizante |
| Cambiar modo Superficie / Grifo | `M` |
| Altura del grifo aéreo | `Q` / `E` |
| Pausar / Reanudar simulación | `Espacio` |
| Limpiar pecera | `C` |

## Cómo ejecutarlo

1. Descarga **Godot 4** (4.3 o superior, versión estándar) desde [godotengine.org/download](https://godotengine.org/download).
2. Abre Godot, haz clic en **Importar** y selecciona el archivo `project.godot` de este repositorio.
3. Pulsa **F5** (o el botón ▶) para jugar.

## Cómo añadir nuevos elementos (¡para experimentar juntos!)

1. Abre `scripts/elements.gd` y añade una nueva constante (por ejemplo `const LAVA: int = 7`), sus datos en `DATA` y añádela a `PALETTE_ORDER`.
2. Abre `scripts/voxel_world.gd` y añade su regla en `_simulate_step()` (por ejemplo: que la lava fluya como el agua, queme la madera y al tocar agua se convierta en piedra).

## Próximas ideas (Hoja de ruta)

- [ ] **Lava** (lava + agua = piedra, quema madera) y **Pólvora / TNT** con explosiones.
- [ ] **Plantas / Semillas** que crecen al tocar agua.
- [ ] **Hielo** que se derrite cerca del fuego/lava.
- [ ] Guardar y cargar creaciones.
- [ ] Exportación Web (HTML5) para jugar desde cualquier navegador en casa.
