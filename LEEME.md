# Torres del Reino v2 – Tower Defense 2D (Godot 4)

## Jugar
- **Windows:** descomprime `TorresDelReino_v2_Windows.zip` y ejecuta `TorresDelReino.exe`.
  Si SmartScreen avisa: "Más información" → "Ejecutar de todas formas" (el exe no está firmado).
- **Desde el código:** abre `project.godot` con Godot 4.3 o superior y pulsa F5.

## Controles
- Clic en una plataforma de piedra: construir. Clic en una torre: mejorar, cambiar objetivo o vender.
- Rocas/árboles: se pagan para liberar la plataforma. Cofres: oro gratis. Altares: +30% de daño cerca.
- Barriles explosivos: clic para detonarlos junto a los enemigos (se recargan).
- Espacio: siguiente oleada (adelantarla da oro) · F: velocidad x1/x2/x3 · 1/2/3: poderes · Esc: pausa.
- Clic derecho: cancelar un poder o cerrar menús.

## Novedades de la v2
- 8 niveles con caminos curvos y **rutas que cambian durante la partida** (avisadas una oleada antes).
  Una torre que se queda sin camino a su alcance se puede **reubicar recuperando todo su coste**.
- 12 torres, cada una con **3 diseños** según su nivel: Arqueros, Cañón, Mago de hielo, Alquimista (veneno),
  Cuartel (soldados que bloquean), Torre de rayos, Estandarte (potencia a otras), Mortero, Mina de oro,
  Torre de viento (empuja), Ballesta pesada y Ojo arcano (rayo continuo).
- Prioridad de objetivo por torre: primero, último, más fuerte o más cercano.
- 11 enemigos con daño físico/mágico y armadura: goblin, lobo, orco, caballero, murciélago (vuela),
  chamán (cura), araña madre (se divide), gólem (mucha armadura), Rey Troll y Dragón ancestral.
- 7 poderes que se desbloquean al superar niveles. Elige hasta 3 antes de cada partida; se recargan tras usarlos.
- Tienda con pestañas de torres y poderes (mejoras permanentes con gemas), mapa del reino, opciones de volumen.
- Música distinta en menú y cada nivel, jingles de victoria/derrota y efectos de sonido.

## Estructura
- `scripts/data.gd` – torres, enemigos, poderes, niveles (caminos y oleadas).
- `scripts/level/` – nivel, enemigos, torres, soldados, proyectiles, efectos, generador del mapa.
- `scripts/ui/` – menú, mapa del reino, tienda, opciones.
- `scripts/art.gd`, `scripts/art_enemies.gd` – arte vectorial.
- `audio/` – música y efectos (generados con `tools/synth.py`).
- `tests/` – bot que juega todos los niveles (`smoke.tscn`) y capturas (`shots.tscn`).
