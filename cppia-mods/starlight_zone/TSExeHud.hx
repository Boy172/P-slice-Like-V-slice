import backend.ClientPrefs;
import backend.Conductor;
import backend.CoolUtil;
import backend.Paths;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.text.FlxText.FlxTextAlign;
import flixel.text.FlxText.FlxTextBorderStyle;
import flixel.tweens.FlxEase;
import flixel.util.FlxColor;
import objects.Note;
import openfl.display.BlendMode;
import psychlua.ModchartSprite;

// HUD de Sonic.exe (antes exe_hud.lua).
class TSExeHud extends TSBase
{
    static var UI:String = 'UI/game/exe/ui/';
    static var FONT:String = 'Sonic Advanced 2.ttf';

    var active:Bool = false;
    var zeroScore:Int = 0;
    var curRating:String = 'N/A';
    var clockAngle:Float = 0;
    var clockTuah:Int = 0;
    var hasFont:Bool = false;

    var barSonic:ModchartSprite;
    var barOverlay:ModchartSprite;
    var scoreGraphic:ModchartSprite;
    var missGraphic:ModchartSprite;
    var accGraphic:ModchartSprite;
    var clock:ModchartSprite;
    var timeGraphic:ModchartSprite;
    var clockStick:ModchartSprite;
    var centerRef:ModchartSprite;
    var chud:ModchartSprite;

    var scoreA:FlxText;
    var scoreB:FlxText;
    var missA:FlxText;
    var missB:FlxText;
    var accA:FlxText;
    var accB:FlxText;
    var timeShadow:FlxText;
    var timeText:FlxText;
    var ratingLabel:FlxText;
    var comboLabel:FlxText;

    var lastRating:String = null;
    var lastScoreRed:Int = -1;

    function hudSprite(image:String, scaleX:Float, scaleY:Float, multiply:Bool, front:Bool):ModchartSprite
    {
        var spr:ModchartSprite = sprite(image == null ? null : UI + image, 0, 0);
        spr.cameras = [game.camHUD];
        scaleSprite(spr, scaleX, scaleY, false);
        if (multiply) spr.blend = BlendMode.MULTIPLY;
        if (front) add(spr); else behindCharacters(spr);
        return spr;
    }

