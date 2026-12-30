TOO SLOW (DSIDE REDUX) - FUENTES HAXE PARA P-SLICE LIKE V-SLICE
================================================================

ESTRUCTURA DEL PAQUETE
----------------------
Too low/                  Mod original, con todos sus recursos.
Too low/legacy_lua_backup/Los 9 Lua originales, conservados pero fuera de las
                          carpetas que el motor carga automaticamente.
cppia-mods/starlight_zone/ Fuentes Haxe del modulo CPPia.

PORTACION DE LOS NUEVE SCRIPTS
------------------------------
1. custom_events/HUD Fade.lua
   Ya estaba implementado en Too low/scripts/NMVEvents.hx (evento HUD Fade).
   NMVEvents.hx se conserva sin cambios y sigue funcionando como HScript.

2. custom_notetypes/Egg Note.lua
   -> cppia-mods/starlight_zone/TSEggNote.hx

3. data/too-slow-(dside-redux)/NoteWarning.lua
   -> cppia-mods/starlight_zone/TSNoteWarning.hx

4. data/too-slow-(dside-redux)/exe_hud.lua
   -> cppia-mods/starlight_zone/TSExeHud.hx

5. data/too-slow-(dside-redux)/force_rgb.lua
   -> cppia-mods/starlight_zone/TSForceRgb.hx

6. data/too-slow-(dside-redux)/lyrics.lua
   -> cppia-mods/starlight_zone/TSLyrics.hx

7. data/too-slow-(dside-redux)/oponente_pierde_notas.lua
   -> cppia-mods/starlight_zone/TSOpponentMiss.hx

8. data/too-slow-(dside-redux)/strums_mas_pequenas.lua
   -> cppia-mods/starlight_zone/TSStrums.hx

9. stages/starlight_zone.lua
   -> cppia-mods/starlight_zone/TSStage.hx

TSBase.hx contiene utilidades compartidas y Script.hx registra las ocho clases
CPPia nuevas. El HUD Fade no se registra otra vez porque NMVEvents.hx ya lo
maneja; asi se evita ejecutar dos veces el mismo evento. Los archivos originales
Events.hx y NMVEvents.hx se mantienen intactos en Too low/scripts/.

INSTALACION / COMPILACION
-------------------------
Este paquete contiene los fuentes .hx, no un archivo .cppia compilado.
La rama del motor debe ser Boy172/P-slice-Like-V-slice, rama lime-bgfx, con
CPPIA_ALLOWED disponible. Copia la carpeta cppia-mods/starlight_zone a la raiz
del repositorio, compila Script.hx como un modulo CPPia y coloca el resultado en:

    mods/Too low/stages/starlight_zone.cppia

El cargador CPPia de PlayState busca stages/<nombre-del-stage>.cppia. El nombre
debe ser exactamente starlight_zone.cppia para este escenario.

No copies los Lua de legacy_lua_backup de vuelta a custom_events, custom_notetypes,
data o stages: se dejaron ahi como respaldo para impedir que se ejecuten a la vez
que sus equivalentes Haxe/CPPia. No se han borrado ni se han modificado los assets.

Los dos archivos HScript existentes Events.hx y NMVEvents.hx se conservan y no
se incluyen de nuevo dentro de Script.hx, para evitar duplicar sus callbacks.

VALIDACION
----------
Se reviso la estructura contra el cargador CPPia de la rama lime-bgfx y se hizo
una comprobacion estatica basica de los fuentes. No se ejecuto el compilador Haxe
ni el juego en este entorno; por tanto, aun falta la compilacion y prueba dentro
del checkout del motor. En particular, la compatibilidad final de callbacks como
opponentNoteHitPre debe confirmarse con el build y una prueba de gameplay.
