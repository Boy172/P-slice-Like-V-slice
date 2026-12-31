// Port de dsHud.hx (DsStandardHud, DsSongCredits y DsComboPopups)
import backend.ClientPrefs;
import backend.Conductor;
import backend.Paths;
import flixel.FlxG;
import flixel.FlxSprite;
import flixel.graphics.FlxGraphic;
import flixel.text.FlxText;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import flixel.util.FlxColor;
import objects.Note;
import psychlua.CppiaScript;
import psychlua.LuaUtils;

class DsHud extends CppiaScript
{
	static inline var ROOT:String = 'gameplay/general/dsides/';

	var titles:Array<Array<String>> = [
		['high-dsides', 'HIGH', 'FriedFrick & theWAHbox'],
		['awooga-dsides', 'AWOOGA', 'Biddle3 & Cloverderus'],
		['satin-panties-dsides', 'SATIN PANTIES', 'Wrathstetic ft. XYY'],
		['milf-dsides', 'M.I.L.F.', 'PurpleKav & XYY']
	];
	var ratingNames:Array<String> = ['sick', 'good', 'bad', 'shit'];

	var frame:FlxSprite;
	var barL:FlxSprite;
	var barR:FlxSprite;
	var score:FlxText;
	var back:FlxSprite;
	var tTitle:FlxText;
	var tArtist:FlxText;
	var rating:FlxSprite;
	var digits:Array<FlxSprite> = [];
	var gRating:Array<FlxGraphic> = []; // imagenes ya cargadas
	var gNum:Array<FlxGraphic> = [];
	var curRating:Int = -1;
	var curDigit:Array<Int> = [-1, -1, -1, -1];
	var usados:Int = 3;

	var barX:Float = 0;
	var barY:Float = 0;
	var centro:Float = 0;
	var hudA:Float = 1;
	var lastA:Float = -1;
	var lastHealth:Float = -1;

	var credX:{x:Float} = {x: -500};
	var credTween:FlxTween = null;
	var lastCred:Float = -500;

	var lastText:String = '';
	var lastScore:Int = -1;
	var lastMiss:Int = -1;
	var textWait:Float = 0;

	var popT:Float = -1; // segundos desde el ultimo golpe (-1 = nada que animar)
	var popFade:Float = 0;
	var popScaled:Bool = true;

	var quitado:Bool = false;
	var oldPopUp:Bool = true;
	var oldZoom:Bool = true;

	function setupHud(o:FlxSprite):Void
	{
		o.scrollFactor.set(0, 0);
		o.cameras = [game.camHUD];
		o.antialiasing = ClientPrefs.data.antialiasing;
		o.active = false;
	}

	function hud(o:FlxSprite):Void
	{
		setupHud(o);
		add(o);
	}

	function bajoIconos(o:FlxSprite):Void
	{
		setupHud(o);
		insert(game.members.indexOf(game.uiGroup), o);
	}

	function barra(color:Int):FlxSprite
	{
		var s = new FlxSprite(barX, barY);
		s.makeGraphic(1, 1, color);
		s.origin.set(0, 0); // asi solo hay que cambiar scale.x
		s.scale.set(1, 18);
		bajoIconos(s);
		return s;
	}

	// el motor crea popups y rebota su scoreTxt en cada golpe aunque esten ocultos
	function apagarPopups():Void
	{
		if (quitado) return;
		quitado = true;
		oldPopUp = ClientPrefs.data.popUpRating;
		oldZoom = ClientPrefs.data.scoreZoom;
		ClientPrefs.data.popUpRating = false;
		ClientPrefs.data.scoreZoom = false;
	}

	function restaurarOpciones():Void
	{
		if (!quitado) return;
		quitado = false;
		ClientPrefs.data.popUpRating = oldPopUp;
		ClientPrefs.data.scoreZoom = oldZoom;
	}

