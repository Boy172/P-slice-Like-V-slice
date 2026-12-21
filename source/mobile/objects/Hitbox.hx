package mobile.objects;

import objects.StrumNote;
import states.PlayState;
import openfl.display.BitmapData;
import openfl.display.Shape;
import flixel.util.FlxSignal.FlxTypedSignal;
import flixel.graphics.FlxGraphic;
import flixel.util.FlxSignal.FlxTypedSignal;
import openfl.geom.Matrix;

/**
 * A zone with 4 hint's (A hitbox).
 * It's really easy to customize the layout.
 *
 * @author: Karim Akra and Lily Ross (mcagabe19)
 */
class Hitbox extends MobileInputManager
{
	final offsetFir:Int = (ClientPrefs.data.hitbox2 ? Std.int(FlxG.height / 4) * 3 : 0);
	final offsetSec:Int = (ClientPrefs.data.hitbox2 ? 0 : Std.int(FlxG.height / 4));

	public var buttonLeft:TouchButton = new TouchButton(0, 0, [MobileInputID.HITBOX_LEFT, MobileInputID.NOTE_LEFT]);
	public var buttonDown:TouchButton = new TouchButton(0, 0, [MobileInputID.HITBOX_DOWN, MobileInputID.NOTE_DOWN]);
	public var buttonUp:TouchButton = new TouchButton(0, 0, [MobileInputID.HITBOX_UP, MobileInputID.NOTE_UP]);
	public var buttonRight:TouchButton = new TouchButton(0, 0, [MobileInputID.HITBOX_RIGHT, MobileInputID.NOTE_RIGHT]);
	public var buttonExtra:TouchButton = new TouchButton(0, 0, [MobileInputID.EXTRA_1]);
	public var buttonExtra2:TouchButton = new TouchButton(0, 0, [MobileInputID.EXTRA_2]);

	public var instance:MobileInputManager;
	public var onButtonDown:FlxTypedSignal<TouchButton->Void> = new FlxTypedSignal<TouchButton->Void>();
	public var onButtonUp:FlxTypedSignal<TouchButton->Void> = new FlxTypedSignal<TouchButton->Void>();

	var storedButtonsIDs:Map<String, Array<MobileInputID>> = new Map<String, Array<MobileInputID>>();
	var hitboxType:HitboxType;
	var arrowZones:Array<TouchButton> = null;
	var zoneBuiltW:Array<Int> = [];
	var zoneBuiltH:Array<Int> = [];
	var zoneExtraMode:ExtraActions = NONE;

