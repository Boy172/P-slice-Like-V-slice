// Too Slow (Dside redux) en cppia. Este modulo se compila a starlight_zone.cppia
// y va en mods/<tu mod>/stages/starlight_zone.cppia
class Script
{
	// El orden importa: es el orden en que el motor llama a cada parte
	static function main()
	{
		new TSStage();
		new TSEggNote();
		new TSNoteWarning();
		new TSExeHud();
		new TSForceRgb();
		new TSLyrics();
		new TSOpponentMiss();
		new TSStrums();
		new TSEvents();
		new TSEngineEvents();
	}
}
