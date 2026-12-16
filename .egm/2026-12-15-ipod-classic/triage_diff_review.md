# Triaje: revisión del diff de Codex, ronda 1

Veredicto de Codex: CAMBIOS REQUERIDOS (4 importantes, 1 menor).

| # | Severidad | Decisión | Corrección |
|---|---|---|---|
| 1 | Importante | PROPOSE FIX (parte) | Cierto: tras `del` solo se cuenta cuántas quedan. Se comprobará la secuencia exacta de ids y archivos, y si no coincide se avisa (16 o 18) en vez de dar éxito. Borrar por id se descarta: `mpc` solo borra por posición y habría que hablar el protocolo de MPD a mano. Queda la ventana de milisegundos entre la lectura y `del`, ya aceptada en el diseño para las listas; se documenta también para la cola |
| 2 | Importante | PROPOSE FIX | Cierto: `onPlaylistChanged` solo mira la pantalla de arriba. Al volver a una entrada `actions` se completa `expected` si la lista ya está lista, y se atiende `gone` |
| 3 | Importante | PROPOSE FIX | Cierto: `noticeTimer.restart()` arranca el temporizador con el panel cerrado y además rompe el enlace de `running`. Incumple el diseño («si el panel está cerrado, espera») |
| 4 | Importante | PROPOSE FIX (parte) | Las baterías se guardan en esta carpeta, como en `ww update`. `NowPlaying` y las regresiones nuevas se prueban en la instancia aislada. «Árbol», touchpad y MPRIS siguen siendo pruebas del usuario |
| 5 | Menor | PROPOSE FIX | Cierto: falta el clic derecho en `playing`, confirmado por el usuario como gesto para añadir |
