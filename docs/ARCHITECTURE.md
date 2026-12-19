# Arquitectura Técnica — xtoxicojr powder project (v0.7)

Este documento describe la arquitectura interna del proyecto para facilitar el desarrollo local (por ejemplo en una estación de trabajo Ryzen 9 5950X con Godot 4.3+) y el onboarding rápido de desarrolladores o agentes IA.

---

## 1. Estructura del repositorio

```text
xtoxicojr-powder-project/
├── project.godot              # Configuración Godot 4.3+ (renderer: GL Compatibility)
├── export_presets.cfg         # Preset "Web" (single-threaded WASM, sin SharedArrayBuffer)
├── icon.svg                   # Icono vectorial del juego
├── scenes/
│   └── main.tscn              # Escena raíz: WorldEnvironment, SunLight, FillLight, VoxelWorld, CameraRig, HUD
├── scripts/
│   ├── elements.gd            # Registro unificado de 40 materiales + integración con PeriodicTable (101..218)
│   ├── periodic_table.gd      # Base de datos real de los 118 elementos químicos (Z=1..118)
│   ├── voxel_world.gd         # Motor celular 3D, termodinámica (°C), física nuclear/química, MultiMesh y plantillas
│   ├── camera_rig.gd          # Cámara Orbital + Modo Volar (Primera Persona [Tab]) + screen shake + gestos táctiles
│   ├── hud.gd                 # Interfaz HUD completa (construida por código), buscador, Tabla Periódica, modales y HTTP
│   ├── save_manager.gd        # Serialización RLE (v5: grid, aux, temp, autor, miniatura PNG) + 13 plantillas
│   ├── stamp_manager.gd       # Estampas 3D (auto-recorte hasta 24³ + 4 estampas de fábrica)
│   ├── missions.gd            # 8 desafíos científicos con persistencia en user://missions.json
│   └── sound_fx.gd            # Sintetizador procedural WAV en memoria (FX + escala musical Do–Do+)
├── deploy/
│   ├── api_server.py          # API HTTP en Python 3.12 stdlib (/api/creations, /api/stamps, /api/health)
│   └── nginx.conf             # Nginx static + gzip WASM + proxy inverso a powder-api:8000
├── docker-compose.yml         # Stack Traefik (powder.antoniotirado.com) en serverhome
├── tools/
│   ├── export_web.sh          # Exporta builds/web/index.html en modo headless
│   └── run_tests.gd           # Suite de tests headless de regresión (Godot 4.3+)
└── docs/
    └── ARCHITECTURE.md        # Este documento
```

---

## 2. Modelo de datos de la rejilla 3D

La simulación en `VoxelWorld` usa arrays planos contiguos para minimizar asignaciones de memoria y maximizar la velocidad en GDScript y WebAssembly:

- **Indexación:** `idx(x, y, z) = x + z * size_x + y * size_x * size_z`
- **Tamaños soportados dinámicamente (`resize_world`):**
  - Compacto: `24 × 24 × 24` (`13.824` celdas)
  - Normal: `32 × 32 × 32` (`32.768` celdas)
  - Grande: `44 × 44 × 44` (`85.184` celdas)
  - Enorme: `56 × 40 × 56` (`125.440` celdas)
