# Triaje de la revisión del plan, ronda 2

Origen: [codex_plan_review_r2.md](codex_plan_review_r2.md). El usuario dio `exec` mientras corría;
las correcciones se aplican durante la implementación.

| # | Decisión | Motivo |
|---|---|---|
| 1 (bloqueante) | PROPOSE FIX | Cierto: una interrupción entre el merge y la reposición pierde la selección. Registro persistente `avance/`, recuperado al iniciar. |
| 2 | PROPOSE FIX | Cierto. La marca se crea después de comprobar el avance, desde el mismo registro. |
| 3 | PROPOSE FIX | Reproducido: con la rama remota borrada, `git fetch` sale con 0 y `@{u}` sigue resolviendo; con la ref explícita sale con 128. |
| 4 | PARCIAL | Se enumeran todos los archivos en choque. CONTEST parar cuando lo preparado es idéntico a lo que llega: git avanza y conserva el árbol de trabajo, no se pierde nada. |
| 5 | PROPOSE FIX | Cierto: se resuelve la ruta real del wallpaper. |
| 6 | CONTEST | El `\|\| true` de `theme` es deliberado y previo: satty, greeter, KDE y Zen son opcionales. La marca significa «`theme` terminó», y cambiar ese contrato queda fuera de alcance. |
| 7 | PROPOSE FIX | `HOME`, `XDG_STATE_HOME`, `PATH` y `sudo` aislados en todas las pruebas; el reintento usa el `actualizar.sh` real. |
| 8 | PROPOSE FIX | Comprobado: sin pendientes sale con 1 y ambos canales vacíos. Código distinto de 0 con stderr = consulta fallida. |
