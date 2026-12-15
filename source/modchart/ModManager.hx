package modchart;

import flixel.FlxSprite;
import flixel.FlxG;
import flixel.math.FlxPoint;
import haxe.ds.ObjectMap;

import modchart.modifiers.*;
import modchart.events.*;

class ModManager implements IFlxDestroyable
{

	public var enabled:Bool = false;

	var registering:Bool = false;

	static final extraBaseScales:ObjectMap<FlxSprite, FlxPoint> = new ObjectMap();
	static final extraVisuals:ObjectMap<FlxSprite, ModVisual> = new ObjectMap();

	public static function baseScaleOf(obj:FlxSprite):FlxPoint
	{
		if (obj is Note)
		{
			final note:Note = cast obj;
			if (!note.baseScaleReady)
			{
				note.baseScale.set(note.scale.x, note.scale.y);
				note.baseScaleReady = true;
			}
			return note.baseScale;
		}
		if (obj is StrumNote)
		{
			final strum:StrumNote = cast obj;
			if (!strum.baseScaleReady)
			{
				strum.baseScale.set(strum.scale.x, strum.scale.y);
				strum.baseScaleReady = true;
			}
			return strum.baseScale;
		}
		var point:Null<FlxPoint> = extraBaseScales.get(obj);
		if (point == null)
		{
			point = FlxPoint.get(obj.scale.x, obj.scale.y);
			extraBaseScales.set(obj, point);
		}
		return point;
	}

	public static function resetBaseScale(obj:FlxSprite):Void
	{
		extraBaseScales.remove(obj);
	}

	public static function dataOf(obj:FlxSprite):Int
	{
		if (obj is Note) return cast(obj, Note).noteData;
		if (obj is StrumNote) return cast(obj, StrumNote).noteData;
		if (obj is NoteSplash) return cast(obj, NoteSplash).noteData % Note.colArray.length;
		if (obj is SustainSplash) return cast(obj, SustainSplash).noteData;
		return 0;
	}

	public static function visualOf(obj:FlxSprite):ModVisual
	{
		if (obj is Note) return cast(obj, Note).rgbGraphics;
		if (obj is StrumNote) return cast(obj, StrumNote).rgbGraphics;
		if (obj is NoteSplash) return cast(obj, NoteSplash).rgbGraphics;
		if (obj is SustainSplash) return cast(obj, SustainSplash).rgbGraphics;
		var visual:Null<ModVisual> = extraVisuals.get(obj);
		if (visual == null)
		{
			visual = new ModVisual();
			extraVisuals.set(obj, visual);
		}
		return visual;
	}

	public static function applyFlash(obj:FlxSprite, visual:ModVisual):Void
	{
		if (visual.flash > 0)
		{
			final offset:Float = visual.flash * 255;
			obj.setColorTransform(1, 1, 1, 1, Std.int(offset), Std.int(offset), Std.int(offset), 0);
			visual.flashing = true;
		}
		else if (visual.flashing)
		{
			obj.setColorTransform(1, 1, 1, 1, 0, 0, 0, 0);
			visual.flashing = false;
		}
	}

	public function updateSplash(obj:FlxSprite, player:Int, beat:Float, pos:Vector3)
	{
		if (activeMods[player] == null) return;

		final visual:ModVisual = visualOf(obj);
		final isNoteSplash:Bool = (obj is NoteSplash);

		if (isNoteSplash && !visual.captured)
		{
			visual.baseAlpha = obj.alpha;
			visual.captured = true;
			resetBaseScale(obj);
		}

		visual.alpha = 1;
		baseScaleOf(obj);

		for (name in activeMods[player])
		{
			final mod:Modifier = notemodRegister.get(name);
			if (mod == null) continue;

			if (isNoteSplash) mod.updateNoteSplash(beat, cast obj, pos, player);
			else mod.updateSustainSplash(beat, cast obj, pos, player);
		}

		if (isNoteSplash) obj.alpha = visual.baseAlpha * visual.alpha;
	}

	public function registerEssentialModifiers()
	{
		registering = true;
		quickRegister(new ReverseModifier(this));
		quickRegister(new ConfusionModifier(this));
		quickRegister(new PerspectiveModifier(this));
		quickRegister(new OpponentModifier(this));
		registering = false;
	}

	public function registerDefaultModifiers()
	{
		registering = true;

		final quickRegs:Array<Class<NoteModifier>> = [

			FlipModifier,
			InvertModifier,
			DrunkModifier,
			SpiralModifier,
			TornadoModifier,
			BeatModifier,
			AlphaModifier,
			ReceptorScrollModifier,
			ScaleModifier,
			TransformModifier,
			InfinitePathModifier,
			AccelModifier,
			XModifier
		];

		for (mod in quickRegs)
			quickRegister(Type.createInstance(mod, [this]));

		quickRegister(new RotateModifier(this));
		quickRegister(new RotateModifier(this, 'center', Vector3.get(FlxG.width * 0.5, FlxG.height * 0.5)));
		quickRegister(new LocalRotateModifier(this, 'local'));
		quickRegister(new SubModifier("noteSpawnTime", this));
		setValue("noteSpawnTime", 2000);

		setValue("xmod", 1);
		for (i in 0...keys)
			setValue('xmod$i', 1);

		registering = false;
	}