	/**
	 * Create the zone.
	 */
	public function new(?extraMode:ExtraActions = NONE, colorMap:Array<FlxColor>, ?arrows:Bool = false)
	{
		super();
		hitboxType = switch (ClientPrefs.data.hitboxType)
		{
			case "Gradient": GRADIENT;
			case "No Gradient": NO_GRADIENT;
			case "No Gradient (Old)": NO_GRADIENT_OLD;
			case "Bars only": BARS_ONLY;
			case "Hidden": NONE;
			default: BARS_ONLY;
		};

		for (button in Reflect.fields(this))
		{
			var field = Reflect.field(this, button);
			if (Std.isOfType(field, TouchButton))
				storedButtonsIDs.set(button, Reflect.getProperty(field, 'IDs'));
		}

		final HITBOX_NOTE_SIZE = FlxG.width / 4;
		var useArrows:Bool = arrows || extraMode == ARROWS;
		zoneExtraMode = extraMode == ARROWS ? NONE : extraMode;

		if (useArrows)
		{
			arrowZones = [];
			add(buttonLeft = createZone(colorMap[0]));
			add(buttonDown = createZone(colorMap[1]));
			add(buttonUp = createZone(colorMap[2]));
			add(buttonRight = createZone(colorMap[3]));
			arrowZones.push(buttonLeft);
			arrowZones.push(buttonDown);
			arrowZones.push(buttonUp);
			arrowZones.push(buttonRight);
			layoutZones();

			switch (zoneExtraMode)
			{
				case SINGLE:
					add(buttonExtra = createHint(0, offsetFir, FlxG.width, Std.int(FlxG.height / 4), colorMap[4]));
				case DOUBLE:
					add(buttonExtra2 = createHint(Std.int(FlxG.width / 2), offsetFir, Std.int(FlxG.width / 2), Std.int(FlxG.height / 4), colorMap[5]));
					add(buttonExtra = createHint(0, offsetFir, Std.int(FlxG.width / 2), Std.int(FlxG.height / 4), colorMap[4]));
				default:
			}
		}
		else
		{
			switch (extraMode)
			{
				case NONE | ARROWS:
					add(buttonLeft = createHint(0, 0, HITBOX_NOTE_SIZE, FlxG.height, colorMap[0]));
					add(buttonDown = createHint(HITBOX_NOTE_SIZE, 0, HITBOX_NOTE_SIZE, FlxG.height, colorMap[1]));
					add(buttonUp = createHint(HITBOX_NOTE_SIZE * 2, 0, HITBOX_NOTE_SIZE, FlxG.height, colorMap[2]));
					add(buttonRight = createHint(HITBOX_NOTE_SIZE * 3, 0, HITBOX_NOTE_SIZE, FlxG.height, colorMap[3]));
				case SINGLE:
					add(buttonLeft = createHint(0, offsetSec, HITBOX_NOTE_SIZE, Std.int(FlxG.height / 4) * 3, colorMap[0]));
					add(buttonDown = createHint(HITBOX_NOTE_SIZE, offsetSec, HITBOX_NOTE_SIZE, Std.int(FlxG.height / 4) * 3, colorMap[1]));
					add(buttonUp = createHint(FlxG.width / 2, offsetSec, HITBOX_NOTE_SIZE, Std.int(FlxG.height / 4) * 3, colorMap[2]));
					add(buttonRight = createHint(HITBOX_NOTE_SIZE * 3, offsetSec, HITBOX_NOTE_SIZE, Std.int(FlxG.height / 4) * 3, colorMap[3]));
					add(buttonExtra = createHint(0, offsetFir, FlxG.width, Std.int(FlxG.height / 4), colorMap[4]));
				case DOUBLE:
					add(buttonLeft = createHint(0, offsetSec, HITBOX_NOTE_SIZE, Std.int(FlxG.height / 4) * 3, colorMap[0]));
					add(buttonDown = createHint(HITBOX_NOTE_SIZE, offsetSec, HITBOX_NOTE_SIZE, Std.int(FlxG.height / 4) * 3, colorMap[1]));
					add(buttonUp = createHint(FlxG.width / 2, offsetSec, HITBOX_NOTE_SIZE, Std.int(FlxG.height / 4) * 3, colorMap[2]));
					add(buttonRight = createHint(HITBOX_NOTE_SIZE * 3, offsetSec, HITBOX_NOTE_SIZE, Std.int(FlxG.height / 4) * 3, colorMap[3]));
					add(buttonExtra2 = createHint(Std.int(FlxG.width / 2), offsetFir, Std.int(FlxG.width / 2), Std.int(FlxG.height / 4), colorMap[5]));
					add(buttonExtra = createHint(0, offsetFir, Std.int(FlxG.width / 2), Std.int(FlxG.height / 4), colorMap[4]));
			}
		}

		for (button in Reflect.fields(this))
		{
			if (Std.isOfType(Reflect.field(this, button), TouchButton))
				Reflect.setProperty(Reflect.getProperty(this, button), 'IDs', storedButtonsIDs.get(button));
		}

		storedButtonsIDs.clear();
		scrollFactor.set();
		updateTrackedButtons();

		instance = this;
	}

	/**
	 * Clean up memory.
	 */
	override function destroy()
	{
		super.destroy();
		onButtonUp.destroy();
		onButtonDown.destroy();

		for (fieldName in Reflect.fields(this))
		{
			var field = Reflect.field(this, fieldName);
			if (Std.isOfType(field, TouchButton))
				Reflect.setField(this, fieldName, FlxDestroyUtil.destroy(field));
		}
	}

	private function createZone(Color:Int = 0xFFFFFF):TouchButton
	{
		var zone:TouchButton = createHint(0, 0, Std.int(FlxG.width / 4), Std.int(FlxG.height * 0.6), Color);
		zoneBuiltW.push(Std.int(FlxG.width / 4));
		zoneBuiltH.push(Std.int(FlxG.height * 0.6));
		return zone;
	}

