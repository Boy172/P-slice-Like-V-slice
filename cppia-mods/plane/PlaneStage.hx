// Port de plane.hx (originalmente data/stages/plane/script.hx de Nightmare Vision)
// Shaders (.frag) en tuMod/shaders/: week4Combo, blue, advDropShadow y,
// si LIGERO = false, chromaticaberration y mosaic
import backend.ClientPrefs;
import backend.PsychCamera;
import backend.Paths;
import flixel.FlxCamera;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.addons.display.FlxBackdrop;
import flixel.addons.display.FlxRuntimeShader;
import flixel.sound.FlxSound;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxAxes;
import flixel.util.FlxColor;
import flixel.util.FlxTimer;
import objects.Character;
import objects.IAtlas;
import objects.MxAtlas;
import objects.Note;
import openfl.filters.BitmapFilter;
import openfl.filters.ShaderFilter;
import psychlua.CppiaScript;
import psychlua.LuaUtils;
import states.PlayState;

class PlaneDancer
{
	public var atlas:IAtlas; // null = sprite normal
	public var spr:FlxSprite;
	public var left:String;
	public var right:String;
	public var idle:String;
	public var danced:Bool = false;
	public var canDance:Bool = true;
	public var name:String = '';

	public function new(atlas:IAtlas, spr:FlxSprite, left:String, right:String, idle:String)
	{
		this.atlas = atlas;
		this.spr = spr;
		this.left = left;
		this.right = right;
		this.idle = idle;
	}
}

class PlanePiece
{
	public var spr:FlxSprite;
	public var ox:Float;
	public var oy:Float;

	public function new(spr:FlxSprite, ox:Float, oy:Float)
	{
		this.spr = spr;
		this.ox = ox;
		this.oy = oy;
	}
}

class PlaneStep
{
	public var step:Int;
	public var fn:Void->Void;
	public var done:Bool = false;

	public function new(step:Int, fn:Void->Void)
	{
		this.step = step;
		this.fn = fn;
	}
}

class PlaneRim
{
	public var sh:FlxRuntimeShader;
	public var spr:FlxSprite;
	public var atlas:Bool;
	public var lastLeft:Float = -1;
	public var lastTop:Float = -1;
	public var zoom:Float = 0;

	public function new(sh:FlxRuntimeShader, spr:FlxSprite, atlas:Bool)
	{
		this.sh = sh;
		this.spr = spr;
		this.atlas = atlas;
	}
}

class PlaneStage extends CppiaScript
{
	// true = sin filtro de color ni overlays, y solo 1 capa de nubes (mas FPS)
	// false = todo como el original
	static inline var LIGERO:Bool = false;
	// luz de borde en los personajes (shaders/advDropShadow.frag)
	static inline var LUZ:Bool = true;
	static inline var DIR:String = 'backgrounds/week4/';

	var song:String = '';
	var isMilf:Bool = false;
	var isSatin:Bool = false;
	var isAwooga:Bool = false;
	var dark:Bool = false;
	var darkPrefix:String = 'light/';
	var offsetDancers:Bool = false;
	var lowQ:Bool = false;
	var useShaders:Bool = false;

	var wideK:Float = 1.0; // pantalla ancha: el stage esta hecho para 1280x720
	var henchmenMoving:Bool = true;
	var totalElapsed:Float = 0.0;
	var moveEase:Float = 1.0;
	var grp:FlxSprite = null; // posicion del grupo de henchmen del fondo
	var grpItems:Array<PlanePiece> = [];
	var dancers:Array<PlaneDancer> = [];
	var speakersD:PlaneDancer = null;
	var djD:PlaneDancer = null;
	var doods:Array<PlaneDancer> = [];
	var frontD:PlaneDancer = null;
	var frontPlane:FlxSprite = null;
	var bgPlane:FlxSprite = null;
	var intro:IAtlas = null;
	var introSpr:FlxSprite = null;
	var introPlaying:Bool = false;
	var fireworks:Array<IAtlas> = [];
	var canFirework:Bool = true;
	var lastFirework:Int = -1;
	var rims:Array<PlaneRim> = [];
	var queued:Array<PlaneStep> = [];
	var cc:FlxRuntimeShader = null;
	var satOn:Bool = false;
	var madSuffix:Bool = false;
	var countdownReleased:Bool = false;
	var voice:FlxSound = null;

	var sky:FlxSprite;
	var cloudSky:FlxSprite;
	var cloudBack:FlxSprite;
	var cloudFront:FlxSprite;
	var sun:FlxSprite = null;
	var cloud3:FlxSprite = null;
	var overlayLight:FlxSprite = null;
	var overlayDark:FlxSprite = null;
	var skyDupe:FlxSprite;
	var cloudSkyDupe:FlxSprite;
	var cloudBackDupe:FlxSprite;
	var cloudFrontDupe:FlxSprite;
	var flowers:Array<FlxSprite> = [];
	var spotMm:FlxSprite = null;
	var spotBf:FlxSprite = null;
	var blackOverlay:FlxSprite = null;

	// modo "bitch" de M.I.L.F.
	var charCam:PsychCamera = null; // personajes en silueta
	var starCam:PsychCamera = null; // fondo de estrellas
	var black:FlxSprite = null;
	var stars:Array<FlxSprite> = [];
	var colorSh:FlxRuntimeShader = null;
	var hudSh:FlxRuntimeShader = null;
	var glitchSh:FlxRuntimeShader = null;
	var glitch2Sh:FlxRuntimeShader = null;
	var chromaSh:FlxRuntimeShader = null;
	var mosaicSh:FlxRuntimeShader = null;
	var missingShaders:Array<String> = [];
	var hudFilterOn:Bool = false;
	var bitchMode:Bool = false;
	var starAlpha:Float = 0.3;
	var lastStarAlpha:Float = -1.0;
	var starVel:Float = 90;
	var starOffX:Float = 0.0;
	var starOffY:Float = 0.0;
	var starW:Float = 542.0;
	var starH:Float = 557.0;
	var pix:Float = 1.0;
	var chromaVal:Float = 1.0;
	var glitchVal:Float = 0.6;
	var glitchTime:Float = 0.0;
	var hueBlend:Float = 0.0;
	var camSign:Int = 1;
	var stopFireworks:Bool = false;

	// ------------------------------------------------------------ utilidades

	function rgb(r:Int, g:Int, b:Int):FlxColor
		return FlxColor.fromRGB(r, g, b);

	function charIndex():Int
	{
		var idx = -1;
		var groups = [game.gfGroup, game.dadGroup, game.boyfriendGroup];
		for (g in groups)
		{
			var i = game.members.indexOf(g);
			if (i >= 0 && (idx < 0 || i < idx)) idx = i;
		}
		return idx;
	}

	// agrega detras de los personajes
	function back(obj:FlxSprite):Void
	{
		var i = charIndex();
		if (i < 0) add(obj);
		else insert(i, obj);
	}

