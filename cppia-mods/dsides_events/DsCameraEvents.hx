// Port de Events.hx
//
// Angle            v1: angulo,tiempo[,ease]    (sin ease usa quartInOut)
// Middle Camera    v1: on / off / vacio (alterna)
// tweenCamZoom     v1: zoom,tiempo             v2: ease
// CamPosTween      v1: x,y                     v2: tiempo,ease
// Lock On Camera   v1: x,y (vacio = soltar)    v2: zoom (opcional)
import backend.Conductor;
import flixel.FlxG;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import psychlua.CppiaScript;
import psychlua.LuaUtils;
import states.PlayState;

class DsCameraEvents extends CppiaScript
{
	var mid:Bool = false;
	var zoomTwn:FlxTween = null;

	// el fork no tiene camera.scrollAngle: se guarda aqui y se aplica a mano
	var rot:{scrollAngle:Float} = {scrollAngle: 0.0};
	var rotApplied:Float = 0.0;

	function num(s:String, def:Float):Float
	{
		if (s == null || s == '') return def;
		return Std.parseFloat(s);
	}

	function getEase(name:String):Float->Float
	{
		return LuaUtils.getTweenEaseByString(name == null ? '' : name);
	}

	// gira lo que dibuja camGame alrededor del centro, sin girar el marco
	function applyScrollAngle():Void
	{
		var a:Float = rot.scrollAngle;
		if (a == 0 && rotApplied == 0) return;
		rotApplied = a;

		var cam = game.camGame;
		var canvas = cam.canvas;
		if (canvas == null) return;

		var rad = a * Math.PI / 180;
		var cos = Math.cos(rad);
		var sin = Math.sin(rad);
		var centerX = cam.width * cam.initialZoom * FlxG.scaleMode.scale.x / 2;
		var centerY = cam.height * cam.initialZoom * FlxG.scaleMode.scale.y / 2;
		var halfX = canvas.scaleX * cam.width / 2;
		var halfY = canvas.scaleY * cam.height / 2;

		canvas.rotation = a;
		canvas.x = centerX - (halfX * cos - halfY * sin);
		canvas.y = centerY - (halfX * sin + halfY * cos);
	}

	// el evento manda sobre la camara: para el paneo propio del motor
	function takeCamera():Void
	{
		game.cancelCameraFollowTween();
		game.resetCameraFollow(false);
	}

	function setZoom(z:Float):Void
	{
		game.cancelCameraZoomTween();
		game.defaultCamZoom = z;
	}

	function unlockCamera():Void
	{
		takeCamera();
		game.isCameraOnForcedPos = false;
		setZoom(game.defaultStageZoom);
		game.moveCameraSection(null);
	}

	function middleCamera():Void
	{
		if (!mid)
		{
			unlockCamera();
			return;
		}

		var bfPos = game.getCameraFocusPoint(0);
		var dadPos = game.getCameraFocusPoint(1);
		if (bfPos == null || dadPos == null) return;

		// igual que en NightmareVision: los offsets del stage cuentan dos veces
		// y el rival usa +100 en X (el fork usa +150, por eso el -50)
		var dadX = dadPos.x - 50 + game.opponentCameraOffset[0];
		var dadY = dadPos.y + game.opponentCameraOffset[1];
		var bfX = bfPos.x + game.boyfriendCameraOffset[0];
		var bfY = bfPos.y + game.boyfriendCameraOffset[1];

		takeCamera();
		game.camFollow.setPosition((dadX + bfX) / 2, (dadY + bfY) / 2);

		var zoom = game.defaultStageZoom;
		if (PlayState.SONG.song.toLowerCase() == 'boom bash') zoom = 0.525;
		setZoom(zoom);

		game.isCameraOnForcedPos = true;
	}

	public function onUpdatePost(elapsed:Float)
	{
		applyScrollAngle();
	}

	public function onGameOverStart()
	{
		FlxTween.cancelTweensOf(rot);
		rot.scrollAngle = 0.0;
		applyScrollAngle();
	}

	public function onEvent(eventName:String, value1:String, value2:String)
	{
		if (value1 == null) value1 = '';
		if (value2 == null) value2 = '';

		switch (eventName)
		{
			case 'Angle':
				FlxTween.cancelTweensOf(game.camGame);
				FlxTween.cancelTweensOf(rot);
				var parts = value1.split(',');
				var angle = num(parts[0], 0);
				var time = num(parts[1], 0);
				var ease = parts.length <= 2 ? FlxEase.quartInOut : getEase(parts[2]);
				FlxTween.tween(rot, {scrollAngle: angle}, time, {ease: ease});

			case 'Middle Camera':
				switch (value1.toLowerCase())
				{
					case 'on': mid = true;
					case 'off': mid = false;
					default: mid = !mid;
				}
				middleCamera();

			case 'tweenCamZoom':
				if (zoomTwn != null) zoomTwn.cancel();
				game.cancelCameraZoomTween();
				var zoomParts = value1.split(',');
				zoomTwn = FlxTween.tween(game, {defaultCamZoom: num(zoomParts[0], game.defaultStageZoom)}, num(zoomParts[1], 0), {
					ease: getEase(value2),
					onUpdate: function(t:FlxTween) game.defaultCamZoom = FlxG.camera.zoom
				});

			case 'CamPosTween':
				var v1 = value1.split(',');
				var v2 = value2.split(',');
				var x = num(v1[0], game.camFollow.x);
				var y = num(v1[1], game.camFollow.y);
				var duration = num(v2[0], 0);
				var ease = getEase(v2[1]);

				takeCamera();
				game.isCameraOnForcedPos = true;
				FlxTween.tween(game.camFollow, {x: x}, duration, {ease: ease});
				FlxTween.tween(game.camFollow, {y: y}, duration, {ease: ease});

			case 'Lock On Camera':
				if (value1 != '')
				{
					var pos = value1.split(',');
					takeCamera();
					game.camFollow.setPosition(num(pos[0], game.camFollow.x), num(pos[1], game.camFollow.y));
					game.resetCameraFollow(true); // salta directo, como snapToTarget

					if (value2 != '')
					{
						setZoom(Std.parseFloat(value2));
						FlxG.camera.zoom = game.defaultCamZoom;
					}
					game.isCameraOnForcedPos = true;
				}
				else
					unlockCamera();
		}
	}
}