	public function onCreatePost()
	{
		game.healthBar.visible = false;
		game.scoreTxt.visible = false;
		game.showRating = false;
		game.showCombo = false;
		game.showComboNum = false;
		game.updateScoreText = function() {};
		apagarPopups();

		// splashes sin RGB (asi no se crea un shader nuevo en cada golpe)
		for (n in game.unspawnNotes) n.noteSplashData.useRGBShader = false;

		barX = (FlxG.width - 600) / 2;
		barY = FlxG.height * (ClientPrefs.data.downScroll ? 0.11 : 0.89);

		barL = barra(0xFFFA6955); // rival
		barR = barra(0xFFE455D8); // jugador
		frame = new FlxSprite(barX - 10, barY - 10);
		frame.loadGraphic(Paths.image(ROOT + 'healthBar'));
		bajoIconos(frame);

		score = new FlxText((FlxG.width - 900) / 2, barY + 30, 900, '', 24);
		score.setFormat(Paths.font('ds-tomo.otf'), 24, FlxColor.WHITE, CENTER);
		score.borderStyle = game.scoreTxt.borderStyle; // OUTLINE
		score.borderColor = FlxColor.BLACK;
		score.borderSize = 3;
		score.borderQuality = 0.67; // 2 pasadas de borde en vez de 3
		hud(score);

		buildCredits();
		buildPopups();
		mover();
		texto(0);
	}

	function buildCredits():Void
	{
		var t:String = game.songName;
		var title:String = t;
		var artist:String = '';
		for (e in titles)
			if (e[0] == t)
			{
				title = e[1];
				artist = e[2];
			}
		back = new FlxSprite(-500, 200);
		back.makeGraphic(365, 130, FlxColor.BLACK);
		back.alpha = 0.7;
		tTitle = new FlxText(-485, 210, 340, title, 32);
		tTitle.setFormat(Paths.font('credits.ttf'), title.length > 12 ? 26 : 32, FlxColor.WHITE, LEFT);
		tArtist = new FlxText(-485, 270, 340, 'BY: ' + artist, 22);
		tArtist.setFormat(Paths.font('credits.ttf'), 22, FlxColor.WHITE, LEFT);
		var parts:Array<FlxSprite> = [back, tTitle, tArtist];
		for (o in parts)
		{
			o.scrollFactor.set(0, 0);
			o.cameras = [game.camOther];
			o.active = false;
			add(o);
		}
	}

	// para mostrar u ocultar los creditos desde otro script:
	// PlayState.instance.callOnScripts('dsCredits', [true])
	public function dsCredits(shown:Bool)
	{
		if (credTween != null) credTween.cancel();
		credTween = FlxTween.tween(credX, {x: shown ? 0.0 : -500.0}, 1.2, {ease: shown ? FlxEase.quartOut : FlxEase.quartIn});
	}

	public function dsHudAlpha(v:Float)
	{
		hudA = v;
	}

	function buildPopups():Void
	{
		for (n in ratingNames) gRating.push(Paths.image(ROOT + 'ratings/' + n));
		for (i in 0...10) gNum.push(Paths.image(ROOT + 'combo/num' + i));
		rating = new FlxSprite();
		rating.alpha = 0;
		hud(rating);
		for (i in 0...4)
		{
			var d = new FlxSprite();
			d.alpha = 0;
			hud(d);
			digits.push(d);
		}
	}

	// sin tweens nuevos ni recargar imagenes que ya estan puestas
	function popup(name:String, combo:Int):Void
	{
		var r = ratingNames.indexOf(name);
		if (r < 0) return;

		if (r != curRating)
		{
			curRating = r;
			rating.loadGraphic(gRating[r]);
			rating.scale.set(0.785, 0.785);
			rating.updateHitbox();
			rating.x = FlxG.width * 0.35 - 40;
			rating.y = (FlxG.height - rating.frameHeight) / 2 - 60;
		}
		else
			rating.scale.set(0.785, 0.785);
		rating.alpha = 1;

		var txt = '' + combo;
		while (txt.length < 3) txt = '0' + txt;
		usados = txt.length > 4 ? 4 : txt.length;
		for (i in 0...4)
		{
			var d = digits[i];
			if (i >= usados)
			{
				d.alpha = 0;
				continue;
			}
			var k:Int = txt.charCodeAt(i) - 48;
			if (curDigit[i] != k)
			{
				curDigit[i] = k;
				d.loadGraphic(gNum[k]);
				d.scale.set(0.6, 0.6);
				d.updateHitbox();
				d.x = FlxG.width * 0.35 + 43 * i - 90;
				d.y = (FlxG.height - d.frameHeight) / 2 + 80;
			}
			else
				d.scale.set(0.6, 0.6);
			d.alpha = 1;
		}

		popT = 0;
		popFade = Conductor.stepCrochet * 0.01;
		popScaled = false;
	}