	function image(name:String, x:Float, y:Float):FlxSprite
	{
		var s = new FlxSprite(x, y);
		s.loadGraphic(Paths.image(DIR + name));
		s.antialiasing = ClientPrefs.data.antialiasing;
		return s;
	}

	function layer(name:String, scroll:Float, grow:Bool):FlxSprite
	{
		var s = image(name, 0, 0);
		s.scrollFactor.set(scroll, scroll);
		s.x = (1280 - s.width) / 2;
		s.y = (720 - s.height) / 2;
		if (grow && wideK > 1.001) s.scale.set(wideK, wideK);
		return s;
	}

	function screenFill(color:FlxColor):FlxSprite
	{
		var s = new FlxSprite(0, 0);
		s.makeGraphic(16, 16, color);
		s.scrollFactor.set(0, 0);
		s.scale.set((FlxG.width * 4) / 16, (FlxG.height * 4) / 16);
		s.updateHitbox();
		s.screenCenter();
		return s;
	}

	function makeCloud(y:Float, sx:Float, sy:Float, scrollX:Float, scrollY:Float, color:FlxColor, alpha:Float, vel:Float, additive:Bool):FlxSprite
	{
		var c = new FlxBackdrop(Paths.image(DIR + 'cloud'), FlxAxes.X);
		c.antialiasing = ClientPrefs.data.antialiasing;
		c.scrollFactor.set(scrollX, scrollY);
		c.y = y;
		c.scale.set(sx, sy);
		if (additive) c.blend = LuaUtils.blendModeFromString('add');
		c.color = color;
		c.alpha = alpha;
		c.velocity.x = vel;
		return c;
	}

	// sprite de Adobe Animate (la misma clase que el motor usa en los personajes)
	function makeAtlas(folder:String, x:Float, y:Float, scale:Float, scrollX:Float, scrollY:Float):IAtlas
	{
		var key = DIR + folder;
		var a:IAtlas = MxAtlas.create(key);
		MxAtlas.loadInto(a, key);
		var s = a.asSprite();
		s.x = x;
		s.y = y;
		s.scale.set(scale, scale);
		s.scrollFactor.set(scrollX, scrollY);
		s.antialiasing = ClientPrefs.data.antialiasing;
		return a;
	}

	function anim(a:IAtlas, name:String, symbol:String, indices:Array<Int>, loop:Bool, fps:Float):Void
		a.addAtlasAnim(name, symbol, indices, fps, loop, false, false);

	function range(from:Int, to:Int):Array<Int>
		return [for (i in from...to) i];

	function after(time:Float, fn:Void->Void):Void
		new FlxTimer().start(time, function(t:FlxTimer) fn());

	// ------------------------------------------------------------ bailarines

	function addDancer(atlas:IAtlas, spr:FlxSprite, left:String, right:String, idle:String):PlaneDancer
	{
		var d = new PlaneDancer(atlas, spr, left, right, idle);
		dancers.push(d);
		return d;
	}

	function playD(d:PlaneDancer, name:String):Void
	{
		if (d == null) return;
		d.name = name;
		if (d.atlas != null)
		{
			d.atlas.playAtlasAnim(name, true, false, 0);
			return;
		}
		d.spr.animation.play(name, true);
		if (name == 'oh' || name == 'oh-loop') d.spr.offset.set(-10, -45);
		else d.spr.offset.set(0, 0);
	}

	function danceAll():Void
	{
		for (d in dancers)
		{
			if (!d.canDance) continue;
			if (d.left != null)
			{
				d.danced = !d.danced;
				playD(d, d.danced ? d.right : d.left);
			}
			else
				playD(d, d.idle);
		}
	}

	function applyGroup():Void
	{
		for (m in grpItems)
		{
			m.spr.x = grp.x + m.ox;
			m.spr.y = grp.y + m.oy;
		}
	}

	function queue(step:Int, fn:Void->Void):Void
		queued.push(new PlaneStep(step, fn));

	function tweenNum(from:Float, to:Float, dur:Float, ease:Float->Float, fn:Float->Void):Void
		FlxTween.num(from, to, dur, {ease: ease}, fn);

	// personajes + plano delantero (los que suben en la intro de Satin)
	function liftables():Array<FlxSprite>
	{
		var list:Array<FlxSprite> = [];
		if (game.dad != null) list.push(game.dad);
		if (game.gf != null) list.push(game.gf);
		if (game.boyfriend != null) list.push(game.boyfriend);
		if (frontPlane != null) list.push(frontPlane);
		if (frontD != null) list.push(frontD.spr);
		return list;
	}

	// personajes + henchmen del frente (los que cambian de tinte)
	function tintables():Array<FlxSprite>
	{
		var list:Array<FlxSprite> = [];
		if (game.gf != null) list.push(game.gf);
		if (game.boyfriend != null) list.push(game.boyfriend);
		if (game.dad != null) list.push(game.dad);
		if (frontD != null) list.push(frontD.spr);
		return list;
	}

	// ------------------------------------------------------------ creacion

