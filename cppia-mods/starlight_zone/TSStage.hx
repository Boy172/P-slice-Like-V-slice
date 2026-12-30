import backend.ClientPrefs;
import backend.CoolUtil;
import backend.Paths;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.display.FlxRuntimeShader;
import flixel.math.FlxPoint;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.tweens.FlxTween.FlxTweenType;
import flixel.util.FlxColor;
import openfl.display.BlendMode;
import openfl.filters.ShaderFilter;
import psychlua.LuaUtils;
import psychlua.ModchartAnimateSprite;
import psychlua.ModchartSprite;

typedef TSColorTween =
{
    var from:Float;
    var to:Float;
    var time:Float;
    var t:Float;
}

// Starlight Zone (antes stages/starlight_zone.lua).
class TSStage extends TSBase
{
    static var DIR:String = 'backgrounds/exe/too-slow/';
    static var STATIC_OVERSCAN:Float = 1.2;

    var intro:Bool = true;
    var staticCounter:Bool = false;
    var countdownReleased:Bool = false;
    var jumpscares:Bool = true;
    var shakeLock:Bool = false;
    var uiShakeLock:Bool = false;
    var totalElapsed:Float = 0;
    var camFollowPos:Float = 0;

    var cc:Map<String, Float> = new Map<String, Float>();
    var ccTweens:Map<String, TSColorTween> = new Map<String, TSColorTween>();
    var ccShader:FlxRuntimeShader = null;
    var floorShader:FlxRuntimeShader = null;
    var heatShader:FlxRuntimeShader = null;

    var art:Map<String, ModchartSprite> = new Map<String, ModchartSprite>();
    var uiJumpscare:ModchartAnimateSprite = null;

    function still(tag:String, image:String, x:Float, y:Float, scroll:Float, front:Bool):ModchartSprite
    {
        var spr:ModchartSprite = sprite(DIR + image, x, y);
        spr.scrollFactor.set(scroll, scroll);
        place(tag, spr, front);
        return spr;
    }

    function place(tag:String, spr:ModchartSprite, front:Bool):Void
    {
        art.set(tag, spr);
        if (front) add(spr); else behindCharacters(spr);
    }

    function atlas(tag:String, x:Float, y:Float, prefix:String, scale:Float, front:Bool):Void
    {
        var spr:ModchartSprite = animSprite(DIR + 'tooslowbgassets', x, y);
        spr.animation.addByPrefix('idle', prefix, 24, true);
        spr.playAnim('idle');
        if (scale != 1) scaleSprite(spr, scale, scale, false);
        place(tag, spr, front);
    }

    function createShader(name:String):FlxRuntimeShader
        return game.createRuntimeShader(name);

