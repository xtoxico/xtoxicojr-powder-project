# xtoxicojr powder project

Sandbox 3D de físicas de partículas (vóxeles) inspirado en **The Powder Toy**, hecho con **Godot 4** y jugable desde el navegador en `https://powder.antoniotirado.com`.

## Qué incluye esta versión (v0.4 — Pro Lab)

### 22 elementos + Borrador
- **Básicos:** `[1]` Arena, `[2]` Piedra, `[3]` Agua, `[4]` Madera, `[5]` Fuego, `[6]` Humo, `[7]` Lava, `[8]` TNT, `[9]` Hielo, `[P]` Planta, `[0]` Borrar.
- **Clásicos de The Powder Toy:** `[K]` Clonador (`CLNE`), `[V]` Agujero Negro (`VOID`), `[X]` Ácido, `[G]` Vidrio transparente, `[T]` Metal conductor, `[Y]` Chispa eléctrica, `[O]` Aceite, `[B]` Pólvora, `[N]` Nitrógeno líquido.
- **Fuerzas y Campos (Nuevo v0.4):**
  - `[U]` **Bomba de Gravedad (`GPUMP`):** 3 modos configurables en Propiedades (`0: Atraer`, `1: Elevador ↑`, `2: Repeler`).
  - `[I]` **Imán (`MAGNET`):** atrae o repele materiales magnéticos (`0: Atraer`, `1: Repeler`).
  - `[J]` **Polvo de Hierro (`IRON_DUST`):** polvo metálico que vuela hacia los imanes, conduce calor y se funde en lava a `1450 °C`.

### Pinceles Pro
- **7 tamaños rápidos** de **Atómico (`1×1×1`)** hasta **Macro (`17×17×17`)** + deslizador exacto (`radio 0..8`).
- **5 formas (`F`):** Esfera, Cubo, Esfera hueca (cúpulas/cápsulas), Cilindro y Spray.
- Opción **Sobreescribir bloques**, modo **Grifo aéreo (`M`)** y **Corte Rayos X (altura Y)**.

### Termodinámica real (°C), Vista Térmica y Editor de Propiedades (`PROP`)
- **Inspector térmico en vivo:** al pasar el ratón sobre cualquier vóxel muestra material, temperatura en `°C`, modo y coordenadas.
- **Transiciones reales por temperatura:** Agua (`≤0°C` -> Hielo, `≥100°C` -> Vapor), Hielo (`≥2°C` -> Agua), Arena (`≥1500°C` -> **Vidrio**), Piedra (`≥1100°C` -> **Lava**), Lava (`≤480°C` -> Piedra), Madera/Aceite/TNT se encienden o detonan por calor.
- **Herramientas térmicas y `PROP`:** Calentar (`+°C`), Enfriar (`-°C`), aplicar temperatura exacta (`-270 °C` a `3000 °C`), cambiar modo de Bombas/Imanes (`Aux`) o Vida (`Life`).
- **Vista Térmica Infrarroja (`H`):** colorea todo el mapa por temperatura real.

### Mapas de distintos tamaños y Simulación
- **4 tamaños de pecera 3D:** Compacto (`24³`), Normal (`32³`), Grande (`44³`) y Enorme (`56×40×56`), con opción de conservar bloques al ampliar.
- **Gravedad global:** Normal (`↓`), Gravedad Cero (`0G`) e Invertida (`↑`).
- **Velocidad:** Cámara lenta (`0.25×`), Normal (`1×`), Rápido (`2×`), Modo Noche (`L`), Sonido FX, Deshacer (`Ctrl+Z`), Reiniciar (`F2`) y **8 plantillas** + **Galería compartida en servidor**.