	public function onCreate()
	{
		song = PlayState.SONG.song.toLowerCase();
		isMilf = song == 'milf' || song == 'm.i.l.f' || song == 'm.i.l.f.';
		isSatin = song == 'satin panties' || song == 'satin-panties' || song == 'satinpanties';
		isAwooga = song == 'awooga';
		dark = isMilf;
		if (dark) darkPrefix = 'dark/';
		offsetDancers = isSatin || isAwooga;
		henchmenMoving = !offsetDancers;
		lowQ = ClientPrefs.data.lowQuality;
		useShaders = ClientPrefs.data.shaders && !LIGERO;
		wideK = Math.max(Math.max(FlxG.width / 1280, FlxG.height / 720), 1);

		if (useShaders)
		{
			cc = makeShader('week4Combo');
			if (cc == null) game.addTextToDebug('[plane] Falta shaders/week4Combo.frag', FlxColor.RED);
			else
			{
				cc.setFloat('grade', 1.0);
				cc.setFloat('brightness', -0.10);
				cc.setFloat('contrast', 1.15);
				cc.setFloat('saturation', 0.78);
				cc.setFloat('customred', 0.165);
				cc.setFloat('customgreen', 0.09);
				cc.setFloat('customblue', 0.155);
				var list:Array<BitmapFilter> = [new ShaderFilter(cc)];
				game.camGame.filters = list;
			}
		}

		sky = layer(darkPrefix + 'sky', 0.05, true);
		back(sky);

		cloudSky = layer(darkPrefix + 'cloud_sky', 0.225, true);
		cloudSky.y -= cloudSky.height / 2;
		back(cloudSky);

		cloudBack = layer(darkPrefix + 'cloud_back', 0.15, true);
		cloudBack.y -= cloudBack.height / 4;
		if (dark) cloudBack.y -= 100;
		back(cloudBack);

		if (!LIGERO)
			back(makeCloud(120, 3, 2, 0.1, 0.4, rgb(255, 171, 184), 0.2, dark ? 2200 : 3000, true));

		if (!dark)
		{
			sun = layer('sun', 0.125, false);
			sun.y += 50;
			back(sun);
		}

		cloudFront = layer(darkPrefix + 'cloud_front', 0.35, true);
		back(cloudFront);

		if (!lowQ) createBackground();

		// frente del avion
		var fp = makeAtlas('frontPlane', -640, 650, 1, 1, 1);
		anim(fp, 'idle', 'Henchmen/limoDrive', null, true, 20);
		frontPlane = fp.asSprite();
		frontPlane.scale.set(1.5 * wideK, 1);
		back(frontPlane);
		fp.playAtlasAnim('idle', true, false, 0);

		// henchmen del frente
		var fd = makeAtlas('funny doods', 520, -70, 1, 1, 1);
		anim(fd, 'danceLeft', 'HenchmanSpeaker', range(0, 15), false, 24);
		anim(fd, 'danceRight', 'HenchmanSpeaker', range(15, 30), false, 24);
		anim(fd, 'oh', 'HenchmanSpeakerOh', null, false, 24);
		back(fd.asSprite());
		frontD = addDancer(fd, fd.asSprite(), 'danceLeft', 'danceRight', null);

		// nubes delante de los personajes
		add(makeCloud(500, 2.7, 1.7, 0.45, 1, rgb(125, 85, 80), 0.26, 8000, true));
		if (!LIGERO)
		{
			add(makeCloud(700, 3.7, 2.7, 0.45, 1, rgb(115, 39, 30), 0.3, 20005, true));

			if (!dark)
			{
				if (cc != null)
				{
					// el shader hace el blend 'saturation' sin dibujar otra capa
					satOn = true;
					cc.setFloat('satValue', 179 / 255);
					cc.setFloat('satAmount', 0.3);
				}
				else
				{
					overlayLight = screenFill(rgb(255, 255, 255));
					overlayLight.color = rgb(248, 69, 88);
					overlayLight.alpha = 0.3;
					overlayLight.blend = LuaUtils.blendModeFromString('overlay'); // el original usa 'saturation'
					add(overlayLight);
				}
			}
			if (dark || isAwooga)
			{
				overlayDark = screenFill(rgb(255, 255, 255));
				overlayDark.color = rgb(94, 71, 197);
				overlayDark.alpha = dark ? 0.3 : 0.001;
				overlayDark.blend = LuaUtils.blendModeFromString('overlay');
				add(overlayDark);
			}
		}

		danceAll();

		if (isSatin || isAwooga) game.skipCountdown = true;
		if (isAwooga) makeAwoogaFade();
	}

	function createBackground():Void
	{
		grp = new FlxSprite(825, -40); // no se agrega: solo guarda la posicion

		var seat = makeAtlas('henchmen', 0, 0, 0.5, 0.2, 0.175);
		anim(seat, 'idle', 'SpeakerSeatBACK', null, false, 24);
		var speakers = makeAtlas('henchmen', 0, 0, 0.5, 0.2, 0.175);
		anim(speakers, 'idle', 'HenchmenBoomBoxBACK', null, false, 24);
		var dj = makeAtlas('henchmen', 0, 0, 0.75, 0.2, 0.175);
		anim(dj, offsetDancers ? 'danceLeft' : 'danceRight', 'DJHENCHMENIDLE', range(0, 5), false, 24);
		anim(dj, offsetDancers ? 'danceRight' : 'danceLeft', 'DJHENCHMENIDLE', range(5, 10), false, 24);
		anim(dj, 'ending', 'DJHENCHMENENDING', null, false, 24);
		var screen = makeAtlas('henchmen', 0, 0, 0.5, 0.2, 0.175);
		anim(screen, 'idle', 'JUMBOTRON', null, true, 24);

		grpItems.push(new PlanePiece(seat.asSprite(), 75, -70));
		grpItems.push(new PlanePiece(speakers.asSprite(), 0, 0));
		grpItems.push(new PlanePiece(dj.asSprite(), 50, -130));
		grpItems.push(new PlanePiece(screen.asSprite(), 137.5, 65));

		for (m in grpItems) back(m.spr);
		var tinted:Array<FlxSprite> = [seat.asSprite(), speakers.asSprite(), dj.asSprite()];
		for (s in tinted)
			s.color = dark ? rgb(136, 93, 201) : rgb(255, 255, 255);

		seat.playAtlasAnim('idle', true, false, 0);
		screen.playAtlasAnim('idle', true, false, 0);
		speakersD = addDancer(speakers, speakers.asSprite(), null, null, 'idle');
		djD = addDancer(dj, dj.asSprite(), 'danceLeft', 'danceRight', null);

		if (isSatin)
		{
			grp.x -= 45;
			grp.y -= 800;
		}
		applyGroup();

		bgPlane = new FlxSprite(200, 250);
		bgPlane.frames = Paths.getSparrowAtlas(DIR + 'bgPlane');
		bgPlane.animation.addByPrefix('fly', 'BG limo PINK', 20, true);
		bgPlane.animation.play('fly');
		bgPlane.scrollFactor.set(0.3, 0.25);
		bgPlane.color = dark ? rgb(94, 71, 197) : rgb(255, 255, 255);
		bgPlane.antialiasing = ClientPrefs.data.antialiasing;
		back(bgPlane);

		for (i in 0...4)
		{
			var id = ((i + 1) % 2 == 0) ? '2' : '1';
			var dood = new FlxSprite(0, 0);
			dood.frames = Paths.getSparrowAtlas(DIR + 'back henchmen');
			dood.animation.addByIndices(offsetDancers ? 'danceLeft' : 'danceRight', 'HenchmanIdle' + id, range(0, 5), '', 24, false);
			dood.animation.addByIndices(offsetDancers ? 'danceRight' : 'danceLeft', 'HenchmanIdle' + id, range(5, 10), '', 24, false);
			dood.animation.addByPrefix('oh', 'HenchmanOh' + id, 24, false);
			dood.animation.addByIndices('oh-loop', 'HenchmanOh' + id, [2, 3, 4, 5], '', 24, true);
			dood.scrollFactor.set(0.3, 0.25);
			dood.setPosition(200 + 400 + (350 * i), 250 - (id == '1' ? 310 : 360));
			dood.color = dark ? rgb(211, 150, 255) : rgb(255, 150, 173);
			dood.antialiasing = ClientPrefs.data.antialiasing;
			back(dood);
			doods.push(addDancer(null, dood, 'danceLeft', 'danceRight', null));
		}

		if (!dark && !LIGERO)
		{
			cloud3 = makeCloud(150, 2.7, 1.8, 0.2, 0.6, rgb(255, 146, 128), 0.5, 4000, false);
			back(cloud3);
		}

		if (isSatin)
		{
			intro = makeAtlas('henchmen', 450, -200, 1, 1, 1);
			anim(intro, 'intro', 'INTRO', null, false, 24);
			introSpr = intro.asSprite();
			introSpr.color = rgb(235, 188, 207);
			introSpr.visible = false;
			back(introSpr);
		}

		if (isMilf)
		{
			for (i in 0...4)
			{
				var fw = makeAtlas('fireworks', 221 + (500 * i), 878, 1.5, 0.3, 0.3);
				anim(fw, 'start', 'Firework TrailEnd', null, false, 24);
				for (n in 1...5) anim(fw, 'fw' + n, 'FWEXPLOSION_' + n, null, false, 24);
				anim(fw, 'mom', 'MMEXPLOSION', null, false, 24);
				anim(fw, 'bf', 'BFEXPLOSION', null, false, 24);
				var fs = fw.asSprite();
				fs.visible = false;
				back(fs);
				fireworks.push(fw);
			}
		}
	}