	function refreshZoneGraphics(index:Int, w:Int, h:Int):Void
	{
		if (hitboxType == NONE)
			return;
		if (w < 8 || h < 8)
			return;
		if (Math.abs(w - zoneBuiltW[index]) <= 1 && Math.abs(h - zoneBuiltH[index]) <= 24)
			return;

		var zone:TouchButton = arrowZones[index];
		zone.loadGraphic(createHintGraphic(w, h, hitboxType));
		zone.label.loadGraphic(createHintGraphic(w, Math.max(1, Math.floor(h * 0.035)), hitboxType, true));
		zone.label.offset.y = (ClientPrefs.data.hitbox2 ? -1 : 1) * (zone.frameHeight - zone.label.frameHeight) / 2;
		zoneBuiltW[index] = w;
		zoneBuiltH[index] = h;
	}

	override function update(elapsed:Float)
	{
		if (arrowZones != null)
			layoutZones();
		super.update(elapsed);
	}

	function layoutZones():Void
	{
		var game:PlayState = PlayState.instance;
		var ready:Bool = game != null && game.playerStrums != null && game.playerStrums.length >= 4;

		var bandH:Float = Std.int(FlxG.height / 4);
		var minY:Float = 0;
		var maxY:Float = FlxG.height;
		if (zoneExtraMode != NONE)
		{
			if (ClientPrefs.data.hitbox2)
				maxY = FlxG.height - bandH;
			else
				minY = bandH;
		}

		if (!ready)
		{
			var fallbackY:Float = Math.max(FlxG.height * 0.4, minY);
			for (i in 0...4)
			{
				var zone:TouchButton = arrowZones[i];
				var zw:Int = Std.int(FlxG.width / 4);
				var zh:Int = Std.int(Math.max(1, maxY - fallbackY));
				zone.x = FlxG.width / 4 * i;
				zone.y = fallbackY;
				refreshZoneGraphics(i, zw, zh);
				zone.width = zw;
				zone.height = zh;
			}
			return;
		}

		var centers:Array<Float> = [];
		for (i in 0...4)
		{
			var strum:StrumNote = game.playerStrums.members[i];
			centers.push(strum.x + strum.width / 2);
		}

		var strum0:StrumNote = game.playerStrums.members[0];
		var top:Float = strum0.y + strum0.height / 2 - 80.5 - 220;
		top = Math.max(top, minY);
		var zoneH:Int = Std.int(Math.max(1, maxY - top));

		var edges:Array<Float> = [centers[0] - (centers[1] - centers[0]) / 2];
		for (i in 1...4)
			edges.push((centers[i - 1] + centers[i]) / 2);
		edges.push(centers[3] + (centers[3] - centers[2]) / 2);

		for (i in 0...4)
		{
			var zone:TouchButton = arrowZones[i];
			var zw:Int = Std.int(Math.max(1, edges[i + 1] - edges[i]));
			zone.x = edges[i];
			zone.y = top;
			refreshZoneGraphics(i, zw, zoneH);
			zone.width = edges[i + 1] - edges[i];
			zone.height = zoneH;
		}
	}