    public function onCreate():Void
    {
        jumpscares = modSetting('jumpscares', true);
        game.camZooming = true;
        game.defaultCamZoom = intro ? 0.75 : 0.45;
        game.skipCountdown = true;
        setupCameraShader();

        // Fondo detras de los personajes.
        still('sky', '10', -1500, -1000, 0.1, false);
        still('moon', '13', 130, -500, 0.1, false);
        still('bg1', '9', -1300, -900, 0.3, false);
        still('mountain', '8', -1300, -1200, 0.4, false);
        still('road', '7', -1210, 200, 1, false);
        still('lights', '6', -120, -730, 1, false);
        still('lightoverlay', '5', 95, -920, 1, false).blend = BlendMode.ADD;

        var low:Bool = ClientPrefs.data.lowQuality;
        if (!low)
        {
            atlas('poster', 430, -10, 'sonicposterloop', 1, false);
            atlas('chicken', 1150, -300, 'chickencorpse', 1, false);
        }
        still('thing', '4', -520, 220, 1, false);
        if (!low) atlas('shadow', -540, 340, 'shadowcorpse', 1.1, false);
        still('floorshadow', '11', -1350, 200, 1, false).blend = BlendMode.MULTIPLY;
        if (!low) atlas('penguin', 1820, 400, 'penguincorpse', 1, false);

        // Elementos delante de los personajes.
        if (!low) atlas('bird', 640, 900, 'birdcorpse', 0.7, true);
        var lightIntro:ModchartSprite = still('lightIntro', '12', -350, -600, 1, true);
        lightIntro.alpha = 0.5;
        lightIntro.blend = BlendMode.ADD;
        still('shit1', '2', -970, 250, 1, true);
        still('shit2', '3', 1500, 380, 1, true);
        still('fog', '1', -1210, -190, 1, true).scrollFactor.set(1.1, 1);
        still('fg', '0', -1210, 600, 1.2, true);

        var black:ModchartSprite = new ModchartSprite(-1280, -720);
        black.makeGraphic(FlxG.width * 3, FlxG.height * 3, FlxColor.BLACK);
        black.scrollFactor.set(0, 0);
        place('blackOverlay', black, true);

        // Camaras HUD y overlay.
        var vignette:ModchartSprite = sprite('UI/game/HUD/vignette', 0, 0);
        vignette.cameras = [game.camHUD];
        fitToScreen(vignette);
        vignette.color = CoolUtil.colorFromString('2E373B');
        vignette.alpha = 0.7;
        place('hudVignette', vignette, true);

        if (jumpscares)
        {
            var xeno:ModchartSprite = sprite(DIR + 'xenojumpscare', 0, 0);
            xeno.cameras = [game.camHUD];
            fitToScreen(xeno);
            xeno.visible = false;
            place('xenoAhh', xeno, true);
        }

        var hudBlack:ModchartSprite = new ModchartSprite(0, 0);
        hudBlack.makeGraphic(FlxG.width, FlxG.height, FlxColor.BLACK);
        hudBlack.cameras = [game.camHUD];
        hudBlack.alpha = 0;
        place('hudBlack', hudBlack, true);

        if (ClientPrefs.data.flashing)
        {
            var noise:ModchartSprite = animSprite(DIR + 'tooslow_Static', 0, 0);
            noise.animation.addByPrefix('idle', 'staticexport', 24, true);
            noise.playAnim('idle');
            fitToScreen(noise, STATIC_OVERSCAN);
            noise.cameras = [game.camHUD];
            noise.alpha = 0;
            place('staticEvil', noise, true);
        }

        if (jumpscares && fileOk('images/characters/xenophanes/Animation.json') && fileOk('images/characters/xenophanes/spritemap1.json'))
        {
            var s:Float = 0.8 * (FlxG.height / 720);
            var cx:Float = 865;
            var cy:Float = 520;
            uiJumpscare = new ModchartAnimateSprite(FlxG.width / 2 - cx * s, FlxG.height / 2 - cy * s + 48);
            Paths.loadAnimateAtlas(uiJumpscare, 'characters/xenophanes');
            uiJumpscare.anim.addBySymbol('ahh', 'JumpscareUI', 24, false);
            uiJumpscare.scale.set(s, s);
            uiJumpscare.cameras = [game.camOther];
            uiJumpscare.visible = false;
            add(uiJumpscare);
        }

        for (tag in silhouettes()) art.get(tag).color = FlxColor.BLACK;
        if (shadersOn())
        {
            floorShader = createShader('3D Floor');
            art.get('mountain').shader = floorShader;
            heatShader = createShader('heat');
            art.get('fog').shader = heatShader;
        }

        var fog:ModchartSprite = art.get('fog');
        tween('fogAlpha', fog, {alpha: 0.65}, 10, {type: FlxTweenType.PINGPONG, ease: FlxEase.cubeInOut});
        fog.x = -1220;
        tween('fogX', fog, {x: -1240}, 30, {type: FlxTweenType.PINGPONG, ease: FlxEase.cubeInOut});
    }

    function silhouettes():Array<String>
    {
        var list:Array<String> = ['mountain', 'fog', 'shit1', 'shit2', 'fg', 'bg1', 'lights'];
        if (!ClientPrefs.data.lowQuality)
        {
            list.push('chicken');
            list.push('penguin');
            list.push('bird');
            list.push('poster');
        }
        return list;
    }

    function setupCameraShader():Void
    {
        cc.set('brightness', -0.1);
        cc.set('contrast', 1.1);
        cc.set('saturation', 0.6);
        cc.set('customred', 0.05);
        cc.set('customgreen', 0.05);
        cc.set('customblue', 0.1);
        if (!shadersOn()) return;
        ccShader = createShader('colorcorrection');
        game.camGame.filters = [new ShaderFilter(ccShader)];
        for (name in cc.keys()) ccShader.setFloat(name, cc.get(name));
    }

    function tweenCC(name:String, to:Float, time:Float):Void
        ccTweens.set(name, {from: cc.get(name), to: to, time: time, t: 0.0});

    function setCC(name:String, value:Float):Void
    {
        cc.set(name, value);
        if (ccShader != null) ccShader.setFloat(name, value);
    }

    function updateCC(elapsed:Float):Void
    {
        var done:Array<String> = [];
        for (name in ccTweens.keys())
        {
            var tw:TSColorTween = ccTweens.get(name);
            tw.t += elapsed;
            if (tw.t >= tw.time)
            {
                setCC(name, tw.to);
                done.push(name);
            }
            else setCC(name, lerpNum(tw.from, tw.to, tw.t / tw.time));
        }
        for (name in done) ccTweens.remove(name);
    }