	// copias oscuras del fondo para el atardecer de Awooga
	function dupe(original:FlxSprite, name:String):FlxSprite
	{
		var s = image('dark/' + name, original.x, original.y);
		s.scale.set(original.scale.x, original.scale.y);
		s.scrollFactor.set(original.scrollFactor.x, original.scrollFactor.y);
		s.alpha = 0.001;
		insert(game.members.indexOf(original) + 1, s);
		return s;
	}

	function makeAwoogaFade():Void
	{
		skyDupe = dupe(sky, 'sky');
		skyDupe.y -= 300;
		cloudSkyDupe = dupe(cloudSky, 'cloud_sky');
		cloudBackDupe = dupe(cloudBack, 'cloud_back');
		cloudFrontDupe = dupe(cloudFront, 'cloud_front');
	}

	// ------------------------------------------------------------ despues de crear

	function charCamX():Float
		return game.boyfriend.getMidpoint().x - 100 - game.boyfriend.cameraPosition[0] + game.boyfriendCameraOffset[0];

	function charCamY():Float
		return game.boyfriend.getMidpoint().y - 100 + game.boyfriend.cameraPosition[1] + game.boyfriendCameraOffset[1];

	function snapCam(x:Float, y:Float):Void
	{
		game.isCameraOnForcedPos = true;
		game.camFollow.setPosition(x, y);
		FlxG.camera.snapToTarget();
	}

	public function onCreatePost()
	{
		if (lowQ) return;

		if (isSatin)
		{
			snapCam(charCamX() - 380, charCamY() - 600);
			for (o in liftables()) o.y += 450;
			FlxG.camera.zoom = 1.8;
			game.camGame.visible = false;
			game.camHUD.alpha = 0;
			setupSatin();
		}

		if (isAwooga)
		{
			setupAwooga();
			queue(1280, function() game.camGame.alpha = 0);
		}
		if (song == 'high') queue(1024, function() game.camGame.alpha = 0);

		game.modManager.setValue('drunk', -0.15, -1);

		var tint = dark ? rgb(160, 111, 163) : rgb(209, 153, 176);
		for (c in tintables()) c.color = tint;

		if (LUZ && ClientPrefs.data.shaders) setupRims();
		if (isMilf) setupBitch();
	}

	// ------------------------------------------------------------ modo bitch

	function makeShader(name:String):FlxRuntimeShader
	{
		if (!ClientPrefs.data.shaders) return null;
		if (!game.initLuaShader(name))
		{
			missingShaders.push(name);
			return null;
		}
		return game.createRuntimeShader(name);
	}

	function sf(sh:FlxRuntimeShader, name:String, v:Float):Void
		if (sh != null) sh.setFloat(name, v);

	function filters(list:Array<FlxRuntimeShader>):Array<BitmapFilter>
	{
		var out:Array<BitmapFilter> = [];
		for (sh in list)
			if (sh != null) out.push(new ShaderFilter(sh));
		return out;
	}

	function makeStar():FlxSprite
	{
		var s = new FlxSprite(0, 0);
		s.frames = Paths.getSparrowAtlas(DIR + 'stars');
		s.animation.addByPrefix('idle', 'PATTERN', 24, true);
		s.animation.play('idle');
		s.scale.set(0.5, 0.5);
		s.updateHitbox();
		s.color = rgb(255, 50, 230);
		s.alpha = starAlpha;
		return s;
	}

	function setupBitch():Void
	{
		// dos camaras extra entre camGame y camHUD
		starCam = new PsychCamera(0, 0, FlxG.width, FlxG.height, 1);
		starCam.bgColor = 0;
		starCam.visible = false;
		charCam = new PsychCamera(0, 0, FlxG.width, FlxG.height, 1);
		charCam.bgColor = 0;
		charCam.visible = false;
		FlxG.cameras.add(starCam, false);
		FlxG.cameras.add(charCam, false);
		var hudIndex = FlxG.game.getChildIndex(game.camHUD.flashSprite);
		FlxG.game.setChildIndex(starCam.flashSprite, hudIndex);
		FlxG.game.setChildIndex(charCam.flashSprite, hudIndex + 1);

		// negro que tapa el stage
		black = screenFill(rgb(0, 0, 0));
		black.alpha = 0.0001;
		black.visible = false;
		black.cameras = [game.camGame];
		add(black);

		// estrellas en mosaico
		var first = makeStar();
		if (first.width >= 1) starW = first.width;
		if (first.height >= 1) starH = first.height;
		var cols = Math.ceil(FlxG.width / starW) + 2;
		var rows = Math.ceil(FlxG.height / starH) + 2;
		for (r in 0...rows)
		{
			for (c in 0...cols)
			{
				var s = (r == 0 && c == 0) ? first : makeStar();
				s.x = (c - 1) * starW;
				s.y = (r - 1) * starH;
				s.cameras = [starCam];
				add(s);
				stars.push(s);
			}
		}

		colorSh = makeShader('week4Combo');
		sf(colorSh, 'dist', 0.125);
		sf(colorSh, 'intensity', 1.0);
		sf(colorSh, 'red', 0.0);
		sf(colorSh, 'green', 0.0);
		sf(colorSh, 'blue', 0.0);
		sf(colorSh, 'red2', 1.0);
		sf(colorSh, 'green2', 50 / 255);
		sf(colorSh, 'blue2', 230 / 255);

		hudSh = makeShader('blue');
		sf(hudSh, 'hue', 1.7);
		sf(hudSh, 'hueBlend', 0.0);
		sf(hudSh, 'pix', 0.0001);

		var starSh:FlxRuntimeShader = null;
		if (!LIGERO)
		{
			starSh = makeShader('week4Combo'); // barrel + glitch
			sf(starSh, 'dis1', -0.5);
			sf(starSh, 'GlitchAmount', 0.6);
			sf(colorSh, 'GlitchAmount', 0.6);
			glitchSh = starSh;
			glitch2Sh = colorSh; // dos colores + glitch en una pasada
			chromaSh = makeShader('chromaticaberration');
			sf(chromaSh, 'distortValue', 1.0);
			mosaicSh = makeShader('mosaic');
			if (mosaicSh != null) mosaicSh.setFloatArray('uBlocksize', [15.0, 15.0]);
		}

		starCam.filters = filters([starSh, chromaSh, mosaicSh]);
		charCam.filters = filters([colorSh, chromaSh]);

		if (missingShaders.length > 0)
			game.addTextToDebug('[plane] Falta el shader: ' + missingShaders.join(', '), FlxColor.RED);

		queueBitch();
	}

