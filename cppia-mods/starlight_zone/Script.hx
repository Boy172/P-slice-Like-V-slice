// Too Slow (Dside Redux) - entrada CPPia para P-Slice Like V-Slice.
// Compilar este modulo como stages/starlight_zone.cppia.
// HUD Fade ya esta cubierto por scripts/NMVEvents.hx, que se conserva sin cambios.
class Script
{
    static function main():Void
    {
        new TSStage();
        new TSEggNote();
        new TSNoteWarning();
        new TSExeHud();
        new TSForceRgb();
        new TSLyrics();
        new TSOpponentMiss();
        new TSStrums();
    }
}