    public function onCreatePost():Void
    {
        game.camZooming = true;
        game.camGame.zoom = game.defaultCamZoom;
        game.iconP2.changeIcon('xenoback');
        playIfExists(game.dad, 'idle-alt', false);
        game.dad.specialAnim = true;
        var tint:FlxColor = CoolUtil.colorFromString('695C59');
        game.boyfriend.color = tint;
        if (game.gf != null) game.gf.color = tint;
        if (intro)
        {
            game.isCameraOnForcedPos = true;
            game.camFollow.x = 550;
            game.camFollow.y = -3900;
            game.camGame.snapToTarget();
            camFollowPos = 550;
        }
    }

    function playIfExists(char:objects.Character, anim:String, forced:Bool):Void
    {
        if (char != null && char.hasAnimation(anim)) char.playAnim(anim, forced);
    }

    public function onStartCountdown():Dynamic
    {
        if (!countdownReleased)
        {
            countdownReleased = true;
            timer('startDelay', 1.3, function() game.startCountdown());
            return LuaUtils.Function_Stop;
        }
        return LuaUtils.Function_Continue;
    }

    public function onSongStart():Void
    {
        game.camZooming = true;
        if (intro)
        {
            var mid:FlxPoint = game.boyfriend.getMidpoint();
            var targetY:Float = mid.y - 100 + game.boyfriend.cameraPosition[1] + game.boyfriendCameraOffset[1];
            mid.put();
            tween('introCamY', game.camFollow, {y: targetY}, 8, {ease: FlxEase.expoInOut, startDelay: 2.2});
            tween('introZoom', game, {defaultCamZoom: 0.7}, 9.5, {ease: FlxEase.cubeInOut});
            tween('introBlack', art.get('blackOverlay'), {alpha: 0}, 6.4, {ease: FlxEase.cubeOut});
        }
    }

    public function onUpdate(elapsed:Float):Void
    {
        if (shakeLock || uiShakeLock)
        {
            game.camGame.stopShake();
            game.camHUD.stopShake();
        }
        camFollowPos = lerpNum(camFollowPos, game.camFollow.x, clampNum(elapsed * 3, 0, 1));
        var skewPos:Float = 0.05 * ((camFollowPos - 625) * 0.014);
        totalElapsed -= elapsed;
        if (floorShader != null) floorShader.setFloat('curveX', -0.05 + (skewPos * 0.3));
        if (heatShader != null)
        {
            heatShader.setFloat('iTime', totalElapsed * 0.2);
            heatShader.setFloat('force', 1.0);
        }
        updateCC(elapsed);
        art.get('lightIntro').alpha = (art.get('lightoverlay').alpha * art.get('floorshadow').alpha) * 0.5;
        var noise:ModchartSprite = art.get('staticEvil');
        if (noise != null) noise.alpha = staticCounter ? 0.1 + (Math.random() * 0.2) : 0;
    }

    public function onStepHit():Void
    {
        var step:Int = 0;
        @:privateAccess step = game.curStep;
        art.get('lightoverlay').alpha = 1 - (Math.random() * FlxG.random.int(0, 1));
        var black:ModchartSprite = art.get('blackOverlay');
        if (step == 48)
            tween('blackStep48', black, {alpha: 1}, 0.25, {ease: FlxEase.linear});
        else if (step == 52)
            tween('blackStep52', black, {alpha: 0}, 2.4, {ease: FlxEase.linear});
        else if (step == 2628)
        {
            stopTween('introBlack');
            stopTween('blackStep48');
            stopTween('blackStep52');
            black.alpha = 1;
        }
    }

    function refitStatic():Void
    {
        var noise:ModchartSprite = art.get('staticEvil');
        if (noise != null) fitToScreen(noise, STATIC_OVERSCAN);
    }

    function soundIfExists(name:String, volume:Float):Void
    {
        if (fileOk('sounds/' + name + '.ogg')) FlxG.sound.play(Paths.sound(name), volume);
    }

    function tweenOpponentVolume(value:Float, time:Float, delay:Float):Void
        tween('opponentVolume', game.opponentVocals, {volume: value}, time, {ease: FlxEase.linear, startDelay: delay});

    function colorToWhite(tag:String, spr:FlxSprite):Void
    {
        if (spr == null) return;
        var current:FlxColor = spr.color;
        current.alphaFloat = spr.alpha;
        stopTween(tag);
        tweens.set(tag, FlxTween.color(spr, 0.5, current, FlxColor.WHITE, {ease: FlxEase.quadOut}));
    }