	function setHue(v:Float):Void
	{
		hueBlend = v;
		if (hudSh == null) return;
		if (!hudFilterOn) // el filtro del HUD solo se activa cuando se usa
		{
			hudFilterOn = true;
			game.camHUD.filters = filters([hudSh]);
		}
		hudSh.setFloat('hueBlend', v);
	}

	function tweenHue(to:Float):Void
		tweenNum(hueBlend, to, 0.3, FlxEase.linear, function(v:Float) setHue(v));

	// mueve camFollow al punto de un personaje (0 = bf, 1 = dad)
	function snapFocus(who:Int, dx:Float, dy:Float):Void
	{
		var p = game.getCameraFocusPoint(who);
		snapCam(p.x + dx, p.y + dy);
		p.put();
	}

	function tweenFocus(who:Int, dx:Float, dy:Float, time:Float, ease:Float->Float, done:Void->Void):Void
	{
		var p = game.getCameraFocusPoint(who);
		FlxTween.tween(game.camFollow, {x: p.x + dx, y: p.y + dy}, time, {
			ease: ease,
			onComplete: function(t:FlxTween) if (done != null) done()
		});
		p.put();
	}

	function showBitchCams():Void
	{
		bitchMode = true;
		black.visible = true;
		starCam.visible = true;
		charCam.visible = true;
	}

	function queueBitch():Void
	{
		queue(1196, function()
		{
			black.visible = true;
			FlxTween.tween(black, {alpha: 1}, 0.1);
		});

		queue(1200, function()
		{
			showBitchCams();
			game.camGame.visible = false;
			var both:Array<FlxCamera> = [charCam, game.camGame];
			game.dad.cameras = both;
			game.boyfriend.cameras = both;
			setHue(2.0);
			game.camGame.zoom = 0.9;
			game.defaultCamZoom = 0.9;
			snapFocus(1, -175, 20);
			game.camZoomingMult = 1.4;
			game.camHUD.flash(rgb(255, 50, 230));
			game.uiGroup.alpha = 0;
			game.boyfriend.visible = false;
		});

		queue(1264, function()
		{
			game.boyfriend.visible = true;
			game.dad.visible = false;
			snapFocus(0, 325, 20);
		});

		queue(1311, function()
		{
			bitchMode = false;
			FlxTween.cancelTweensOf(game);
			FlxTween.cancelTweensOf(charCam);
			tweenHue(0.0);
			game.dad.visible = true;
			game.dad.alpha = 0;
			FlxTween.tween(game.dad, {alpha: 1}, 0.3);
			game.camGame.visible = true;
			FlxTween.tween(game.camGame, {angle: 0}, 0.2, {ease: FlxEase.circOut});
			FlxTween.tween(black, {alpha: 0.001}, 0.3, {startDelay: 0.1});
			FlxTween.tween(charCam, {alpha: 0.001}, 0.3);
			FlxTween.tween(starCam, {alpha: 0.001}, 0.3);
			game.cameraSpeed = 3;
			FlxTween.tween(game, {defaultCamZoom: 0.645}, 0.3, {ease: FlxEase.bounceOut});
			tweenFocus(0, -250, -75, 0.075, FlxEase.backOut, null);
		});

		queue(1323, function()
		{
			game.cameraSpeed = 1;
			FlxTween.tween(game, {defaultCamZoom: 0.725}, 0.4, {ease: FlxEase.backIn});
			FlxTween.tween(black, {alpha: 1}, 0.4);
		});

		queue(1328, function()
		{
			showBitchCams();
			FlxTween.tween(charCam, {alpha: 1}, 0.4);
			FlxTween.tween(starCam, {alpha: 1}, 0.4);
			tweenHue(3.0);
			starVel = 150;
			FlxTween.cancelTweensOf(game);
			game.defaultCamZoom = 0.4;
		});

		queue(1584, function()
		{
			bitchMode = false;
			starVel = 90;
			FlxTween.tween(game.camGame, {angle: 0}, 0.2, {ease: FlxEase.circOut});
			FlxTween.tween(black, {alpha: 0.001}, 0.3, {startDelay: 0.1, onComplete: function(t:FlxTween) black.visible = false});
			FlxTween.tween(charCam, {alpha: 0.001}, 0.3, {onComplete: function(t:FlxTween) charCam.visible = false});
			FlxTween.tween(starCam, {alpha: 0.001}, 0.3, {onComplete: function(t:FlxTween) starCam.visible = false});
			tweenHue(0.5);
			game.uiGroup.alpha = 1;
			FlxTween.tween(game, {defaultCamZoom: 0.675}, 0.25, {ease: FlxEase.bounceOut});
			tweenFocus(1, 0, 0, 0.3, FlxEase.bounceOut, function() game.isCameraOnForcedPos = false);
		});

		// final de M.I.L.F.
		queue(2060, function()
		{
			stopFireworks = true;
			for (a in fireworks)
			{
				FlxTween.cancelTweensOf(a.asSprite());
				a.asSprite().visible = false;
			}
		});

		queue(2092, function()
		{
			if (fireworks.length < 2) return;
			finalFirework(fireworks[0], 'mom');
			finalFirework(fireworks[fireworks.length - 1], 'bf');
		});

		queue(2096, function()
		{
			game.defaultCamZoom = 0.615;
			game.camFollow.y -= 85;
			FlxTween.tween(game.camHUD, {alpha: 0}, 1);
		});
	}

	function finalFirework(a:IAtlas, explosion:String):Void
	{
		var s = a.asSprite();
		s.x -= 150;
		s.y = 878;
		s.color = rgb(255, 255, 255);
		s.visible = true;
		a.playAtlasAnim('start', true, false, 0);
		after(5 / 24, function() FlxTween.tween(s, {y: 3}, 0.5));
		after(1.1, function() a.playAtlasAnim(explosion, true, false, 0));
	}

	// golpe de camara cada 4 pasos
	function camHit(lowZoom:Float, highZoom:Float, shake:Float, cancelTarget:FlxCamera):Void
	{
		camSign *= -1;
		FlxTween.cancelTweensOf(cancelTarget);
		game.camGame.angle = 5 * camSign;
		FlxTween.tween(game.camGame, {angle: 0}, 0.2, {ease: FlxEase.circOut});
		FlxTween.cancelTweensOf(game);
		game.defaultCamZoom = lowZoom;
		game.camGame.zoom = lowZoom;
		FlxTween.tween(game, {defaultCamZoom: highZoom}, 0.3, {ease: FlxEase.quadOut});
		starCam.shake(shake, 0.2);
		charCam.shake(shake, 0.2);
	}

	function mix(a:Float, b:Float, t:Float):Float
		return a + (b - a) * t;

