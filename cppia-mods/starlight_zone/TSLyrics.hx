import backend.ClientPrefs;
import backend.CoolUtil;
import backend.Paths;
import flixel.FlxG;
import flixel.text.FlxText;
import flixel.text.FlxText.FlxTextAlign;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.tweens.FlxEase;
import flixel.util.FlxAxes;
import flixel.util.FlxColor;
import psychlua.ModchartSprite;

typedef TSLyric =
{
    var step:Int;
    var text:String;
    var color:String;
    var skip:Bool;
}

// Subtitulos (antes lyrics.lua). El tiempo esta en steps.
class TSLyrics extends TSBase
{
    static var FONT:String = 'Sonic Advanced 2.ttf';
    static var TWEEN_TIME:Float = 0.15;
    static var DIDDY_OFFSET:Float = 4;

    var lyrics:Array<TSLyric> = null;
    var nextLyric:Int = 0;
    var ogY:Float = 0;
    var markH:Int = 5;
    var label:FlxText = null;
    var mark:ModchartSprite = null;

    function line(step:Int, text:String, color:String, skip:Bool):Void
        lyrics.push({step: step, text: text, color: color, skip: skip});

    public function onCreatePost():Void
    {
        lyrics = [];
        line(425, 'Oh Sonic!', '82D9FF', false);
        line(440, 'You scared me!', '82D9FF', false);
        line(464, '', '82D9FF', false);
        line(1622, '*MIERDA iNCOMPRENDIBLE*', 'FF9717', false);
        line(1736, 'Uh...', '82D9FF', false);
        line(1744, 'Uh... What?', '82D9FF', true);
        line(1760, '', '82D9FF', false);
        ogY = game.healthBar.y + (ClientPrefs.data.downScroll ? 65 : -65);

        mark = new ModchartSprite(0, 0);
        mark.makeGraphic(1, 1, FlxColor.BLACK);
        mark.cameras = [game.camOther];
        add(mark);

        label = new FlxText(0, ogY, 0, '', 16);
        label.setFormat(Paths.font('vcr.ttf'), 42, FlxColor.WHITE, FlxTextAlign.CENTER, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
        if (fileOk('fonts/' + FONT)) label.font = Paths.font(FONT);
        label.borderSize = 2.5;
        label.scrollFactor.set();
        label.screenCenter(FlxAxes.X);
        label.cameras = [game.camOther];
        add(label);
    }

    function applyLyric(l:TSLyric):Void
    {
        label.text = StringTools.replace(l.text, "'", '');
        label.color = CoolUtil.colorFromString(l.color);
        label.screenCenter(FlxAxes.X);
        var w:Float = label.width + 20;
        markH = Std.int(label.height + 5);
        scaleSprite(mark, w, markH, true);
        mark.x = (FlxG.width / 2) - (w / 2);
    }

    public function onStepHit():Void
    {
        if (label == null) return;
        var step:Int = 0;
        @:privateAccess step = game.curStep;
        while (nextLyric < lyrics.length && step >= lyrics[nextLyric].step)
        {
            var l:TSLyric = lyrics[nextLyric];
            nextLyric++;
            if (l.skip) applyLyric(l); else changeTo(l);
        }
    }

    function changeTo(l:TSLyric):Void
    {
        tween('outY', label, {y: ogY + 10}, TWEEN_TIME * 0.5, {ease: FlxEase.cubeIn});
        tween('outA', label, {alpha: 0}, TWEEN_TIME * 0.5, {ease: FlxEase.cubeIn});
        timer('apply', TWEEN_TIME * 0.5, function()
        {
            applyLyric(l);
            if (l.text != '')
            {
                label.y = ogY - 10;
                tween('inY', label, {y: ogY}, TWEEN_TIME, {ease: FlxEase.cubeOut});
                tween('inA', label, {alpha: 1}, TWEEN_TIME, {ease: FlxEase.cubeOut});
            }
        });
    }

    public function onUpdate(elapsed:Float):Void
    {
        if (label == null) return;
        mark.y = ((label.y + (label.height / 2)) - (markH / 2)) + DIDDY_OFFSET;
        mark.alpha = label.alpha * 0.5;
    }

    public function onGameOverStart():Void
    {
        if (label == null) return;
        mark.visible = false;
        label.visible = false;
    }
}