- **Buffers por celda:**
  - `grid: PackedByteArray` — ID de material (`0..255`):
    - `0`: `EMPTY`
    - `1..40`: Materiales clásicos del sandbox (Arena, Piedra, Agua, Fuego, Lava, TNT, Plutonio, Láser, LED, Nota Musical, Hormiga, etc.)
    - `101..218` (`PeriodicTable.CHEM_BASE + Z`): Los **118 elementos reales de la Tabla Periódica** (`101 = H-1` hasta `218 = Og-118`).
  - `aux_data: PackedByteArray` — Estado auxiliar por elemento:
    - `METAL` / metales químicos: pulso eléctrico y periodo refractario (`5 -> 0`).
    - `CLONE`: ID del elemento memorizado.
    - `GPUMP`: `0=Atraer`, `1=Elevador ↑`, `2=Repeler`, `3=Elevador Eléctrico`.
    - `MAGNET`: `0=Atraer`, `1=Repeler`.
    - `LASER` / `CANNON` / `NEUTRON` / `PHOTON`: dirección en `Elements.DIR_6` (`0..5`).
    - `MIRROR`: modo de reflexión (`0..2`).
    - `SWITCH`: `0=OFF`, `1=ON listo`, `2..5=conduciendo pulso`.
    - `LED` / Gases nobles (`Ne`, `Ar`, `Kr`, `Xe`...): intensidad de brillo neón (`0..6`).
    - `NOTE_BLOCK`: bits `0..2` = nota (`0..7`), `>=16` = destello activo.
    - `SPARK`: `0` = chispa eléctrica real, `1..255` = matiz HSV de chispa decorativa de fuegos artificiales.
  - `life: PackedByteArray` — Temporizador de vida (Fuego, Humo, Chispa, Nitrógeno, Neutrón, Fotón, Cohete, cooldown de Cañón).
  - `temp: PackedFloat32Array` — Temperatura real en `°C` (ambiente `22.0 °C`, rango `-270 °C .. 3000 °C`).
  - `color_seed: PackedByteArray` — Semilla estable de variación de tono por grano.
  - `_layer_active: PackedByteArray` — Optimización de salto de capas `Y` vacías (recalculada en `_rebuild_multimesh`).

---

## 3. Pipeline de renderizado 3D

`VoxelWorld` renderiza todos los vóxeles activos en **3 draw calls** (`MultiMeshInstance3D`), sin instanciar nodos individuales:

1. **`OpaqueVoxels`:** materiales sólidos/polvos/líquidos con iluminación estándar (`StandardMaterial3D` con `vertex_color_use_as_albedo = true`).
2. **`EmissiveVoxels`:** materiales incandescentes/emisivos (`SHADING_MODE_UNSHADED`): Fuego, Lava, Ácido, Chispas, Radiactivos, LEDs, Neón electrificado, bloques `> 650 °C` y toda la escena en **Vista Térmica (`H`)**.
3. **`GlassVoxels`:** materiales translúcidos (`TRANSPARENCY_ALPHA`, actualmente `GLASS`).

Complementos visuales:
- **`EmissiveGlowLight` (`OmniLight3D`):** se posiciona dinámicamente en el centroide de los vóxeles emisivos y modula su energía (reforzada en **Modo Noche `L`**).
- **`NightStarfield` (`MultiMeshInstance3D`):** 320 estrellas 3D visibles en Modo Noche.
- **Estilos visuales (`set_visual_style`):** intercambia el `Mesh` de los `MultiMesh` entre Cubos (`0.96`), Bloques (`1.0`) y Esferas (`SphereMesh` de baja poligonización).

---

## 4. Simulación, termodinámica y control de reacciones (`F3`)

- Bucle desacoplado de FPS a `24 ticks/s` escalable por `sim_speed` (`0.25×`, `1×`, `2×`) y dirección de barrido alternada (`flip_x`, `flip_z`) para evitar sesgos direccionales.
- **Control `reactions_enabled` (`F3`):** cuando es `false`, mantiene el movimiento básico/gravedad pero desactiva todas las transiciones de fase (`°C`), reacciones químicas (Alcalinos + Agua, Halógenos, Ácido, Fósforo), fisión/transmutación nuclear (`U-92 -> Ba-56 / Kr-36 / Pb-82`), combustión, virus y excavación de hormigas.
- **Termodinámica (`_step_thermo`):** corre cada 2 ticks (12 Hz) difundiendo calor solo en celdas alejadas de `22 °C` y disparando cambios de fase reales (Agua ↔ Hielo/Vapor, Arena → Vidrio a `1500 °C`, Piedra ↔ Lava, Galio líquido a `30 °C`, metales a su punto de fusión real, autoignición y detonación térmica).

---

## 5. Persistencia, galería compartida y despliegue en `serverhome`