	function updateBitch(elapsed:Float):Void
	{
		if (bitchMode)
		{
			var k = Math.min(elapsed * 6, 1);
			var k2 = Math.min(elapsed * 2.5, 1);
			starAlpha = mix(starAlpha, ClientPrefs.data.flashing ? 0 : 0.8, k);
			glitchTime += elapsed * 0.8;
			if (chromaSh != null)
			{
				chromaVal = mix(chromaVal, 0, k2);
				chromaSh.setFloat('iTime', glitchTime);
				chromaSh.setFloat('distortValue', chromaVal);
			}
			glitchVal = mix(glitchVal, 0, k2);
			sf(glitchSh, 'iTime', glitchTime);
			sf(glitchSh, 'GlitchAmount', glitchVal);
			sf(glitch2Sh, 'iTime', glitchTime);
			sf(glitch2Sh, 'GlitchAmount', glitchVal * 0.3);
			if (mosaicSh != null)
			{
				pix = mix(pix, 1, k);
				mosaicSh.setFloatArray('uBlocksize', [pix, pix]);
			}
		}

		if (starCam.visible)
		{
			starOffX = (starOffX + starVel * elapsed) % starW;
			starOffY = (starOffY + starVel * elapsed) % starH;
			starCam.scroll.x = -starOffX;
			starCam.scroll.y = -starOffY;
			if (Math.abs(starAlpha - lastStarAlpha) > 0.004)
			{
				lastStarAlpha = starAlpha;
				for (m in stars) m.alpha = starAlpha;
			}
		}
	}

	// ------------------------------------------------------------ luz de borde

	function addRim(spr:FlxSprite, isAtlas:Bool, color:FlxColor):Void
	{
		if (spr == null) return;
		var sh = makeShader('advDropShadow');
		if (sh == null) return; // falta shaders/advDropShadow.frag

		// el .frag necesita todos sus valores: en 0 se veria negro
		var same:Array<Float> = [1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1];
		var zero:Array<Float> = [0, 0, 0, 0];
		sh.setFloatArray('baseMult', same);
		sh.setFloatArray('hollowMult', same);
		sh.setFloatArray('baseOff', zero);
		sh.setFloatArray('hollowOff', zero);
		for (i in 0...3)
		{
			sh.setFloatArray('mult' + i, same);
			sh.setFloatArray('off' + i, zero);
			sh.setFloatArray('lay' + i, [0.0, 0.0, 1.0, 0.0]);
		}
		sh.setFloatArray('base', [-1.0, 1000.0, 0.0]);
		sh.setFloat('useLum', 1);
		sh.setFloat('stackMode', 0);
		sh.setFloatArray('bounds', [-10.0, -10.0, 10.0, 10.0]);
		sh.setFloat('rotated', 0);
		sh.setFloatArray('sprScale', [1.0, 1.0]);

		// capa 0: color sumado al borde de arriba (angulo 90, 10 px, umbral 0.1)
		sh.setFloatArray('lay0', [0.0, -10.0, 0.1, 20.0]);
		sh.setFloatArray('layStr', [1.0, 0.0, 0.0]);
		colorRim(sh, color);

		spr.shader = sh;
		rims.push(new PlaneRim(sh, spr, isAtlas));
	}

	function colorRim(sh:FlxRuntimeShader, color:FlxColor):Void
		sh.setFloatArray('off0', [color.redFloat, color.greenFloat, color.blueFloat, 0.0]);

	function updateRims():Void
	{
		for (r in rims)
		{
			if (r.atlas)
			{
				// en Texture Atlas la distancia va segun el zoom de la camara
				var z = game.camGame.zoom;
				if (z != r.zoom && z > 0)
				{
					r.zoom = z;
					r.sh.setFloatArray('sprScale', [1 / z, 1 / z]);
				}
			}
			else
			{
				var fr = r.spr.frame;
				if (fr == null) continue;
				var left:Float = fr.uv.left;
				var top:Float = fr.uv.top;
				if (left != r.lastLeft || top != r.lastTop)
				{
					r.lastLeft = left;
					r.lastTop = top;
					r.sh.setFloatArray('bounds', [left, top, fr.uv.right, fr.uv.bottom]);
					r.sh.setFloat('rotated', fr.angle == ANGLE_0 ? 0 : 1);
				}
			}
		}
	}

	// solo los atlas nuevos (MxAtlas) tienen render texture
	function renderTexture(spr:FlxSprite):Void
	{
		if (Std.isOfType(spr, MxAtlas)) (cast spr : MxAtlas).useRenderTexture = true;
	}

	function setupRims():Void
	{
		var color = dark ? rgb(255, 255, 255) : rgb(255, 85, 0);
		var chars:Array<Character> = [game.gf, game.boyfriend, game.dad];
		for (c in chars)
		{
			if (c == null) continue;
			if (c.isAnimateAtlas) renderTexture(c.atlas.asSprite());
			addRim(c, c.isAnimateAtlas, color);
		}
		if (frontD != null)
		{
			renderTexture(frontD.spr);
			addRim(frontD.spr, true, color);
		}
		if (introSpr != null)
		{
			renderTexture(introSpr);
			addRim(introSpr, true, rgb(255, 85, 0));
		}
	}

	// ------------------------------------------------------------ Satin Panties

	function setupSatin():Void
	{
		queue(744, function()
		{
			playD(djD, 'ending');
			game.dad.playAnim('fail', true);
			game.dad.specialAnim = true;
			if (game.gf != null)
			{
				game.gf.playAnim('fail', true);
				game.gf.specialAnim = true;
			}
			for (d in dancers)
			{
				if (d == speakersD) continue;
				d.canDance = false;
				if (d != djD) playD(d, 'oh');
			}
			tweenNum(1, 0, 1.5, FlxEase.linear, function(v:Float)
			{
				moveEase = v;
				if (v <= 0)
				{
					henchmenMoving = false;
					FlxTween.tween(grp, {x: 730, y: 70}, 2, {ease: FlxEase.quartInOut});
				}
			});
		});

		queue(760, function()
		{
			FlxTween.tween(game.camHUD, {alpha: 0.1}, 1);
			game.isCameraOnForcedPos = true;
			FlxTween.tween(game, {defaultCamZoom: 1.2}, 2);
			FlxTween.tween(game.camFollow, {x: 2100, y: -1000}, 2);
			for (d in doods) FlxTween.tween(d.spr, {alpha: 0.3}, 1.3);
		});

		queue(810, function()
		{
			game.dad.idleSuffix = '-mad';
			game.dad.recalculateDanceIdle();
			madSuffix = true;
			if (game.gf != null)
			{
				game.gf.playAnim('mad', true);
				game.gf.specialAnim = true;
				game.gf.skipDance = true;
			}
		});

		queue(830, function()
		{
			for (d in doods) FlxTween.tween(d.spr, {alpha: 1}, 1.3);
			game.boyfriend.playAnim('laugh', true);
			game.boyfriend.specialAnim = true;
			FlxTween.tween(game.camFollow, {x: charCamX() - 150, y: charCamY() - 70}, 3, {ease: FlxEase.backInOut});
			FlxTween.tween(game, {defaultCamZoom: 0.75}, 3, {ease: FlxEase.backOut});
		});

		queue(860, function() FlxTween.tween(game.camHUD, {alpha: 1}, 1));

		queue(885, function()
		{
			if (game.gf != null)
			{
				game.gf.playAnim('end', true);
				game.gf.specialAnim = true;
				game.gf.skipDance = false;
			}
		});
	}