    function hudText(text:String, size:Int, color:FlxColor, align:FlxTextAlign, border:Float):FlxText
    {
        var label:FlxText = new FlxText(0, 0, 0, text, 16);
        label.setFormat(Paths.font('vcr.ttf'), size, color, align, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
        if (hasFont) label.font = Paths.font(FONT);
        label.borderSize = border;
        label.scrollFactor.set();
        label.cameras = [game.camHUD];
        add(label);
        return label;
    }

    function createHud():Void
    {
        if (ClientPrefs.data.hideHud) return;
        var needed:Array<String> = ['bar overlay', 'ExeHealthbar', 'score', 'misses', 'acc', 'clock', 'Time', 'stick', 'gradient'];
        for (name in needed)
            if (!fileOk('images/' + UI + name + '.png')) return;
        hasFont = fileOk('fonts/' + FONT);
        active = true;

        barSonic = hudSprite('ExeHealthbar', 0.671, 0.671, false, false);
        barOverlay = hudSprite('bar overlay', 1, 1, true, true);
        scaleSprite(barOverlay, 43, 0.7, true);

        scoreGraphic = hudSprite('score', 0.65, 0.65, false, true);
        scoreB = hudText('99999', 28, FlxColor.BLACK, FlxTextAlign.LEFT, 2);
        scoreA = hudText('99999', 28, FlxColor.WHITE, FlxTextAlign.LEFT, 2);
        missGraphic = hudSprite('misses', 0.65, 0.65, false, true);
        missB = hudText('99999', 28, FlxColor.BLACK, FlxTextAlign.LEFT, 2);
        missA = hudText('99999', 28, FlxColor.WHITE, FlxTextAlign.LEFT, 2);
        accGraphic = hudSprite('acc', 0.65, 0.65, false, true);
        accB = hudText('99999', 28, FlxColor.BLACK, FlxTextAlign.LEFT, 2);
        accA = hudText('99999', 28, FlxColor.WHITE, FlxTextAlign.LEFT, 2);

        clock = hudSprite('clock', 0.8, 0.8, false, true);
        clock.angle = -6;
        timeGraphic = hudSprite('Time', 0.7, 0.7, false, true);
        timeShadow = hudText('99999', 50, FlxColor.BLACK, FlxTextAlign.CENTER, 3);
        timeText = hudText('99999', 50, FlxColor.WHITE, FlxTextAlign.CENTER, 3);
        clockStick = hudSprite('stick', 0.8, 0.8, false, true);
        clockStick.origin.x = clockStick.width / 2;
        clockStick.origin.y = clockStick.height;
        centerRef = hudSprite(null, 1, 1, false, true);
        centerRef.makeGraphic(1, 1, FlxColor.BLACK);
        ratingLabel = hudText('DIDY', 50, FlxColor.WHITE, FlxTextAlign.CENTER, 4);
        ratingLabel.y = FlxG.height / 1.2;
        ratingLabel.x = -200;
        comboLabel = hudText('DIDY', 30, FlxColor.WHITE, FlxTextAlign.CENTER, 4);
        comboLabel.y = (FlxG.height / 1.2) + 50;
        comboLabel.x = 30;
        chud = hudSprite('gradient', 1, 1, true, true);
    }

    public function onCreatePost():Void
    {
        createHud();
        if (!active) return;
        game.scoreTxt.visible = false;
        game.healthBar.bg.visible = false;
        game.timeBar.visible = false;
        @:privateAccess game.timeTxt.visible = false;
        game.showRating = false;
        game.showComboNum = false;

        var showClock:Bool = ClientPrefs.data.timeBarType != 'Disabled';
        clockStick.visible = showClock;
        timeGraphic.visible = showClock;
        clock.visible = showClock;
        timeShadow.visible = showClock;
        timeText.visible = showClock;
    }

    function setText(label:FlxText, value:String):Void
    {
        if (label.text != value) label.text = value;
    }

    public function onUpdate(elapsed:Float):Void
    {
        if (!active) return;
        var hx:Float = game.healthBar.x;
        var hy:Float = game.healthBar.y;
        clock.angle = lerpNum(clock.angle, clockAngle, clampNum(elapsed * 5, 0, 1));
        barOverlay.setPosition(hx, hy);
        barSonic.setPosition(hx - 187, hy - 50);
        scoreGraphic.setPosition(hx + 30, hy + 37);
        scoreA.setPosition(hx + 120, hy + 32);
        scoreB.setPosition(hx + 122.5, hy + 34.5);
        missGraphic.setPosition(hx + 200, hy + 37);
        missA.setPosition(hx + 290, hy + 32);
        missB.setPosition(hx + 292.5, hy + 34.5);
        accGraphic.setPosition(hx + 330, hy + 37);
        accA.setPosition(hx + 460, hy + 32);
        accB.setPosition(hx + 462.5, hy + 34.5);

        var timeY:Float = 0;
        var timeAlpha:Float = 1;
        var timeString:String = '';
        @:privateAccess
        {
            timeY = game.timeTxt.y;
            timeAlpha = game.timeTxt.alpha;
            timeString = game.timeTxt.text + "''";
        }
        var clockX:Float = (FlxG.width / 2) - (clock.width / 2);
        var clockY:Float = timeY + (ClientPrefs.data.downScroll ? -130 : -10);
        clock.setPosition(clockX, clockY);
        timeGraphic.setPosition(clockX + 25, clockY + 17);
        setText(timeText, timeString);
        setText(timeShadow, timeString);
        var tx:Float = (FlxG.width / 2) - (timeText.width / 2);
        var ty:Float = clockY + 47;
        timeText.setPosition(tx, ty);
        timeShadow.setPosition(tx + 4, ty + 4);
        clockStick.setPosition(clockX + 61, clockY + 40);
        timeGraphic.alpha = timeAlpha;
        timeText.alpha = timeAlpha;
        timeShadow.alpha = timeAlpha;
        clock.alpha = timeAlpha;
        clockStick.alpha = timeAlpha;
        clockStick.angle = Conductor.songPosition / 50;

        var score:Int = game.songScore;
        setText(scoreA, Std.string(score));
        setText(scoreB, Std.string(score));
        var misses:String = Std.string(game.songMisses);
        setText(missA, misses);
        setText(missB, misses);
        var acc:String = 'N/A';
        if (game.ratingFC != null && game.ratingFC != '')
            acc = (Math.floor(game.ratingPercent * 10000) / 100) + '% - (' + game.ratingFC + ')';
        setText(accA, acc);
        setText(accB, acc);

        var red:Int = (zeroScore == 0 && score <= 0) ? 1 : 0;
        if (red != lastScoreRed)
        {
            lastScoreRed = red;
            var color:FlxColor = red == 1 ? FlxColor.fromRGB(255, 0, 0) : FlxColor.WHITE;
            scoreGraphic.color = color;
            scoreA.color = color;
        }

        var ratingText:String = curRating.toUpperCase();
        var chudHex:String = 'B7FF59';
        if (curRating == 'epic' || curRating == 'perfect')
        {
            ratingText = 'BADASS!!!';
            chudHex = 'D461BF';
        }
        else if (curRating == 'sick')
        {
            ratingText = 'COOL!!';
            chudHex = 'C23AD6';
        }
        else if (curRating == 'good')
        {
            ratingText = 'GOOD!';
            chudHex = '59FFD0';
        }
        if (lastRating != ratingText)
        {
            lastRating = ratingText;
            ratingLabel.text = ratingText;
            chud.color = CoolUtil.colorFromString(chudHex);
        }
        var rx:Float = ratingLabel.x;
        var ry:Float = ratingLabel.y;
        var rw:Float = ratingLabel.width;
        var rh:Float = ratingLabel.height;
        chud.setPosition(rx - 2, ry + 14);
        scaleSprite(chud, rw * 0.5, 1.2, false);
        scaleSprite(centerRef, rw + 1, rh / 1.5, true);
        centerRef.setPosition(rx - 2, ry + 13);
        comboLabel.x = rx;
        setText(comboLabel, Std.string(game.combo));
        clockAngle = clockTuah == 0 ? -6 : 6;
    }

    public function goodNoteHit(note:Note):Void
    {
        if (!active || note.isSustainNote) return;
        if (note.rating != null && note.rating != '' && note.rating != 'unknown') curRating = note.rating;
        chud.alpha = 0;
        tween('chudIn', chud, {alpha: 1}, 1, {ease: FlxEase.expoOut});
        stopTween('ratingOut');
        tween('ratingIn', ratingLabel, {x: 30}, 1, {ease: FlxEase.expoOut});
        tween('ratingOut', ratingLabel, {x: -200}, 1, {ease: FlxEase.quadIn, startDelay: 1});
    }

    public function onBeatHit():Void
    {
        if (!active) return;
        var beat:Int = 0;
        @:privateAccess beat = game.curBeat;
        zeroScore = zeroScore > 0 ? 0 : 1;
        if (beat % 2 == 0) clockTuah = clockTuah > 0 ? 0 : 1;
    }
}