    function songEvent(cue:String):Void
    {
        switch (cue)
        {
            case 'Intro_cam':
                game.isCameraOnForcedPos = false;
            case 'cameraZoom1':
                game.isCameraOnForcedPos = true;
                game.defaultCamZoom += -0.1;
                tween('camFollow', game.camFollow, {x: game.dad.x + 150, y: game.dad.y + 185}, 4.5, {ease: FlxEase.quadOut, startDelay: 1.5});
                tween('camZoom', game, {defaultCamZoom: game.defaultCamZoom + 0.12}, 4.5, {ease: FlxEase.quadIn, startDelay: 1.5});
            case 'xeno_turn':
                playIfExists(game.dad, 'turn', true);
                game.dad.specialAnim = true;
                if (!jumpscares)
                {
                    tween('hudBlack', art.get('hudBlack'), {alpha: 1}, 1.2, {ease: FlxEase.linear});
                    tweenOpponentVolume(0.3, 1.2, 0);
                }
            case 'xeno_jumpscare':
                if (jumpscares)
                {
                    shakeLock = true;
                    playIfExists(game.dad, 'jumpscare', true);
                    game.dad.specialAnim = true;
                    if (uiJumpscare != null)
                    {
                        uiJumpscare.visible = true;
                        uiJumpscare.playAnim('ahh', true);
                    }
                }
            case 'scary medias':
                shakeLock = false;
                game.defaultCamZoom += -0.05;
                for (tag in silhouettes()) colorToWhite('scary_' + tag, art.get(tag));
                colorToWhite('scary_boyfriend', game.boyfriend);
                colorToWhite('scary_gf', game.gf);
                tween('floorshadowFade', art.get('floorshadow'), {alpha: 0}, 0.5, {ease: FlxEase.quadOut});
                tweenCC('saturation', 1.0, 0.5);
                tweenCC('brightness', -0.1, 0.5);
                tweenCC('contrast', 1.0, 0.5);
                tweenCC('customred', 0.1, 0.5);
                tweenCC('customgreen', 0.1, 0.5);
                tweenCC('customblue', 0.1, 0.5);
                tween('health', game, {health: 1}, 1.5, {ease: FlxEase.expoOut});
                game.iconP2.changeIcon('dxeno');
                playIfExists(game.boyfriend, 'scared', true);
                game.boyfriend.specialAnim = true;
                if (!jumpscares)
                {
                    tween('hudBlack', art.get('hudBlack'), {alpha: 0}, 1.2, {ease: FlxEase.linear, startDelay: 1});
                    tweenOpponentVolume(1, 1.2, 0.8);
                }
                if (game.gf != null) game.gf.idleSuffix = '-DIE';
            case 'cameraAmy1':
                tween('camFollow', game.camFollow, {x: game.boyfriend.x - 100}, 0.2, {ease: FlxEase.quadOut});
            case 'cameraFree':
                game.isCameraOnForcedPos = false;
                game.defaultCamZoom = 0.65;
            case 'lock_in':
                game.defaultCamZoom += 0.15;
                tweenCC('saturation', 0.6, 0.5);
                tweenCC('brightness', -0.1, 0.5);
                tweenCC('contrast', 1.1, 0.5);
                tweenCC('customred', 0.05, 0.5);
                tweenCC('customgreen', 0.05, 0.5);
                tweenCC('customblue', 0.1, 0.5);
            case 'static':
                if (ClientPrefs.data.flashing)
                {
                    refitStatic();
                    staticCounter = true;
                    soundIfExists('tooslow_static', 0.25);
                    timer('staticOff', 0.15, function() staticCounter = false);
                }
            case 'lock_out':
                tweenCC('saturation', 1.0, 0.5);
                tweenCC('brightness', -0.1, 0.5);
                tweenCC('contrast', 1.0, 0.5);
                tweenCC('customred', 0.1, 0.5);
                tweenCC('customgreen', 0.1, 0.5);
                tweenCC('customblue', 0.1, 0.5);
                game.defaultCamZoom += -0.225;
            case 'cutscene_didy':
                playIfExists(game.dad, 'dialogue', true);
                game.dad.specialAnim = true;
                timer('amyDialogue', 2.3, function()
                {
                    playIfExists(game.boyfriend, 'dialogue', true);
                    game.boyfriend.specialAnim = true;
                });
            case 'ui_jumpscare':
                if (jumpscares)
                {
                    uiShakeLock = true;
                    refitStatic();
                    staticCounter = true;
                    var xeno:ModchartSprite = art.get('xenoAhh');
                    if (xeno != null) xeno.visible = true;
                    soundIfExists('xenojumpscare', 0.25);
                    timer('uiJumpscareOff', 0.4, function()
                    {
                        staticCounter = false;
                        uiShakeLock = false;
                        if (xeno != null) xeno.visible = false;
                    });
                }
        }
    }

    public function onEvent(name:String, value1:String, value2:String):Void
    {
        if (name == 'Song Events' && value1 == 'TooSlow') songEvent(value2);
    }
}
