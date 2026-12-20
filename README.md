# xtoxicojr powder project

Sandbox 3D de físicas de partículas (vóxeles), química y electrónica inspirado en **The Powder Toy**, desarrollado por **XtoxicoJr & Xtoxico Team Developer** con **Godot 4.3+** y acelerador nativo **C++20 + OpenMP**.

- **Versión actual:** `v0.9.0`
- **Demo Web en casa:** https://powder.antoniotirado.com
- **Documentación técnica completa:** [docs/ARCHITECTURE.md](docs/ARCHITECTURE.md)

---

## Instalación rápida en Linux (KDE Plasma & GNOME)

Descarga e instala automáticamente la última release de GitHub con lanzador en el menú de aplicaciones (KDE y GNOME), comando `xtoxicojr-powder` y **auto-actualización integrada**:

```bash
curl -fsSL https://raw.githubusercontent.com/xtoxico/xtoxicojr-powder-project/main/tools/install_linux.sh | bash
```

O desde un clon local del repositorio:

```bash
./tools/install_linux.sh --desktop
```

Para desinstalar: `~/.local/share/xtoxicojr-powder/install_linux.sh --uninstall`.

---

## Características principales (v0.8.0)

### Más de 158 materiales simulables en 3D
- **40 materiales clásicos de sandbox** organizados en 6 filtros (*Todos / Básicos / Lab / Tech-Música / Nuclear / Vida-FX*):
  - **Básicos:** Arena, Piedra, Agua, Madera, Fuego, Humo, Lava, TNT, Hielo, Nieve, Aceite, Pólvora.
  - **Laboratorio:** Ácido, Vidrio transparente, Nitrógeno líquido, Clonador (`CLNE`), Agujero Negro (`VOID`), Bomba de Gravedad (4 modos), Imán, Polvo de Hierro.
  - **Tech y Música:** Metal conductor, Chispa (`Z`), Batería, Interruptor, LED RGB, Nota Musical (`Do–Do+`), Temporizador (`DELAY`), Puerta `NOT` y Cañón.
  - **Nuclear y Óptica:** Plutonio, Neutrones, Grafito (barras de control), Láser, Fotones y Espejos reflectantes.
  - **Vida y Efectos:** Planta, Fuegos Artificiales multicolor, Hormiga 3D excavadora, Virus y Cura.
- **Tabla Periódica Interactiva completa (`F4`) con los 118 elementos reales (`H-1` a `Og-118`):**
  - Todos pintables y simulables en 3D con punto de fusión real (`°C`), estado físico, conductividad, ferromagnetismo, brillo neón en gases nobles, explosión de alcalinos (`Li`, `Na`, `K`, `Rb`, `Cs`, `Fr`) con agua, mercurio líquido, galio fundible a `30 °C`, y fisión/transmutación de radiactivos (**Uranio `U-92` → Bario `Ba-56` / Kriptón `Kr-36` / Plomo `Pb-82`**).
- **Buscador en vivo:** busca por nombre en español, símbolo químico (`U`, `Au`, `Na`, `Hg`) o número atómico (`1..118`).

### Herramientas Pro, Termodinámica y Simulación
- **Control de Reacciones (`F3`):** activa o congela todas las reacciones químicas, nucleares y térmicas mientras construyes.
- **Pinceles Pro:** 7 tamaños desde **Atómico (`1³`)** hasta **Macro (`17³`)**, 5 formas (*Esfera, Cubo, Hueco, Cilindro, Spray*), Sobreescribir, **Bloquear cursor (`Y`)**, **Grifo aéreo (`M`, altura `Q`/`E`)** y **Corte Rayos X (`Y`)**.
- **Propiedades y Temperatura (`°C`):** inspector térmico en vivo bajo el cursor, pinceles Calentar/Enfriar, editor `PROP` (`°C`, `Aux`, `Vida`), **Vista Térmica Infrarroja (`H`)** y herramienta **Activar / Girar (`Shift + Clic`)**.
- **Clima y Desastres:** Lluvia, Nevada, Tormenta Eléctrica, Lluvia Ácida, Lluvia de Meteoritos + botones instantáneos de Meteorito y Rayo.
- **Mapas variables:** `24³`, `32³`, `44³` y `56×40×56` (con opción de conservar bloques al redimensionar) y **Gravedad global** (`Normal ↓`, `Cero 0G`, `Invertida ↑`).
- **Cámara Orbital + Modo Volar por Dentro (`Tab`)** + gestos táctiles para tablet (1 dedo pinta, 2 dedos giran/zoom).
- **Estilos visuales 3D** (*Cubos*, *Bloques*, *Esferas*), **Modo Noche (`L`) con cielo estrellado 3D y luz dinámica**, **Modo Foto (`F9`) con descarga PNG**, **Sonido procedural + sintetizador musical**, **Estampas 3D**, **8 Desafíos Científicos**, **13 Plantillas**, **Galería familiar con miniaturas y autor** + **Exportar / Importar `.json`**.

---

## Desarrollo local (Windows / Linux / macOS)

1. Instala **Godot 4.3 o superior** (estándar o .NET) desde [godotengine.org/download](https://godotengine.org/download).
2. Clona el repositorio y abre `project.godot` en Godot:
   ```bash
   git clone https://github.com/xtoxico/xtoxicojr-powder-project.git
   cd xtoxicojr-powder-project
   ```
3. Pulsa **F5** para ejecutar en nativo.

### Ejecutar tests automáticos (headless)
```bash
godot --headless --path . --script tools/run_tests.gd
```

### Exportar a Web (HTML5) y desplegar en `serverhome`
```bash
./tools/export_web.sh
docker-compose up -d
```

---

## Controles rápidos

| Acción | Atajo |
| --- | --- |
| Pintar / Aplicar herramienta | Clic izquierdo |
| Girar cámara / Mirar (Modo Volar) | Arrastrar clic derecho / `WASD` / Flechas |
| Zoom / Avanzar volando | Rueda del ratón |
| Alternar Cámara Orbital ↔ Volar por dentro | `Tab` (`Q`/`E` baja/sube volando) |
| Activar Interruptor / Girar Láser, Espejo, Cañón / Cambiar Nota | `Shift + Clic izquierdo` |
| Activar / Bloquear Reacciones elementales | `F3` |
| Abrir / Cerrar Tabla Periódica (118) | `F4` |
| Bloquear / Desbloquear cursor 3D en punto fijo | `Y` |
| Vista Térmica Infrarroja | `H` |
| Modo Noche + Estrellas 3D | `L` |
| Modo Foto (ocultar HUD + PNG) | `F9` |
| Pausar / Reanudar simulación | `Espacio` |
| Reiniciar escena al punto guardado | `F2` |
| Deshacer / Guardar rápido | `Ctrl + Z` / `Ctrl + S` |
| Resetear cámara | `R` |