	// ------------------------------------------------------------ Awooga

	function setupAwooga():Void
	{
		snapCam(charCamX() - 180, charCamY() - 350);
		FlxG.camera.zoom = 1.3;
		game.camGame.visible = false;
		henchmenMoving = false;

		// el avion de fondo y sus henchmen empiezan fuera de pantalla
		var movers:Array<FlxSprite> = [bgPlane];
		for (d in doods) movers.push(d.spr);
		for (m in movers) m.x += 1400;
		grp.y -= 500;
		applyGroup();

		blackOverlay = screenFill(rgb(0, 0, 0));
		blackOverlay.alpha = 0;
		add(blackOverlay);

		spotMm = image('awooga_flair/spotlightmm', 230, -300);
		spotBf = image('awooga_flair/spotlightbf', 1470, -300);
		var spots:Array<FlxSprite> = [spotMm, spotBf];
		for (s in spots)
		{
			s.blend = LuaUtils.blendModeFromString('add');
			s.scale.set(2.2, 2.2);
			s.alpha = 0;
			add(s);
		}

		var data:Array<Array<Float>> = [[50, 150, 1], [110, 550, 1.1], [350, 195, 1.2], [620, 435, 1], [770, 535, 0.95], [1170, 95, 0.95]];
		for (f in data)
		{
			var flower = image('awooga_flair/flowers' + FlxG.random.int(1, 4), f[0], f[1]);
			flower.cameras = [game.camHUD];
			flower.scale.set(f[2], f[2]);
			flower.blend = LuaUtils.blendModeFromString('add');
			flower.angularVelocity = FlxG.random.int(10, 30) * (FlxG.random.bool(50) ? 1 : -1);
			flower.alpha = 0;
			insert(game.members.indexOf(game.uiGroup), flower); // detras del HUD y las notas
			flowers.push(flower);
		}

		queue(128, function()
		{
			for (m in movers) FlxTween.tween(m, {x: m.x - 1400}, 5, {ease: FlxEase.quadOut});
			FlxTween.tween(grp, {x: 825, y: -40}, 4, {
				ease: FlxEase.quadIn,
				onComplete: function(t:FlxTween)
				{
					totalElapsed = 0;
					tweenNum(0.2, 1.0, 1.5, FlxEase.quintOut, function(v:Float) moveEase = v);
					henchmenMoving = true;
				}
			});
			if (!dark) awoogaSunset();
		});

		queue(384, lightsOn);
		queue(512, lightsOff);
		queue(1024, lightsOn);
		queue(1160, lightsOff);
	}

	function tweenCC(name:String, from:Float, to:Float, dur:Float):Void
	{
		if (cc == null) return;
		tweenNum(from, to, dur, FlxEase.quintOut, function(v:Float) cc.setFloat(name, v));
	}

	function lightsOn():Void
	{
		for (f in flowers) FlxTween.tween(f, {alpha: 1}, 5);
		var spots:Array<FlxSprite> = [spotBf, spotMm];
		for (s in spots) FlxTween.tween(s, {alpha: 0.95}, 4.5);
		FlxTween.tween(blackOverlay, {alpha: 0.3}, 3.5);
		tweenCC('brightness', -0.10, -0.3, 1.5);
		tweenCC('contrast', 1.15, 1.3, 1.5);
		tweenCC('saturation', 0.78, 0.6, 1.5);
		tweenCC('customred', 0.165, 0.18, 1.5);
		tweenCC('customgreen', 0.09, 0.04, 1.5);
		tweenCC('customblue', 0.155, 0.2, 1.5);
	}

	function lightsOff():Void
	{
		for (f in flowers) FlxTween.tween(f, {alpha: 0}, 1.8);
		var spots:Array<FlxSprite> = [spotBf, spotMm];
		for (s in spots) FlxTween.tween(s, {alpha: 0}, 3);
		FlxTween.tween(blackOverlay, {alpha: 0}, 4);
		tweenCC('brightness', -0.3, -0.10, 2.5);
		tweenCC('contrast', 1.3, 1.15, 2.5);
		tweenCC('saturation', 0.6, 0.78, 2.5);
		tweenCC('customred', 0.18, 0.165, 2.5);
		tweenCC('customgreen', 0.04, 0.09, 2.5);
		tweenCC('customblue', 0.2, 0.155, 2.5);
	}

	function awoogaSunset():Void
	{
		var FADE:Float = 100;
		var dupes:Array<FlxSprite> = [cloudSkyDupe, cloudBackDupe, cloudFrontDupe];
		for (s in dupes) FlxTween.tween(s, {alpha: 1}, FADE);
		FlxTween.tween(skyDupe, {alpha: 1, y: sky.y}, FADE * 1.5);
		FlxTween.tween(sky, {alpha: 0}, FADE);
		var clouds:Array<FlxSprite> = [cloudSky, cloudBack, cloudFront];
		for (s in clouds) FlxTween.tween(s, {alpha: 0}, FADE / 2, {startDelay: FADE / 3});

		if (satOn) tweenNum(0.3, 0.0, FADE / 2, FlxEase.linear, function(v:Float) cc.setFloat('satAmount', v));
		if (overlayLight != null) FlxTween.tween(overlayLight, {alpha: 0}, FADE / 2);
		if (overlayDark != null) FlxTween.tween(overlayDark, {alpha: 0.3}, FADE / 2, {startDelay: FADE / 4});
		if (sun != null) FlxTween.tween(sun, {alpha: 0, y: sun.y + sun.height}, FADE / 1.5);
		if (cloud3 != null) FlxTween.tween(cloud3, {alpha: 0}, FADE / 4);

		for (d in doods) FlxTween.color(d.spr, FADE, rgb(255, 150, 173), rgb(211, 150, 255));
		for (m in grpItems) FlxTween.color(m.spr, FADE, rgb(255, 255, 255), rgb(136, 93, 201));
		for (c in tintables()) FlxTween.color(c, FADE, rgb(209, 153, 176), rgb(160, 111, 163));
		FlxTween.color(bgPlane, FADE, rgb(255, 255, 255), rgb(94, 71, 197));

		// el rim light pasa de naranja a blanco
		tweenNum(0, 1, FADE, FlxEase.linear, function(t:Float)
		{
			var c = rgb(255, Std.int(85 + 170 * t), Std.int(255 * t));
			for (r in rims) colorRim(r.sh, c);
		});
	}

	// ------------------------------------------------------------ cancion

