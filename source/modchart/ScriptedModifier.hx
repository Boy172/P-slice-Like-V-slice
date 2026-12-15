package modchart;

import flixel.FlxSprite;
import mikolka.funkin.custom.NativeFileSystem;
#if HSCRIPT_ALLOWED
import psychlua.HScript;
import psychlua.HScript.CustomInterp;
#end

class ScriptedModifier extends Modifier
{
	var name:String;
	var prefix:String;
	var modName:String;
	var modUpdate:Bool = false;
	var modOrder:Int = DEFAULT;
	var modType:ModifierType = MISC_MOD;

	#if HSCRIPT_ALLOWED
	var script:Null<HScript> = null;
	#end

	public static function findScript(name:String):Null<String>
	{
		for (folder in Mods.directoriesWithFile(Paths.getSharedPath(), 'scripts/modifiers/'))
		{
			final path:String = folder + name + '.hx';
			if (NativeFileSystem.exists(path)) return path;
		}
		return null;
	}

	public static function listScripts():Array<String>
	{
		final names:Array<String> = [];
		for (folder in Mods.directoriesWithFile(Paths.getSharedPath(), 'scripts/modifiers/'))
		{
			for (file in NativeFileSystem.readDirectory(folder))
			{
				if (!file.endsWith('.hx')) continue;
				final name:String = file.substr(0, file.length - 3);
				if (!names.contains(name)) names.push(name);
			}
		}
		return names;
	}

	#if HSCRIPT_ALLOWED
	static function callOn(script:Null<HScript>, func:String, ?args:Array<Dynamic>):Dynamic
	{
		if (script == null) return null;
		try
		{
			@:privateAccess if (!script.exists(func)) return null;
			return script.call(func, args)?.returnValue;
		}
		catch (e:Dynamic)
		{
			trace('Modifier script error ($func): $e');
			return null;
		}
	}
	#end

	public function new(modMgr:ModManager, name:String = '', prefix:String = '', ?parent:Modifier)
	{
		this.prefix = prefix;

		modName = (this.name = name).toLowerCase();

		#if HSCRIPT_ALLOWED
		final scriptPath:Null<String> = findScript(name);

		if (scriptPath != null)
		{
			try
			{
				script = new HScript(null, scriptPath, null, true);
			}
			catch (e:Dynamic)
			{
				trace('Modifier script "$name" could not be loaded: $e');
				script = null;
			}
		}
		else trace('Modifier script "$name" could not be found');

		if (script != null)
		{
			script.set('NOTE_MOD', NOTE_MOD);
			script.set('MISC_MOD', MISC_MOD);

			script.set('FIRST', FIRST);
			script.set('PRE_REVERSE', PRE_REVERSE);
			script.set('REVERSE', REVERSE);
			script.set('POST_REVERSE', POST_REVERSE);
			script.set('DEFAULT', DEFAULT);
			script.set('LAST', LAST);

			try
			{
				script.execute();
			}
			catch (e:Dynamic)
			{
				trace('Modifier script "$name" failed to run: $e');
				script.destroy();
				script = null;
			}
		}

		if (script != null)
		{
			modName = (callOn(script, 'getName') ?? modName);

			modType = (callOn(script, 'getModType') ?? MISC_MOD);

			modOrder = (callOn(script, 'getOrder') ?? DEFAULT);

			modUpdate = (callOn(script, 'doesUpdate') ?? (modType == MISC_MOD));
		}
		#end

		super(modMgr, parent);

		#if HSCRIPT_ALLOWED
		@:privateAccess if (script != null) (cast script.interp : CustomInterp).parentInstance = this;
		callOn(script, 'onLoad', [modMgr, name, prefix, parent]);
		#end
	}

	public override function getOrder():Int return modOrder;

	public override function getName():String return modName;

	public override function doesUpdate():Bool return modUpdate;

	public override function getModType():ModifierType return modType;

	public override function getSubmods():Array<String>
	{
		#if HSCRIPT_ALLOWED
		return cast(callOn(script, 'getSubmods') ?? []);
		#else
		return [];
		#end
	}

	public override function getPos(time:Float, visualDiff:Float, timeDiff:Float, beat:Float, pos:Vector3, data:Int, player:Int, obj:FlxSprite)
	{
		#if HSCRIPT_ALLOWED
		return (callOn(script, 'getPos', [time, visualDiff, timeDiff, beat, pos, data, player, obj]) ?? pos);
		#else
		return pos;
		#end
	}

	public override function update(elapsed:Float):Void
	{
		#if HSCRIPT_ALLOWED
		callOn(script, 'onUpdate', [elapsed]);
		#end
	}

	public override function updateNote(beat, obj, pos, player)
	{
		#if HSCRIPT_ALLOWED
		callOn(script, 'updateNote', [beat, obj, pos, player]);
		#end
	}

	public override function updateReceptor(beat, obj, pos, player)
	{
		#if HSCRIPT_ALLOWED
		callOn(script, 'updateReceptor', [beat, obj, pos, player]);
		#end
	}

	public override function updateNoteSplash(beat, obj, pos, player)
	{
		#if HSCRIPT_ALLOWED
		callOn(script, 'updateNoteSplash', [beat, obj, pos, player]);
		#end
	}

	public override function updateSustainSplash(beat, obj, pos, player)
	{
		#if HSCRIPT_ALLOWED
		callOn(script, 'updateSustainSplash', [beat, obj, pos, player]);
		#end
	}

	public override function destroy():Void
	{
		#if HSCRIPT_ALLOWED
		callOn(script, 'destroy');
		script?.destroy();
		script = null;
		#end

		super.destroy();
	}
}