- **Formato de guardado (`SaveManager`, versión 5):** JSON con `rle` (`grid`), `aux_rle` (`aux_data`), `temp_rle` (cuantizado cada `5 °C`), dimensiones `size_x/y/z`, `author` y `thumbnail` (PNG `160×90` en Base64).
- **Local vs Servidor:**
  - En Desktop (editor Godot / compilación nativa) guarda en `user://creations/` y `user://stamps/`.
  - En Web (`OS.has_feature("web")`) guarda localmente en IndexedDB y sincroniza automáticamente vía `HTTPRequest` contra `window.location.origin + "/api/creations"` y `"/api/stamps"`.
- **Despliegue en `serverhome`:**
  - Contenedores: `xtoxicojr-powder-web` (`nginx:alpine` en `proxy_network` con etiquetas Traefik para `https://powder.antoniotirado.com`) + `xtoxicojr-powder-api` (`python:3.12-alpine` persistiendo en `./data/`).
  - Actualizar la web en producción:
    ```bash
    git pull
    ./tools/export_web.sh
    # Solo si cambió deploy/api_server.py o docker-compose.yml:
    docker-compose up -d --force-recreate
    ```

---

## 6. Mapa de atajos de teclado (evitar colisiones)

| Tecla | Acción | Tecla | Acción |
| --- | --- | --- | --- |
| `0`–`9` | Borrar, Arena, Piedra, Agua, Madera, Fuego, Humo, Lava, TNT, Hielo | `F2` | Reiniciar al último punto guardado |
| `P, O, B, X, G, N, K, V, U, I, J, T, Z` | Planta, Aceite, Pólvora, Ácido, Vidrio, Nitrógeno, Clonador, Void, Bomba Grav., Imán, Hierro, Metal, Chispa | `F3` | Activar / Bloquear reacciones elementales |
| `W A S D` / Flechas | Orbitar cámara (o volar en Modo Volar) | `F4` | Abrir / Cerrar Tabla Periódica (118) |
| `Q` / `E` | Altura de grifo aéreo (o bajar/subir volando) | `F9` | Modo Foto (oculta HUD + exportar PNG) |
| `Y` | Bloquear / Desbloquear cursor 3D en punto fijo | `Tab` | Alternar Cámara Orbital ↔ Modo Volar |
| `M` | Alternar Superficie ↔ Grifo aéreo | `Espacio` | Pausar / Reanudar simulación |
| `F` | Cambiar forma de pincel | `C` | Limpiar pecera |
| `H` | Vista Térmica Infrarroja | `R` | Resetear cámara |
| `L` | Modo Noche + Estrellas 3D | `[` / `]` | Reducir / Aumentar radio de pincel (`0..8`) |
| `Shift + Clic Izq` | Activar/Girar Interruptor, Nota, Láser, Espejo, Cañón, Bomba, Imán | `Ctrl+Z` / `Ctrl+S` | Deshacer / Guardar rápido |

---

## 7. Próximas optimizaciones recomendadas para el Ryzen 9 5950X (compilación nativa)

Ahora que el proyecto está clonado en un **Ryzen 9 5950X (16 núcleos / 32 hilos)**, las mejores evoluciones técnicas para escalar a mundos aún mayores (`64³`, `96³` o `128³`) manteniendo 60+ FPS son:

1. **Migrar el núcleo de simulación (`_simulate_step` + `_rebuild_multimesh`) a C# (Godot .NET) o C++/Rust vía GDExtension:** multiplicaría el rendimiento de CPU entre `10×` y `40×` y permitiría paralelizar por bloques/chunks en los 16 núcleos del 5950X.
2. **Face Culling / Greedy Meshing por Chunks (`16×16×16`):** en lugar de enviar cubos interiores ocultos al `MultiMesh`, construir mallas optimizadas solo con caras visibles para soportar cientos de miles de vóxeles sólidos.
3. **Compute Shaders (Forward+ / Vulkan):** en compilación nativa de escritorio se puede cambiar el renderer a `Forward+` (o mantener un perfil dual Web/Desktop) para simular presión del aire 3D, iluminación global real y partículas en GPU.
4. **Tests automáticos locales:** ejecutar siempre antes de hacer push:
   ```bash
   godot --headless --path . --script tools/run_tests.gd
   ```
