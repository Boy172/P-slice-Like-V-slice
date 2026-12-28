import flixel.FlxCamera;
import flixel.FlxG;
import flixel.math.FlxPoint;
import flixel.tweens.FlxEase;
import flixel.tweens.FlxTween;
import openfl.display.Sprite;
import psychlua.LuaUtils;
import states.PlayState;

// Eventos Angle, Middle Camera, tweenCamZoom, CamPosTween y Lock On Camera (antes scripts/Events.hx)
class TSEvents extends TSBase
{
	var mid:Bool = false;
	var zoomTween:FlxTween = null;
	var rot:{scrollAngle:Float} = {scrollAngle: 0.0};
	var rotApplied:Float = 0;

	function num(s:String, def:Float):Float
	{
		if (s == null || s == '')
			return def;
		return Std.parseFloat(s);
	}

	// gira lo que dibuja camGame alrededor del centro, sin girar el marco
	function applyScrollAngle():Void
	{
		var a:Float = rot.scrollAngle;
		if (a == 0 && rotApplied == 0)
			return;
		rotApplied = a;

		var cam:FlxCamera = game.camGame;
		var canvas:Sprite = null;
		@:privateAccess canvas = cam.canvas;
		if (canvas == null)
			return;

		var rad:Float = a * Math.PI / 180;
		var cos:Float = Math.cos(rad);
		var sin:Float = Math.sin(rad);
		var centerX:Float = cam.width * cam.initialZoom * FlxG.scaleMode.scale.x / 2;
		var centerY:Float = cam.height * cam.initialZoom * FlxG.scaleMode.scale.y / 2;
		var halfX:Float = canvas.scaleX * cam.width / 2;
		var halfY:Float = canvas.scaleY * cam.height / 2;

		canvas.rotation = a;
		canvas.x = centerX - (halfX * cos - halfY * sin);
		canvas.y = centerY - (halfX * sin + halfY * cos);
	}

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

		var bfPos:FlxPoint = game.getCameraFocusPoint(0);
		var dadPos:FlxPoint = game.getCameraFocusPoint(1);
		if (bfPos == null || dadPos == null)
			return;

		// como en NightmareVision: los offsets del stage cuentan dos veces y el rival usa +100 en X
		var dadX:Float = dadPos.x - 50 + game.opponentCameraOffset[0];
		var dadY:Float = dadPos.y + game.opponentCameraOffset[1];
		var bfX:Float = bfPos.x + game.boyfriendCameraOffset[0];
		var bfY:Float = bfPos.y + game.boyfriendCameraOffset[1];

		takeCamera();
		game.camFollow.setPosition((dadX + bfX) / 2, (dadY + bfY) / 2);

		var zoom:Float = game.defaultStageZoom;
		if (PlayState.SONG.song.toLowerCase() == 'boom bash')
			zoom = 0.525;
		setZoom(zoom);

		game.isCameraOnForcedPos = true;
	}

	public function onUpdatePost(elapsed:Float):Void
		applyScrollAngle();

	public function onGameOverStart():Void
	{
		FlxTween.cancelTweensOf(rot);
		rot.scrollAngle = 0.0;
		applyScrollAngle();
	}

	public function onEvent(eventName:String, value1:String, value2:String):Void
	{
		if (value1 == null)
			value1 = '';
		if (value2 == null)
			value2 = '';

		switch (eventName)
		{
			case 'Angle':
				FlxTween.cancelTweensOf(game.camGame);
				FlxTween.cancelTweensOf(rot);
				var args:Array<String> = value1.split(',');
				var angle:Float = num(args[0], 0);
				var time:Float = num(args[1], 0);
				var ease:Float->Float = args.length <= 2 ? FlxEase.quartInOut : LuaUtils.getTweenEaseByString(args[2]);
				FlxTween.tween(rot, {scrollAngle: angle}, time, {ease: ease});

			case 'Middle Camera':
				switch (value1.toLowerCase())
				{
					case 'on':
						mid = true;
					case 'off':
						mid = false;
					default:
						mid = !mid;
				}
				middleCamera();

			case 'tweenCamZoom':
				if (zoomTween != null && !zoomTween.finished)
					zoomTween.cancel();
				game.cancelCameraZoomTween();
				var zoomArgs:Array<String> = value1.split(',');
				zoomTween = FlxTween.tween(game, {defaultCamZoom: num(zoomArgs[0], game.defaultStageZoom)}, num(zoomArgs[1], 0), {
					ease: LuaUtils.getTweenEaseByString(value2),
					onUpdate: function(t:FlxTween) game.defaultCamZoom = FlxG.camera.zoom
				});

			case 'CamPosTween':
				var pos:Array<String> = value1.split(',');
				var opts:Array<String> = value2.split(',');
				var x:Float = num(pos[0], game.camFollow.x);
				var y:Float = num(pos[1], game.camFollow.y);
				var duration:Float = num(opts[0], 0);
				var moveEase:Float->Float = LuaUtils.getTweenEaseByString(opts.length > 1 ? opts[1] : '');

				takeCamera();
				game.isCameraOnForcedPos = true;
				FlxTween.tween(game.camFollow, {x: x}, duration, {ease: moveEase});
				FlxTween.tween(game.camFollow, {y: y}, duration, {ease: moveEase});

			case 'Lock On Camera':
				if (value1 != '')
				{
					var target:Array<String> = value1.split(',');
					takeCamera();
					game.camFollow.setPosition(num(target[0], game.camFollow.x), num(target[1], game.camFollow.y));
					game.resetCameraFollow(true);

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