	public function registerScriptedModifiers()
	{
		registering = true;

		for (name in ScriptedModifier.listScripts())
		{
			quickRegister(new ScriptedModifier(this, name));
			enabled = true;
		}

		registering = false;
	}

	private var state:PlayState;

	public var lanes:Int = 2;
	public var keys:Int = 4;
	public var receptors:Array<Array<StrumNote>> = [];
	public var timeline:EventTimeline = new EventTimeline();

	public var notemodRegister:Map<String, Modifier> = [];
	public var miscmodRegister:Map<String, Modifier> = [];

	public var register:Map<String, Modifier> = [];

	public var modArray:Array<Modifier> = [];

	public var activeMods:Array<Array<String>> = [[], []];

	inline public function quickRegister(mod:Modifier) registerMod(mod.getName(), mod);

	public function registerMod(modName:String, mod:Modifier, registerSubmods:Bool = true)
	{
		final isNoteMod:Bool = (mod.getModType() == NOTE_MOD);
		final modRegister:Map<String, Modifier> = (isNoteMod ? notemodRegister : miscmodRegister);

		if (modRegister.exists(modName))
		{
			trace('Modifier "$modName" is already registered');
			return;
		}

		modRegister.set(modName, mod);

		register.set(modName, mod);
		timeline.addMod(modName);
		modArray.push(mod);

		if (registerSubmods)
		{
			for (name in mod.submods.keys())
			{
				var submod = mod.submods.get(name);
				quickRegister(submod);
			}
		}

		setValue(modName, 0);
		modArray.sort((a, b) -> Std.int(a.getOrder() - b.getOrder()));

	}

	inline public function get(modName:String) return register.get(modName);

	inline public function getPercent(modName:String, player:Int) return register.get(modName).getPercent(player);

	inline public function getValue(modName:String, player:Int) return register.get(modName).getValue(player);

	inline public function setPercent(modName:String, val:Float, player:Int = -1) setValue(modName, val / 100, player);

	public function setValue(modName:String, val:Float, player:Int = -1)
	{
		if (!registering) enabled = true;

		if (player == -1)
		{
			for (pN in 0...lanes)
				setValue(modName, val, pN);
		}
		else
		{
			var daMod = register.get(modName);
			if (daMod == null)
			{
				FlxG.log.error('mod [$modName] is not real or was not registered');

				return;
			}

			var mod = daMod.parent == null ? daMod : daMod.parent;
			var name = mod.getName();

			if (activeMods[player] == null) activeMods[player] = [];

			register.get(modName).setValue(val, player);

			if (!activeMods[player].contains(name) && mod.shouldExecute(player, val))
			{
				if (daMod.getName() != name) activeMods[player].push(daMod.getName());
				activeMods[player].push(name);
			}
			else if (!mod.shouldExecute(player, val))
			{

				var modParent = daMod.parent;
				if (modParent == null)
				{
					for (name => mod in daMod.submods)
					{
						modParent = daMod;
						break;
					}
				}
				if (daMod != modParent) activeMods[player].remove(daMod.getName());
				if (modParent != null)
				{
					if (modParent.shouldExecute(player, modParent.getValue(player)))
					{
						activeMods[player].sort((a, b) -> Std.int(register.get(a).getOrder() - register.get(b).getOrder()));
						return;
					}
					for (subname => submod in modParent.submods)
					{
						if (submod.shouldExecute(player, submod.getValue(player)))
						{
							activeMods[player].sort((a, b) -> Std.int(register.get(a).getOrder() - register.get(b).getOrder()));
							return;
						}
					}
					activeMods[player].remove(modParent.getName());
				}
				else activeMods[player].remove(daMod.getName());
			}

			activeMods[player].sort((a, b) -> Std.int(register.get(a).getOrder() - register.get(b).getOrder()));
		}
	}

	public function new(state:PlayState)
	{
		this.state = state;
	}

	public function update(elapsed:Float)
	{
		for (mod in modArray)
		{
			if (mod.active && mod.doesUpdate()) mod.update(elapsed);
		}
	}

	public function updateTimeline(curStep:Float) timeline.update(curStep);

	public function captureBases():Void
	{
		if (receptors == null) return;
		for (group in receptors)
		{
			if (group == null) continue;
			for (strum in group)
			{
				if (strum == null || strum.baseCenterReady) continue;
				strum.baseCenterX = strum.x + strum.width * .5;
				strum.baseCenterReady = true;
			}
		}
	}

	public function getBaseX(direction:Int, player:Int):Float
	{
		if (receptors != null && player >= 0 && player < receptors.length)
		{
			final group:Array<StrumNote> = receptors[player];
			if (group != null && direction >= 0 && direction < group.length)
			{
				final strum:StrumNote = group[direction];
				if (strum != null && strum.baseCenterReady) return strum.baseCenterX;
			}
		}
		return (getCenterX(player, keys) + getStrumX(direction, keys));
	}

