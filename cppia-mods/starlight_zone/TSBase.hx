import backend.ClientPrefs;
import backend.Mods;
import backend.Paths;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxTween.TweenOptions;
import flixel.util.FlxTimer;
import mikolka.funkin.custom.NativeFileSystem;
import psychlua.CppiaScript;
import psychlua.LuaUtils;
import psychlua.ModchartSprite;

// Utilidades compartidas para los scripts convertidos desde Lua.
class TSBase extends CppiaScript
{
    var tweens:Map<String, FlxTween> = new Map<String, FlxTween>();
    var timers:Map<String, FlxTimer> = new Map<String, FlxTimer>();

    function tween(tag:String, target:Dynamic, values:Dynamic, time:Float, ?options:TweenOptions):Void
    {
        stopTween(tag);
        tweens.set(tag, FlxTween.tween(target, values, time, options));
    }

    function stopTween(tag:String):Void
    {
        var old:FlxTween = tweens.get(tag);
        if (old != null)
        {
            if (!old.finished) old.cancel();
            tweens.remove(tag);
        }
    }

    function timer(tag:String, time:Float, done:Void->Void):Void
    {
        var old:FlxTimer = timers.get(tag);
        if (old != null && !old.finished) old.cancel();
        timers.set(tag, new FlxTimer().start(time, function(t:FlxTimer) done()));
    }

    function fileOk(path:String):Bool
        return NativeFileSystem.exists(Paths.getPath(path));

    function atlasOk(img:String):Bool
        return fileOk('images/' + img + '.png') && fileOk('images/' + img + '.xml');

    function sprite(image:String, x:Float, y:Float):ModchartSprite
    {
        var spr:ModchartSprite = new ModchartSprite(x, y);
        if (image != null) spr.loadGraphic(Paths.image(image));
        return spr;
    }

    function animSprite(image:String, x:Float, y:Float):ModchartSprite
    {
        var spr:ModchartSprite = new ModchartSprite(x, y);
        spr.frames = Paths.getAtlas(image);
        return spr;
    }

    function scaleSprite(spr:FlxSprite, x:Float, y:Float, hitbox:Bool):Void
    {
        spr.scale.set(x, y);
        if (hitbox) spr.updateHitbox();
    }

    function fitToScreen(spr:FlxSprite, overscan:Float = 1):Void
    {
        var w:Int = spr.frameWidth;
        var h:Int = spr.frameHeight;
        if (w <= 0 || h <= 0) return;
        scaleSprite(spr, (FlxG.width / w) * overscan, (FlxG.height / h) * overscan, true);
        spr.screenCenter();
    }

    function behindCharacters(spr:FlxSprite):Void
        game.insert(game.members.indexOf(LuaUtils.getLowestCharacterGroup()), spr);

    function modSetting(name:String, def:Bool):Bool
    {
        var value:Dynamic = LuaUtils.getModSetting(name, Mods.currentModDirectory);
        if (value == null) return def;
        return value == true;
    }

    function lerpNum(a:Float, b:Float, t:Float):Float
        return a + (b - a) * t;

    function clampNum(v:Float, lo:Float, hi:Float):Float
    {
        if (v < lo) return lo;
        if (v > hi) return hi;
        return v;
    }

    function shadersOn():Bool
        return ClientPrefs.data.shaders;
}