	function animarPopup(elapsed:Float):Void
	{
		popT += elapsed;
		if (!popScaled)
		{
			var u:Float = 1 - popT * 2; // 0.5 s
			if (u <= 0)
			{
				u = 0;
				popScaled = true;
			}
			var e:Float = 1 - u * u * u * u * u;
			var sr:Float = 0.785 - 0.085 * e;
			var sd:Float = 0.6 - 0.1 * e;
			rating.scale.set(sr, sr);
			for (i in 0...usados) digits[i].scale.set(sd, sd);
		}
		if (popT > popFade)
		{
			var v:Float = 1 - (popT - popFade) * 2;
			if (v <= 0)
			{
				v = 0;
				popT = -1;
			}
			var a:Float = v * v * v * v * v;
			rating.alpha = a;
			for (i in 0...usados) digits[i].alpha = a;
		}
	}

	// redibujar texto con borde es caro: como mucho 10 veces por segundo
	function texto(elapsed:Float):Void
	{
		textWait -= elapsed;
		if (textWait > 0) return;
		if (game.songScore == lastScore && game.songMisses == lastMiss) return;
		textWait = 0.1;
		lastScore = game.songScore;
		lastMiss = game.songMisses;
		var sick:Int = game.ratingsData[0].hits;
		var good:Int = game.ratingsData[1].hits;
		var bad:Int = game.ratingsData[2].hits;
		var shit:Int = game.ratingsData[3].hits;
		var misses:Int = lastMiss;
		var total:Int = sick + good + bad + shit + misses;
		var status = misses >= 10 ? 'Clear' : (misses > 0 ? 'SDCB' : ((bad + shit) > 0 ? 'FC' : (good > 0 ? 'GFC' : 'SFC')));
		var t = 'Score: ' + lastScore + ' • Misses: ' + misses + ' • Accuracy: ';
		if (total > 0)
		{
			var acc:Float = Math.floor(((sick + good * 0.75 + bad * 0.5) / total) * 10000) / 100;
			t += acc + '% [' + status + ']';
		}
		else
			t += '?';
		if (t != lastText)
		{
			lastText = t;
			score.text = t;
		}
	}

	function mover():Void
	{
		var health:Float = game.health;
		if (health != lastHealth)
		{
			lastHealth = health;
			var pct:Float = health / 2;
			if (pct < 0) pct = 0;
			if (pct > 1) pct = 1;
			var wr:Float = 600 * pct;
			var wl:Float = 600 - wr;
			centro = barX + wl;
			barL.scale.x = wl > 0.001 ? wl : 0.001;
			barR.scale.x = wr > 0.001 ? wr : 0.001;
			barR.x = centro;
		}
		if (hudA != lastA)
		{
			lastA = hudA;
			barL.alpha = hudA;
			barR.alpha = hudA;
			frame.alpha = hudA;
			score.alpha = hudA;
		}

		// los iconos si cada frame: el motor los mueve y rebotan
		var p1 = game.iconP1;
		var p2 = game.iconP2;
		p1.x = centro + (150 * p1.scale.x - 150) / 2 - 26;
		p2.x = centro - (150 * p2.scale.x) / 2 - 52;
		p1.y = barY - 75;
		p2.y = barY - 75;

		// los creditos solo cuando se estan moviendo
		if (credX.x != lastCred)
		{
			lastCred = credX.x;
			back.x = lastCred;
			tTitle.x = lastCred + 15;
			tArtist.x = lastCred + 15;
		}
	}

	public function onUpdatePost(elapsed:Float)
	{
		if (score == null) return;
		mover();
		texto(elapsed);
		if (popT >= 0) animarPopup(elapsed);
	}

	public function goodNoteHit(note:Note)
	{
		if (note.isSustainNote || rating == null) return;
		var r = note.rating;
		if (r != null && r != '') popup(r, game.combo);
	}

	public function onPause():Dynamic
	{
		restaurarOpciones();
		return LuaUtils.Function_Continue;
	}

	public function onResume()
	{
		apagarPopups();
	}

	public function onDestroy()
	{
		restaurarOpciones();
	}

	public function onGameOver():Dynamic
	{
		popT = -1;
		if (score != null)
		{
			var parts:Array<FlxSprite> = [frame, barL, barR, score, back, tTitle, tArtist, rating];
			for (o in parts) o.visible = false;
			for (d in digits) d.visible = false;
		}
		return LuaUtils.Function_Continue;
	}
}
