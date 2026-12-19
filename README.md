# xtoxicojr powder project

Sandbox 3D de físicas de partículas (vóxeles) inspirado en **The Powder Toy**, hecho con **Godot 4** y jugable desde el navegador en `https://powder.antoniotirado.com`.

## Qué incluye esta versión (v0.3)

### 19 elementos + Borrador
- **Básicos:** `[1]` Arena, `[2]` Piedra, `[3]` Agua, `[4]` Madera, `[5]` Fuego, `[6]` Humo, `[7]` Lava, `[8]` TNT, `[9]` Hielo, `[P]` Planta, `[0]` Borrar.
- **Especiales estilo The Powder Toy:**
  - `[K]` **Clonador (`CLNE`)**: memoriza el primer elemento que lo toca y lo genera sin parar.
  - `[V]` **Agujero Negro (`VOID`)**: absorbe y destruye todo lo que lo toca.
  - `[X]` **Ácido**: corroe casi cualquier material… ¡excepto el **Vidrio**!
  - `[G]` **Vidrio**: bloque translúcido transparente resistente al ácido, fuego y lava.
  - `[T]` **Metal** + `[Y]` **Chispa**: el metal conduce pulsos eléctricos para detonar TNT/pólvora a distancia.
  - `[O]` **Aceite**: flota sobre el agua y arde muy rápido.
  - `[B]` **Pólvora**: polvo explosivo para hacer mechas y reacciones rápidas.
  - `[N]` **Nitrógeno líquido**: congela el agua en hielo, enfría lava en piedra y apaga fuego.

### Efectos visuales, sonido y herramientas 3D
- **Modo Noche (`L`) + brillo dinámico:** lava, fuego, ácido y chispas iluminan la pecera en la oscuridad.
- **Velocidad de simulación:** Cámara lenta (`0.25×`), Normal (`1×`) y Rápido (`2×`) + Pausa (`Espacio`).
- **Sonidos FX procedurales** (explosiones, chispas, siseo y pincel) + **sacudida de cámara** en explosiones.
- **Construcción 3D:** Deshacer (`Ctrl+Z`), pincel **Esfera / Cubo (`F`)**, modo **Superficie / Grifo aéreo (`M`, altura `Q`/`E`)** y deslizador de **Corte Rayos X (altura Y)** para construir interiores.

### Creaciones compartidas en servidor
- **7 plantillas listas:** *Bandeja de prueba*, *Caja vacía*, *Volcán 3D*, *Castillo explosivo*, *Laboratorio de Ácido*, *Circuito Detonador* y *Jardín helado*.
- **Guardar (`Ctrl+S`), Cargar, Borrar y Reiniciar (`F2`)** sincronizados con el servidor (`powder-api`) para abrir tus creaciones desde cualquier PC o tablet en casa.

## Despliegue rápido en `serverhome`

```bash
./tools/export_web.sh
docker-compose up -d
```
