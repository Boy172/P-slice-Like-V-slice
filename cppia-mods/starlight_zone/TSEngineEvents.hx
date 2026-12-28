import backend.Conductor;
import flixel.FlxG;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import objects.StrumNote;
import states.PlayState;

// Set Cam Zoom, Camera Zoom, HUD Fade, Camera Fade, Set Cam Pos, Mult SV y Constant SV
// (antes scripts/NMVEvents.hx y custom_events/HUD Fade.lua)
class TSEngineEvents extends TSBase
{
	var svList:Array<Array<Float>> = []; // [tiempo, posicion, velocidad]

	function num(s:String, def:Float):Float
	{
		if (s == null || s == '')
			return def;
		return Std.parseFloat(s);
	}

	function setZoom(z:Float):Void
	{
		game.cancelCameraZoomTween();
		game.defaultCamZoom = z;
	}

	// distancia recorrida hasta el tiempo t contando los cambios de scroll
	function svPos(t:Float):Float
	{
		var pos:Float = 0;
		var time:Float = 0;
		var speed:Float = 1;
		for (change in svList)
		{
			if (change[0] > t)
				break;
			time = change[0];
			pos = change[1];
			speed = change[2];
		}
		return pos + (t - time) * speed;
	}

	public function onCreatePost():Void
	{
		for (ev in game.eventNotes)
		{
			if (ev.event != 'Mult SV' && ev.event != 'Constant SV')
				continue;

			var speed:Float = 1;
			if (ev.event == 'Mult SV')
				speed = num(ev.value1, 1);
			else
			{
				var value:Float = num(ev.value1, 0);
				speed = value == 0 ? game.songSpeed : game.songSpeed / value;
			}
			svList.push([ev.strumTime, svPos(ev.strumTime), speed]);
		}

		if (svList.length > 0)
			game.spawnTime = 3000;
	}

	public function onUpdatePost(elapsed:Float):Void
	{
		if (svList.length == 0 || game.inCutscene)
			return;
		var started:Bool = false;
		@:privateAccess started = game.startedCountdown;
		if (!started)
			return;

		var now:Float = Conductor.songPosition;
		var posNow:Float = svPos(now);
		var scroll:Float = game.songSpeed / game.playbackRate;
		// con un modchart activo las colas las dibuja el motor
		var modchart:Bool = game.modManager != null && game.modManager.enabled && !PlayState.arrowsLayout;

		for (note in game.notes.members)
		{
			if (note == null || !note.alive)
				continue;

			var strum:StrumNote = note.mustPress ? game.playerStrums.members[note.noteData] : game.opponentStrums.members[note.noteData];
			if (strum == null)
				continue;

			if (!modchart && note.isSustainNote && !note.extraData.exists('svLargo'))
			{
				note.extraData.set('svLargo', true);
				if (!note.isSustainEnd)
				{
					var step:Float = Conductor.stepCrochet;
					var ratio:Float = (svPos(note.strumTime + step) - svPos(note.strumTime)) / step;
					if (ratio < 0)
						ratio = -ratio;
					note.scale.y = note.scale.y * ratio;
					note.updateHitbox();
				}
			}

			// el motor ya coloco la nota: solo se suma la diferencia del SV
			var extra:Float = 0.45 * scroll * note.multSpeed * ((svPos(note.strumTime) - posNow) - (note.strumTime - now));
			if (strum.downScroll)
				extra = -extra;
			if (note.copyY)
				note.y += extra;

			if (!modchart && note.isSustainNote && strum.sustainReduce)
			{
				note.clipRect = null;
				note.clipToStrumNote(strum);
			}
		}
	}

	function fade(camera:flixel.FlxCamera, alpha:Float, time:Float):Void
	{
		FlxTween.cancelTweensOf(camera, ['alpha']);
		if (time > 0)
			FlxTween.tween(camera, {alpha: alpha}, time);
		else
			camera.alpha = alpha;
	}

	public function onEvent(eventName:String, value1:String, value2:String):Void
	{
		if (value1 == null)
			value1 = '';
		if (value2 == null)
			value2 = '';

		switch (eventName)
		{
			case 'Set Cam Zoom':
				setZoom(num(value1, game.defaultStageZoom));

			case 'Camera Zoom':
				FlxTween.cancelTweensOf(FlxG.camera, ['zoom']);
				game.cancelCameraZoomTween();

				var target:Float = game.defaultCamZoom * num(value1, 1);
				if (value2 != '')
				{
					var time:Float = num(value2.split(',')[0], 0);
					if (time > 0)
						FlxTween.tween(FlxG.camera, {zoom: target}, time, {ease: FlxEase.circOut});
					else
						FlxG.camera.zoom = target;
				}
				game.defaultCamZoom = target;

			case 'HUD Fade':
				fade(game.camHUD, num(value1, 1), num(value2, value1 == '' ? 1 : 0));

			case 'Camera Fade':
				fade(game.camGame, num(value1, 1), num(value2, 1));

			case 'Set Cam Pos':
				var parts:Array<String> = value1.split(',');
				var offsets:Array<Float> = null;
				switch (value2)
				{
					case 'bf' | 'boyfriend':
						offsets = game.boyfriendCameraOffset;
					case 'gf' | 'girlfriend':
						offsets = game.girlfriendCameraOffset;
					case 'dad' | 'opponent':
						offsets = game.opponentCameraOffset;
				}
				if (offsets != null)
				{
					offsets[0] = num(parts[0], 0);
					offsets[1] = parts.length > 1 ? num(parts[1], 0) : 0;
					if (!game.isCameraOnForcedPos)
						game.moveCameraSection(null);
				}
		}
	}
}
