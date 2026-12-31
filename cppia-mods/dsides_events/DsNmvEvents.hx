// Port de NMVEvents.hx
//
// Set Cam Zoom     v1: zoom (vacio = zoom del stage)
// Camera Zoom      v1: multiplicador    v2: tiempo (opcional)
// HUD Fade         v1: alpha            v2: tiempo
// Camera Fade      v1: alpha            v2: tiempo
// Set Cam Pos      v1: x,y              v2: bf / gf / dad
// Mult SV          v1: multiplicador de scroll
// Constant SV      v1: velocidad (misma formula que NightmareVision)
import backend.Conductor;
import flixel.FlxG;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import objects.Note;
import psychlua.CppiaScript;
import states.PlayState;

class DsNmvEvents extends CppiaScript
{
	var svTime:Array<Float> = []; // cambios de scroll
	var svAt:Array<Float> = [];
	var svSpeed:Array<Float> = [];

	function num(s:String, def:Float):Float
	{
		if (s == null || s == '') return def;
		return Std.parseFloat(s);
	}

	// solo cambia el zoom base y el motor llega solo
	function setZoom(z:Float):Void
	{
		game.cancelCameraZoomTween();
		game.defaultCamZoom = z;
	}

	// distancia recorrida hasta el tiempo t, contando los cambios de scroll
	function svPos(t:Float):Float
	{
		var pos = 0.0;
		var time = 0.0;
		var speed = 1.0;

		for (i in 0...svTime.length)
		{
			if (svTime[i] > t) break;
			time = svTime[i];
			pos = svAt[i];
			speed = svSpeed[i];
		}

		return pos + (t - time) * speed;
	}

	public function onCreatePost()
	{
		for (ev in game.eventNotes)
		{
			if (ev.event != 'Mult SV' && ev.event != 'Constant SV') continue;

			var speed = 1.0;
			if (ev.event == 'Mult SV')
				speed = num(ev.value1, 1);
			else
			{
				var value = num(ev.value1, 0);
				speed = value == 0 ? game.songSpeed : game.songSpeed / value;
			}

			var at = svPos(ev.strumTime);
			svTime.push(ev.strumTime);
			svAt.push(at);
			svSpeed.push(speed);
		}

		if (svTime.length > 0) game.spawnTime = 3000; // el mismo de NightmareVision
	}

	public function onUpdatePost(elapsed:Float)
	{
		var started:Bool = @:privateAccess game.startedCountdown;
		if (svTime.length == 0 || game.inCutscene || !started) return;

		var now = Conductor.songPosition;
		var posNow = svPos(now);
		var scroll = game.songSpeed / game.playbackRate;
		// con un modchart activo las colas las dibuja el motor: no se tocan
		var modchart = game.modManager != null && game.modManager.enabled && !PlayState.arrowsLayout;

		for (note in game.notes.members)
		{
			if (note == null || !note.alive) continue;

			var strum = note.mustPress ? game.playerStrums.members[note.noteData] : game.opponentStrums.members[note.noteData];
			if (strum == null) continue;

			// largo de cada trozo de cola segun la velocidad de su tramo (una sola vez)
			if (!modchart && note.isSustainNote && !note.extraData.exists('svLargo'))
			{
				note.extraData.set('svLargo', true);

				if (!note.isSustainEnd)
				{
					var step = Conductor.stepCrochet;
					var ratio = (svPos(note.strumTime + step) - svPos(note.strumTime)) / step;
					if (ratio < 0) ratio = -ratio;
					note.scale.y = note.scale.y * ratio;
					note.updateHitbox();
				}
			}

			// el motor ya coloco la nota: solo se suma la diferencia que mete el SV
			var extra = 0.45 * scroll * note.multSpeed * ((svPos(note.strumTime) - posNow) - (note.strumTime - now));
			if (strum.downScroll) extra = -extra;
			if (note.copyY) note.y += extra;

			if (!modchart && note.isSustainNote && strum.sustainReduce)
			{
				note.clipRect = null;
				note.clipToStrumNote(strum);
			}
		}
	}

	public function onEvent(eventName:String, value1:String, value2:String)
	{
		if (value1 == null) value1 = '';
		if (value2 == null) value2 = '';

		switch (eventName)
		{
			case 'Set Cam Zoom':
				setZoom(num(value1, game.defaultStageZoom));

			case 'Camera Zoom':
				FlxTween.cancelTweensOf(FlxG.camera, ['zoom']);
				game.cancelCameraZoomTween();

				var target = game.defaultCamZoom * num(value1, 1);
				if (value2 != '')
				{
					var time = num(value2.split(',')[0], 0);
					// el original ignora el ease y siempre usa circOut
					if (time > 0)
						FlxTween.tween(FlxG.camera, {zoom: target}, time, {ease: FlxEase.circOut});
					else
						FlxG.camera.zoom = target;
				}
				game.defaultCamZoom = target;

			case 'HUD Fade':
				FlxTween.cancelTweensOf(game.camHUD, ['alpha']);
				var alpha = num(value1, 1);
				var time = num(value2, 1);
				if (time > 0)
					FlxTween.tween(game.camHUD, {alpha: alpha}, time);
				else
					game.camHUD.alpha = alpha;

			case 'Camera Fade':
				FlxTween.cancelTweensOf(game.camGame, ['alpha']);
				var alpha = num(value1, 1);
				var time = num(value2, 1);
				if (time > 0)
					FlxTween.tween(game.camGame, {alpha: alpha}, time);
				else
					game.camGame.alpha = alpha;

			case 'Set Cam Pos':
				var parts = value1.split(',');
				var offsets:Array<Float> = null;
				switch (value2)
				{
					case 'bf', 'boyfriend': offsets = game.boyfriendCameraOffset;
					case 'gf', 'girlfriend': offsets = game.girlfriendCameraOffset;
					case 'dad', 'opponent': offsets = game.opponentCameraOffset;
				}
				if (offsets != null)
				{
					offsets[0] = num(parts[0], 0);
					offsets[1] = num(parts[1], 0);
					// NightmareVision actualiza la camara cada frame: aqui se fuerza
					if (!game.isCameraOnForcedPos) game.moveCameraSection(null);
				}
		}
	}
}
