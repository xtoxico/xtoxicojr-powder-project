# xtoxicojr powder project

Sandbox 3D de físicas de partículas (vóxeles) inspirado en **The Powder Toy**, hecho con **Godot 4**.

## Qué incluye esta versión (v0.2)

- **Pecera 3D de `32 × 32 × 32` vóxeles** renderizada en un solo *draw call* con `MultiMeshInstance3D`.
- **10 elementos interactivos + borrador:**
  - `[1]` **Arena**: cae por gravedad, forma montañitas 3D y se hunde en agua o lava.
  - `[2]` **Piedra**: bloque sólido estático para construir paredes, embudos y castillos.
  - `[3]` **Agua**: cae y fluye lateralmente; apaga el fuego, enfría la lava en piedra y riega las plantas.
  - `[4]` **Madera**: bloque sólido inflamable.
  - `[5]` **Fuego**: arde, sube ligeramente, enciende madera/plantas, derrite hielo, detona TNT y genera humo.
  - `[6]` **Humo / Vapor**: gas ligero que sube y se disipa.
  - `[7]` **Lava**: líquido espeso incandescente; quema madera/plantas, derrite hielo, detona TNT y al tocar **Agua** se convierte en **Piedra** + humo.
  - `[8]` **TNT**: bloque explosivo; al tocar fuego o lava **explota en 3D** con reacciones en cadena.
  - `[9]` **Hielo**: bloque helado que se derrite en agua al tocar fuego o lava.
  - `[P]` **Planta**: absorbe agua cercana para crecer orgánicamente (y también arde).
  - `[0]` **Borrar**: elimina vóxeles.
- **Gestor completo de Creaciones:**
  - **Crear nuevo** desde 5 plantillas listas para jugar (*Caja vacía*, *Bandeja de prueba*, *Volcán 3D*, *Castillo explosivo* y *Jardín helado*).
  - **Guardar** con nombre propio (`Ctrl+S` o desde el panel *Creaciones*).
  - **Cargar y borrar** de tu lista de creaciones guardadas (funciona en PC y en navegador Web vía IndexedDB).
  - **Reiniciar (`F2`) y Fijar inicio**: guarda un punto de control antes de detonar un castillo de TNT y reinícialo cuantas veces quieras sin reconstruirlo.
- **Dos modos de pincel (`M`):**
  - **Superficie:** pinta directamente sobre el suelo o encima de otros bloques.
  - **Grifo aéreo:** elige una altura (`Q` / `E`) y suelta materiales desde el aire.

## Controles

| Acción | Control |
| --- | --- |
| Pintar / Borrar | Clic izquierdo |
| Girar cámara | Arrastrar clic derecho (o rueda) / `WASD` / Flechas |
| Zoom | Rueda del ratón |
| Resetear cámara | `R` |
| Elegir elemento | Teclas `1`–`9`, `P` (Planta) y `0` (Borrar) |
| Tamaño de pincel | `[` / `]` o barra deslizante |
| Cambiar modo Superficie / Grifo | `M` |
| Altura del grifo aéreo | `Q` / `E` |
| Pausar / Reanudar simulación | `Espacio` |
| Reiniciar escena al punto guardado | `F2` |
| Guardar rápido | `Ctrl + S` |
| Limpiar pecera | `C` |

## Cómo ejecutarlo en Godot 4

1. Descarga **Godot 4** (4.3 o superior, versión estándar) desde [godotengine.org/download](https://godotengine.org/download).
2. Abre Godot, haz clic en **Importar** y selecciona `project.godot`.
3. Pulsa **F5** (o el botón ▶) para jugar.

## Cómo añadir nuevos elementos (¡para experimentar juntos!)

1. Abre `scripts/elements.gd`, añade una constante (por ejemplo `const ACID: int = 11`), sus propiedades en `DATA` y añádelo a `PALETTE_ORDER`.
2. Abre `scripts/voxel_world.gd` y añade su regla en `_simulate_step()`.