	private function createHint(X:Float, Y:Float, Width:Float, Height:Float, Color:Int = 0xFFFFFF):TouchButton
	{
		var hint = new TouchButton(X, Y);
		hint.vibrateOnPress = false;
		hint.statusAlphas = [];
		hint.statusIndicatorType = NONE;
		hint.loadGraphic(createHintGraphic(Width, Height,hitboxType));

		hint.label = new FlxSprite();
		hint.labelStatusDiff = (ClientPrefs.data.hitboxType != "Hidden") ? ClientPrefs.data.controlsAlpha : 0.00001;
		hint.label.loadGraphic(createHintGraphic(Width, Math.floor(Height * 0.035),hitboxType, true));
		if (ClientPrefs.data.hitbox2)
			hint.label.offset.y -= (hint.height - hint.label.height) / 2;
		else
			hint.label.offset.y += (hint.height - hint.label.height) / 2;

		if (ClientPrefs.data.hitboxType != "Hidden")
		{
			var hintTween:FlxTween = null;
			var hintLaneTween:FlxTween = null;

			hint.onDown.callback = function()
			{
				onButtonDown.dispatch(hint);

				if (hintTween != null)
					hintTween.cancel();

				if (hintLaneTween != null)
					hintLaneTween.cancel();

				hintTween = FlxTween.tween(hint, {alpha: ClientPrefs.data.controlsAlpha}, ClientPrefs.data.controlsAlpha / 100, {
					ease: FlxEase.circInOut,
					onComplete: (twn:FlxTween) -> hintTween = null
				});

				hintLaneTween = FlxTween.tween(hint.label, {alpha: 0.00001}, ClientPrefs.data.controlsAlpha / 10, {
					ease: FlxEase.circInOut,
					onComplete: (twn:FlxTween) -> hintTween = null
				});
			}

			hint.onOut.callback = hint.onUp.callback = function()
			{
				onButtonUp.dispatch(hint);

				if (hintTween != null)
					hintTween.cancel();

				if (hintLaneTween != null)
					hintLaneTween.cancel();

				hintTween = FlxTween.tween(hint, {alpha: 0.00001}, ClientPrefs.data.controlsAlpha / 10, {
					ease: FlxEase.circInOut,
					onComplete: (twn:FlxTween) -> hintTween = null
				});

				hintLaneTween = FlxTween.tween(hint.label, {alpha: ClientPrefs.data.controlsAlpha}, ClientPrefs.data.controlsAlpha / 100, {
					ease: FlxEase.circInOut,
					onComplete: (twn:FlxTween) -> hintTween = null
				});
			}
		}
		else
		{
			hint.onDown.callback = () -> onButtonDown.dispatch(hint);
			hint.onOut.callback = hint.onUp.callback = () -> onButtonUp.dispatch(hint);
		}

		hint.immovable = hint.multiTouch = true;
		hint.solid = hint.moves = false;
		hint.alpha = 0.00001;
		hint.label.alpha = (hitboxType != NONE) ? ClientPrefs.data.controlsAlpha : 0.00001;
		hint.canChangeLabelAlpha = false;
		hint.label.antialiasing = hint.antialiasing = ClientPrefs.data.antialiasing;
		hint.color = Color;
		#if FLX_DEBUG
		hint.ignoreDrawDebug = true;
		#end
		return hint;
	}

	function createHintGraphic(Width:Float, Height:Float, type:HitboxType, ?isLane:Bool = false):FlxGraphic
	{
		var shape:Shape = new Shape();
		shape.graphics.beginFill(0xFFFFFF);
		switch (hitboxType)
		{
			case NO_GRADIENT:
				var matrix:Matrix = new Matrix();
				matrix.createGradientBox(Width, Height, 0, 0, 0);

				if (isLane)
					shape.graphics.beginFill(0xFFFFFF);
				else
					shape.graphics.beginGradientFill(RADIAL, [0xFFFFFF, 0xFFFFFF], [0, 1], [60, 255], matrix, PAD, RGB, 0);
				shape.graphics.drawRect(0, 0, Width, Height);
				shape.graphics.endFill();
			case NO_GRADIENT_OLD:
				shape.graphics.lineStyle(10, 0xFFFFFF, 1);
				shape.graphics.drawRect(0, 0, Width, Height);
				shape.graphics.endFill();

			case GRADIENT:
				shape.graphics.lineStyle(3, 0xFFFFFF, 1);
				shape.graphics.drawRect(0, 0, Width, Height);
				shape.graphics.lineStyle(0, 0, 0);
				shape.graphics.drawRect(3, 3, Width - 6, Height - 6);
				shape.graphics.endFill();
				if (isLane)
					shape.graphics.beginFill(0xFFFFFF);
				else
					shape.graphics.beginGradientFill(RADIAL, [0xFFFFFF, FlxColor.TRANSPARENT], [1, 0], [0, 255], null, null, null, 0.5);
				shape.graphics.drawRect(3, 3, Width - 6, Height - 6);
				shape.graphics.endFill();
			case BARS_ONLY:
				if (isLane)
				{
					shape.graphics.lineStyle(10, 0xFFFFFF, 1);
					shape.graphics.drawRect(0, 0, Width, Height);
					shape.graphics.endFill();
				}
			default:
				
		}
		var bitmap:BitmapData = new BitmapData(Std.int(Width), Std.int(Height), true, 0);
		bitmap.draw(shape);

		return FlxG.bitmap.add(bitmap);
	}
}

enum HitboxType
{
	SOLID;
	GRADIENT;
	NO_GRADIENT;
	NO_GRADIENT_OLD;
	BARS_ONLY;
	NONE;
}