	public function onStartCountdown():Dynamic
	{
		if ((isSatin || isAwooga) && !countdownReleased)
		{
			countdownReleased = true;
			after(0.9, function() game.startCountdown());
			return LuaUtils.Function_Stop;
		}
		return LuaUtils.Function_Continue;
	}

	public function onCountdownTick(tick:Dynamic, counter:Int)
		danceAll();

	public function onBeatHit()
	{
		danceAll();
		if (isMilf && !lowQ) launchFirework();
		if (bitchMode)
		{
			starAlpha = 1.0;
			pix = 6;
			glitchVal = 0.45;
			chromaVal = 3;
		}
	}

	function launchFirework():Void
	{
		if (stopFireworks || !canFirework || fireworks.length < 2) return;
		canFirework = false;
		var pick = lastFirework;
		while (pick == lastFirework) pick = FlxG.random.int(0, fireworks.length - 1);
		lastFirework = pick;

		var choice = FlxG.random.int(0, 3);
		var colors = [rgb(194, 75, 153), rgb(0, 255, 255), rgb(18, 250, 5), rgb(249, 57, 63)];
		var a = fireworks[pick];
		var s = a.asSprite();
		s.visible = true;
		s.color = colors[choice];
		s.y = 878;
		a.playAtlasAnim('start', true, false, 0);

		after(5 / 24, function() if (!stopFireworks) FlxTween.tween(s, {y: 3}, 0.5));
		after(1.1, function()
		{
			if (stopFireworks) return;
			a.playAtlasAnim('fw' + (choice + 1), true, false, 0);
			after(0.3, function() canFirework = true);
			after(1.0, function() if (!stopFireworks) s.visible = false);
		});
	}

	public function onStepHit()
	{
		var step:Int = @:privateAccess game.curStep;
		for (q in queued)
		{
			if (!q.done && step >= q.step)
			{
				q.done = true;
				q.fn();
			}
		}
		if (starCam == null) return;

		if (step >= 1200 && step < 1263 && (step - 1200) % 4 == 0)
			camHit(0.525, 0.65, 0.005, charCam);
		if (step >= 1264 && step < 1311 && (step - 1264) % 4 == 0)
			camHit(0.6125, 0.7125, 0.00325, game.camGame);
	}

	public function onSongStart()
	{
		if (lowQ) return;

		if (isSatin)
		{
			introSpr.visible = true;
			introPlaying = true;
			intro.playAtlasAnim('intro', true, false, 0);

			FlxTween.tween(game.camFollow, {y: charCamY() - 1200}, 3.6, {ease: FlxEase.quadOut});
			FlxTween.tween(game.camGame, {zoom: 0.785}, 4, {ease: FlxEase.quadOut});
			FlxTween.tween(introSpr, {y: introSpr.y - 500}, 2, {ease: FlxEase.quintOut, startDelay: 1});

			game.camGame.visible = true;
			game.camGame.flash(rgb(0, 0, 0), 5);

			after(7.5, function() FlxTween.tween(game.camHUD, {alpha: 1}, 1.5));

			// frame 185 de la animacion INTRO (24 fps)
			after(185 / 24, satinTakeOff);
		}

		if (isAwooga)
		{
			henchmenMoving = false;
			game.camGame.visible = true;
			game.camGame.flash(rgb(0, 0, 0), 5);
			FlxTween.tween(game.camGame, {zoom: 0.775}, 2.8, {ease: FlxEase.quadOut});
		}
	}

	function satinTakeOff():Void
	{
		FlxTween.tween(introSpr, {y: introSpr.y - 900}, 2, {
			ease: FlxEase.backIn,
			onComplete: function(t:FlxTween)
			{
				FlxTween.tween(grp, {x: 825, y: -40}, 2.4, {
					ease: FlxEase.quadIn,
					onComplete: function(t2:FlxTween)
					{
						henchmenMoving = true;
						tweenNum(0.7, 1.0, 1.5, FlxEase.linear, function(v:Float) moveEase = v);
					}
				});
			}
		});
		for (o in liftables()) FlxTween.tween(o, {y: o.y - 450}, 1.5, {ease: FlxEase.circOut});
		FlxTween.tween(game.camGame, {zoom: 0.6}, 1.5, {ease: FlxEase.backInOut});
		FlxTween.tween(game.camFollow, {y: game.camFollow.y + 450}, 1.7, {
			ease: FlxEase.circOut,
			onComplete: function(t:FlxTween) game.isCameraOnForcedPos = false
		});
	}

	// ------------------------------------------------------------ update

	public function onUpdate(elapsed:Float)
	{
		if (grp != null)
		{
			if (henchmenMoving)
			{
				totalElapsed += elapsed * moveEase;
				var f1 = ((Math.sin(totalElapsed) / 2) * moveEase) + 1;
				var f2 = (Math.sin(totalElapsed * 2) * -1.5 * moveEase) + 1;
				var k = Math.min(elapsed * 5, 1);
				grp.x += ((200 + (625 * f1)) - grp.x) * k;
				grp.y += ((30 + (-70 * f2)) - grp.y) * k;
			}
			applyGroup();
		}

		if (starCam != null) updateBitch(elapsed);

		// los henchmen de fondo repiten "oh-loop" al terminar "oh"
		for (d in doods)
			if (d.name == 'oh' && d.spr.animation.finished) playD(d, 'oh-loop');

		if (introPlaying && intro.isAtlasAnimFinished())
		{
			introPlaying = false;
			introSpr.visible = false;
		}
	}

	public function onUpdatePost(elapsed:Float)
	{
		// la camara de personajes copia a camGame
		if (charCam != null && charCam.visible)
		{
			charCam.scroll.x = game.camGame.scroll.x;
			charCam.scroll.y = game.camGame.scroll.y;
			charCam.zoom = game.camGame.zoom;
			charCam.angle = game.camGame.angle;
		}
		updateRims();
	}

	// Satin Panties: desde el paso 810 el oponente canta con "-mad"
	public function opponentNoteHitPre(note:Note)
	{
		if (!madSuffix) return;
		var sing = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'][note.noteData];
		if (sing != null && game.dad.hasAnimation(sing + '-mad')) note.animSuffix = '-mad';
	}

	// ------------------------------------------------------------ game over

	public function onGameOverStart()
	{
		after(0.2, function()
		{
			if (FlxG.sound.music != null) FlxTween.tween(FlxG.sound.music, {volume: 0.5}, 0.2);
			voice = FlxG.sound.play(Paths.sound("gameoverlines/kick'n'scratch/ks_line_" + FlxG.random.int(1, 7)));
			if (voice != null)
				voice.onComplete = function()
				{
					if (FlxG.sound.music != null) FlxTween.tween(FlxG.sound.music, {volume: 1}, 0.2);
				};
		});
	}

	public function onGameOverConfirm(retry:Bool)
	{
		if (voice != null) voice.stop();
		if (FlxG.sound.music != null)
		{
			FlxTween.cancelTweensOf(FlxG.sound.music);
			FlxG.sound.music.volume = 1;
		}
	}
}