	public function getLaneCenterX(player:Int):Float
	{
		return (getBaseX(0, player) + getBaseX(keys - 1, player)) * .5;
	}

	public static inline function getCenterX(player:Int, keys:Int):Float
	{
		return switch (player)
		{
			case 0:
				(ClientPrefs.data.middleScroll ? FlxG.width * 0.5 - 3 : FlxG.width - Note.swagWidth * (keys / 2) - 100 - 3);
			case 1:
				(Note.swagWidth * (keys / 2) + 100 - 3);
			default:
				(FlxG.width * 0.5 - 3);
		}
	}

	public static inline function getStrumX(direction:Int, keys:Int):Float
	{
		return (Note.swagWidth * (direction - (keys / 2) + .5));
	}

	public static inline function getBaseY():Float
	{
		return (Note.swagWidth * .5 + 50);
	}

	public function updateObject(beat:Float, obj:FlxSprite, pos:Vector3, player:Int)
	{
		final note:Note = (obj is Note ? cast obj : null);

		obj.x = (pos.x - obj.width * .5);

		if (note != null && note.isSustainNote)
		{
			note.y = pos.y;
		}
		else
		{
			obj.y = (pos.y - obj.height * .5);
		}

		if (activeMods[player] != null)
		{
			for (name in activeMods[player])
			{
				var mod:Modifier = notemodRegister.get(name);
				if (mod == null || !obj.active) continue;

				if (obj is Note) mod.updateNote(beat, cast obj, pos, player);
				else if (obj is StrumNote) mod.updateReceptor(beat, cast obj, pos, player);
				else if (obj is NoteSplash) mod.updateNoteSplash(beat, cast obj, pos, player);
				else if (obj is SustainSplash) mod.updateSustainSplash(beat, cast obj, pos, player);
			}
		}

		obj.centerOrigin();
		obj.centerOffsets();

		if (note != null)
		{
			if (note.isSustainNote) note.origin.y = note.offset.y = 0;
		}
	}

	public inline function getBaseVisPosD(diff:Float, songSpeed:Float = 1)
	{
		return (0.45 * (diff) * songSpeed);
	}

	public inline function getVisPos(songPos:Float = 0, strumTime:Float = 0, songSpeed:Float = 1)
	{
		return -getBaseVisPosD(songPos - strumTime, songSpeed);
	}

	public function getPos(time:Float, diff:Float, tDiff:Float, beat:Float, data:Int, player:Int, obj:FlxSprite, ?exclusions:Array<String>, ?pos:Vector3):Vector3
	{
		if (pos == null) pos = Vector3.get();

		if (!obj.active) return pos;

		pos.setTo(getBaseX(data, player), getBaseY() + diff, 0);

		if (activeMods[player] != null)
		{
			for (name in activeMods[player])
			{
				if (!obj.active || exclusions?.contains(name)) continue;

				var mod:Modifier = notemodRegister.get(name);
				if (mod == null) continue;

				pos = mod.getPos(time, diff, tDiff, beat, pos, data, player, obj);
			}
		}

		return pos;
	}

	public function queueEaseP(step:Float, endStep:Float, modName:String, percent:Float, style:String = 'linear', player:Int = -1,
			?startVal:Float) queueEase(step, endStep, modName, percent * 0.01, style, player, startVal * 0.01);

	public function queueSetP(step:Float, modName:String, percent:Float, player:Int = -1) queueSet(step, modName, percent * 0.01, player);

	public function queueEase(step:Float, endStep:Float, modName:String, target:Float, style:String = 'linear', player:Int = -1, ?startVal:Float)
	{
		enabled = true;
		if (player == -1)
		{
			for (p in 0...lanes)
			{
				queueEase(step, endStep, modName, target, style, p, startVal);
			}
		}
		else
		{
			final easeFunc = MathUtil.getEaseFromString(style);

			timeline.addEvent(new EaseEvent(step, endStep, modName, target, easeFunc, player, this));
		}
	}

	public function queueSet(step:Float, modName:String, target:Float, player:Int = -1)
	{
		enabled = true;
		if (player == -1)
		{
			for (p in 0...lanes)
			{
				queueSet(step, modName, target, p);
			}
		}
		else timeline.addEvent(new SetEvent(step, modName, target, player, this));
	}

	public function queueFunc(step:Float, endStep:Float, callback:(CallbackEvent, Float) -> Void)
	{
		enabled = true;
		timeline.addEvent(new StepCallbackEvent(step, endStep, callback, this));
	}

	public function queueFuncOnce(step:Float, callback:(CallbackEvent, Float) -> Void)
	{
		enabled = true;
		timeline.addEvent(new CallbackEvent(step, callback, this));
	}

	public function destroy():Void
	{
		modArray = FlxDestroyUtil.destroyArray(modArray);
	}
}
