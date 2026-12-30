import backend.Conductor;
import backend.CoolUtil;
import flixel.FlxG;
import flixel.tweens.FlxEase;
import objects.Note;
import openfl.display.BlendMode;
import psychlua.ModchartSprite;

typedef TSEggPart =
{
    var spr:ModchartSprite;
    var fw:Int;
    var fh:Int;
    var right:Bool;
}

// Notas Egg (antes custom_notetypes/Egg Note.lua).
// La interfaz esta disenada para 1280x720 y se reescala a la pantalla.
class TSEggNote extends TSBase
{
    static var EGG_SKIN:String = 'UI/game/notes/egg/NOTE_assets';
    static var UI_ATLAS:String = 'UI/game/exe/Too_Slow_UI';
    static var VIGNETTE:String = 'UI/game/HUD/vignette';
    static var DW:Float = 1280;
    static var DH:Float = 720;

    var mechanics:Bool = true;
    var mechanicActive:Bool = false;
    var level:Float = 100;
    var levelLerp:Float = 100;
    var hudReady:Bool = false;
    var sx:Float = 1;
    var sy:Float = 1;
    var su:Float = 1;
    var parts:Map<String, TSEggPart> = new Map<String, TSEggPart>();
    var vignette:ModchartSprite = null;

    function mapCenterX(cx:Float, right:Bool):Float
        return right ? FlxG.width - (DW - cx) * su : cx * sx;

    function unmapCenterX(cx:Float, right:Bool):Float
        return right ? DW - (FlxG.width - cx) / su : cx / sx;

    function screenX(tag:String, x:Float):Float
    {
        var p:TSEggPart = parts.get(tag);
        return mapCenterX(x + p.fw / 2, p.right) - p.fw / 2;
    }

    function designX(tag:String):Float
    {
        var p:TSEggPart = parts.get(tag);
        return unmapCenterX(p.spr.x + p.fw / 2, p.right) - p.fw / 2;
    }

    function setDesignX(tag:String, x:Float):Void
        parts.get(tag).spr.x = screenX(tag, x);

    function setDesignY(tag:String, y:Float):Void
    {
        var p:TSEggPart = parts.get(tag);
        p.spr.y = (y + p.fh / 2) * sy - p.fh / 2;
    }

    function place(tag:String, spr:ModchartSprite, x:Float, y:Float, baseScale:Float, right:Bool):Void
    {
        parts.set(tag, {spr: spr, fw: spr.frameWidth, fh: spr.frameHeight, right: right});
        if (right) scaleSprite(spr, su * baseScale, su * baseScale, false);
        else scaleSprite(spr, sx * baseScale, sy * baseScale, false);
        setDesignX(tag, x);
        setDesignY(tag, y);
    }

    function uiSprite(tag:String, prefix:String, x:Float, y:Float, color:String):Void
    {
        var spr:ModchartSprite = animSprite(UI_ATLAS, x, y);
        spr.animation.addByPrefix('idle', prefix, 24, true);
        spr.playAnim('idle');
        spr.cameras = [game.camOther];
        place(tag, spr, x, y, 1, false);
        if (color != null) spr.color = CoolUtil.colorFromString(color);
        add(spr);
    }

    function frameSprite(tag:String, prefix:String, frame:Int, x:Float, y:Float):ModchartSprite
    {
        var spr:ModchartSprite = animSprite(UI_ATLAS, x, y);
        spr.animation.addByIndices('idle', prefix, [frame], '', 24, false);
        spr.playAnim('idle');
        spr.cameras = [game.camOther];
        place(tag, spr, x, y, 0.26, true);
        add(spr);
        return spr;
    }

    public function onCreate():Void
    {
        mechanics = modSetting('mechanics', true);
        if (!mechanics || !atlasOk(UI_ATLAS)) return;
        sx = FlxG.width / DW;
        sy = FlxG.height / DH;
        su = sx < sy ? sx : sy;

        if (fileOk('images/' + VIGNETTE + '.png'))
        {
            vignette = sprite(VIGNETTE, 0, 0);
            vignette.cameras = [game.camOther];
            fitToScreen(vignette);
            vignette.color = CoolUtil.colorFromString('572D0D');
            vignette.alpha = 0;
            add(vignette);
        }

        uiSprite('layer3up', 'Layer3Up', -10, -25, '757575');
        uiSprite('layer2up', 'Layer2Up', -30, -40, 'B3B3B3');
        uiSprite('layer1up', 'Layer1Up', -50, -60, null);
        uiSprite('layer3down', 'Layer3Bottom', 50, 390, '757575');
        uiSprite('layer2down', 'Layer2Bottom', -85, 370, 'B3B3B3');
        uiSprite('layer1down', 'Layer1Bottom', -55, 525, null);

        frameSprite('barEmpty', 'Barinside', 0, 1115, 89);
        frameSprite('barFull', 'Barinside', 1, 1115, 89).blend = BlendMode.ADD;
        var bar:ModchartSprite = animSprite(UI_ATLAS, 1120 + 200, 70);
        bar.animation.addByPrefix('idle', 'Barfinal', 24, true);
        bar.playAnim('idle');
        bar.cameras = [game.camOther];
        place('bar', bar, 1120 + 200, 70, 0.7, true);
        add(bar);
        hudReady = true;
    }

    public function onCreatePost():Void
    {
        var skinOk:Bool = atlasOk(EGG_SKIN);
        for (note in game.unspawnNotes)
        {
            if (note.noteType != 'Egg Note') continue;
            if (skinOk) note.texture = EGG_SKIN;
            if (note.mustPress) note.ignoreNote = true;
        }
    }

    public function onUpdate(elapsed:Float):Void
    {
        if (!hudReady) return;
        levelLerp = lerpNum(levelLerp, level, clampNum(elapsed * 5, 0, 1));
        setDesignY('layer3down', 390 + (levelLerp * 3.5));
        setDesignY('layer2down', 370 + (levelLerp * 4));
        setDesignY('layer1down', 525 + (levelLerp * 4.5));
        setDesignY('layer3up', -25 - (levelLerp * 3.5));
        setDesignY('layer2up', -40 - (levelLerp * 4));
        setDesignY('layer1up', -60 - (levelLerp * 4.5));
        var barX:Float = designX('bar') + 45;
        setDesignX('barEmpty', barX);
        setDesignX('barFull', barX);
        var amount:Float = clampNum((100 - levelLerp) * 0.01, 0, 1);
        parts.get('barFull').spr.alpha = amount;
        if (vignette != null) vignette.alpha = amount;
    }

    public function goodNoteHit(note:Note):Void
    {
        if (note.noteType == 'Egg Note' && level > 0 && mechanicActive)
        {
            level -= 4;
            if (level < 0) level = 0;
        }
    }

    public function onStepHit():Void
    {
        if (!mechanics) return;
        var health:Float = game.health;
        if (health > 0.05) game.health = health - ((100 - levelLerp) * 0.0003);
    }

    public function onEvent(name:String, value1:String, value2:String):Void
    {
        if (!mechanics || !hudReady || name != 'Song Events' || value1 != 'TooSlow') return;
        var bar:ModchartSprite = parts.get('bar').spr;
        if (value2 == 'cameraFree')
        {
            mechanicActive = true;
            tween('bar', bar, {x: screenX('bar', 1120)}, (60 / Conductor.bpm) * 4, {ease: FlxEase.expoOut});
        }
        else if (value2 == 'bye')
            tween('bar', bar, {x: screenX('bar', 1320)}, (60 / Conductor.bpm) * 4, {ease: FlxEase.expoInOut});
    }
}
