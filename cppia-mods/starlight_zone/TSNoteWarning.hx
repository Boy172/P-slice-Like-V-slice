import backend.Conductor;
import flixel.FlxG;
import flixel.tweens.FlxEase;
import psychlua.ModchartSprite;

// Aviso de las notas Egg (antes NoteWarning.lua).
class TSNoteWarning extends TSBase
{
    static var ATLAS:String = 'UI/game/NoteWarnings';
    static var NOTE:String = 'UI/game/notes/egg/NOTE_assets';
    static var CHAR:String = 'xeno';
    static var DELAY:Float = 57;

    var warning:ModchartSprite = null;
    var decoy:ModchartSprite = null;
    var ready:Bool = false;

    public function onCreatePost():Void
    {
        if (!modSetting('mechanics', true) || !atlasOk(ATLAS) || !atlasOk(NOTE)) return;
        warning = animSprite(ATLAS, 0, 0);
        warning.animation.addByPrefix(CHAR, CHAR + '0', 24, true);
        warning.playAnim(CHAR);
        decoy = animSprite(NOTE, 0, 0);
        decoy.animation.addByPrefix('idle', 'green', 24, true);
        decoy.playAnim('idle');
        warning.setPosition((FlxG.width - warning.width) / 2, (FlxG.height - warning.height) / 2);
        decoy.setPosition((FlxG.width - decoy.width) / 2, (FlxG.height - decoy.height) / 2);
        warning.alpha = 0;
        decoy.alpha = 0;
        warning.cameras = [game.camOther];
        decoy.cameras = [game.camOther];
        add(decoy);
        add(warning);
        ready = true;
    }

    public function onSongStart():Void
    {
        if (ready) timer('warnShow', DELAY, showWarning);
    }

    function showWarning():Void
    {
        if (!ready) return;
        tween('decoyIn', decoy, {alpha: 1}, 0.6, {ease: FlxEase.circOut, startDelay: 0.125});
        tween('warnIn', warning, {alpha: 1}, 0.6, {ease: FlxEase.circOut});
        timer('warnHide', (15 / Conductor.bpm) * 24, hideWarning);
    }

    function hideWarning():Void
    {
        tween('warnOut', warning, {alpha: 0}, 3, {ease: FlxEase.linear});
        tween('decoyOut', decoy, {alpha: 0}, 3, {ease: FlxEase.linear});
        timer('warnRemove', 6, removeWarning);
    }

    function removeWarning():Void
    {
        game.remove(warning, true);
        game.remove(decoy, true);
        warning.destroy();
        decoy.destroy();
        ready = false;
    }
}
