package states.editors.content;

import mikolka.funkin.custom.NativeFileSystem;
import psychlua.ModchartSprite;
import psychlua.LuaUtils;
#if HSCRIPT_ALLOWED
import psychlua.HScript;
#end

class StageScriptPreview
{
	static final KEYWORDS:Array<String> = [
		'if', 'while', 'for', 'function', 'and', 'or', 'not', 'return', 'until', 'elseif', 'in', 'then', 'else', 'do', 'end', 'repeat', 'local', 'break'
	];

	public var back:Array<FlxSprite> = [];
	public var front:Array<FlxSprite> = [];
	public var errors:Array<String> = [];
	public var info:Array<String> = [];
	public var entries:Array<{name:String, sprite:FlxSprite}> = [];

	var host:StageEditorState;
	var sprites:Map<String, FlxSprite> = [];

	#if LUA_ALLOWED
	var lua:Null<State> = null;
	#end

	public function new(host:StageEditorState)
	{
		this.host = host;
	}

	public static function readScript(stage:String, ext:String):Null<String>
	{
		var key:String = 'stages/$stage.$ext';
		var path:String = Paths.modFolders(key);
		if (!NativeFileSystem.exists(path))
			path = Paths.getSharedPath(key);
		if (!NativeFileSystem.exists(path))
			return null;
		return NativeFileSystem.getContent(path);
	}

	public function clear():Void
	{
		#if LUA_ALLOWED
		if (lua != null)
		{
			Lua.close(lua);
			lua = null;
		}
		#end

		for (spr in back)
			if (spr != null)
				spr.destroy();
		for (spr in front)
			if (spr != null)
				spr.destroy();
		back = [];
		front = [];
		sprites.clear();
		errors = [];
		info = [];
		entries = [];
	}

	public function update(elapsed:Float):Void
	{
		for (spr in back)
			if (spr != null && spr.exists && spr.active)
				spr.update(elapsed);
		for (spr in front)
			if (spr != null && spr.exists && spr.active)
				spr.update(elapsed);
	}

	public function drawBack():Void
	{
		for (spr in back)
			if (spr != null && spr.exists && spr.visible)
				spr.draw();
	}

	public function drawFront():Void
	{
		for (spr in front)
			if (spr != null && spr.exists && spr.visible)
				spr.draw();
	}

	public function run(luaCode:Null<String>, hxCode:Null<String>):Void
	{
		clear();

		#if LUA_ALLOWED
		if (luaCode != null && luaCode.trim().length > 0)
		{
			var errorsBefore:Int = errors.length;
			try
			{
				runLua(luaCode);
			}
			catch (e:Dynamic)
			{
				errors.push('Lua preview: $e');
			}
			info.push('lua: ${sprites.keys().hasNext() ? Lambda.count(sprites) : 0} sprites, ${back.length + front.length} added' + (errors.length > errorsBefore ? ', ERROR: ' + errors[errors.length - 1] : ''));
		}
		else
			info.push('lua: not found');
		#end

		#if HSCRIPT_ALLOWED
		if (hxCode != null && hxCode.trim().length > 0)
		{
			var errorsBefore:Int = errors.length;
			var addedBefore:Int = back.length + front.length;
			try
			{
				runHScript(hxCode);
			}
			catch (e:Dynamic)
			{
				errors.push('HScript preview: $e');
			}
			info.push('hx: ${back.length + front.length - addedBefore} added' + (errors.length > errorsBefore ? ', ERROR: ' + errors[errors.length - 1] : ''));
		}
		else
			info.push('hx: not found');
		#end
	}

	function removeEntry(spr:FlxSprite):Void
	{
		for (entry in entries.copy())
			if (entry.sprite == spr)
				entries.remove(entry);
	}

	function getCharacter(name:String):Null<FlxSprite>
	{
		return switch (name)
		{
			case 'boyfriend': host.boyfriend;
			case 'dad': host.dad;
			case 'gf': host.gf;
			default: null;
		}
	}

	function getObject(name:String):Null<FlxSprite>
	{
		var spr:Null<FlxSprite> = sprites.get(name);
		return spr != null ? spr : getCharacter(name);
	}

	function resolvePath(path:String):{target:Dynamic, field:String, owned:Bool}
	{
		var parts:Array<String> = path.split('.');
		var root:Null<FlxSprite> = getObject(parts[0]);
		var owned:Bool = sprites.exists(parts[0]);
		if (root == null)
			return null;
		if (parts.length == 1)
			return {target: root, field: '', owned: owned};
		var target:Dynamic = root;
		for (i in 1...parts.length - 1)
		{
			target = Reflect.getProperty(target, parts[i]);
			if (target == null)
				return null;
		}
		return {target: target, field: parts[parts.length - 1], owned: owned};
	}

	#if LUA_ALLOWED
	function runLua(code:String):Void
	{
		var state:State = LuaL.newstate();
		lua = state;
		LuaL.openlibs(state);

		var set = function(name:String, value:Dynamic)
		{
			Convert.toLua(state, value);
			Lua.setglobal(state, name);
		};

		set('Function_StopLua', LuaUtils.Function_StopLua);
		set('Function_StopHScript', LuaUtils.Function_StopHScript);
		set('Function_StopAll', LuaUtils.Function_StopAll);
		set('Function_Stop', LuaUtils.Function_Stop);
		set('Function_Continue', LuaUtils.Function_Continue);
		set('luaDebugMode', false);
		set('screenWidth', FlxG.width);
		set('screenHeight', FlxG.height);
		set('curStage', host.lastLoadedStage);
		set('isStoryMode', false);
		set('songName', '');
		set('downscroll', ClientPrefs.data.downScroll);
		set('middlescroll', ClientPrefs.data.middleScroll);
		set('lowQuality', ClientPrefs.data.lowQuality);
		set('shadersEnabled', ClientPrefs.data.shaders);
		set('flashingLights', ClientPrefs.data.flashing);
		set('cameraZoomOnBeat', ClientPrefs.data.camZooms);
		set('currentModDirectory', Mods.currentModDirectory);
		set('defaultBoyfriendX', host.stageJson.boyfriend[0]);
		set('defaultBoyfriendY', host.stageJson.boyfriend[1]);
		set('defaultOpponentX', host.stageJson.opponent[0]);
		set('defaultOpponentY', host.stageJson.opponent[1]);
		set('defaultGirlfriendX', host.stageJson.girlfriend[0]);
		set('defaultGirlfriendY', host.stageJson.girlfriend[1]);

		var noop:Dynamic = function(?a:Dynamic, ?b:Dynamic, ?c:Dynamic, ?d:Dynamic, ?e:Dynamic, ?f:Dynamic, ?g:Dynamic, ?h:Dynamic, ?i:Dynamic, ?j:Dynamic, ?k:Dynamic, ?l:Dynamic)
		{
			return null;
		};
		var pattern:EReg = ~/(^|[^\.:A-Za-z0-9_])([A-Za-z_][A-Za-z0-9_]*)\s*\(/;
		var rest:String = code;
		var seen:Array<String> = [];
		while (pattern.match(rest))
		{
			var name:String = pattern.matched(2);
			rest = pattern.matchedRight();
			if (KEYWORDS.contains(name) || seen.contains(name))
				continue;
			seen.push(name);
			Lua.getglobal(state, name);
			var existing:Int = Lua.type(state, -1);
			Lua.pop(state, 1);
			if (existing == Lua.LUA_TNIL)
				Lua_helper.add_callback(state, name, noop);
		}

		var reg = function(name:String, fn:Dynamic) Lua_helper.add_callback(state, name, fn);

		reg('makeLuaSprite', function(tag:String, ?image:String = null, ?x:Float = 0, ?y:Float = 0)
		{
			tag = tag.replace('.', '');
			var spr:ModchartSprite = new ModchartSprite(x, y);
			if (image != null && image.length > 0)
				spr.loadGraphic(Paths.image(image));
			sprites.set(tag, spr);
		});
		reg('makeAnimatedLuaSprite', function(tag:String, ?image:String = null, ?x:Float = 0, ?y:Float = 0, ?spriteType:String = 'auto')
		{
			tag = tag.replace('.', '');
			var spr:ModchartSprite = new ModchartSprite(x, y);
			if (image != null && image.length > 0)
				LuaUtils.loadFrames(spr, image, spriteType);
			sprites.set(tag, spr);
		});
		reg('makeGraphic', function(obj:String, width:Int = 256, height:Int = 256, color:String = 'FFFFFF')
		{
			var spr:Null<FlxSprite> = sprites.get(obj);
			if (spr != null)
				spr.makeGraphic(width, height, CoolUtil.colorFromString(color));
		});
		reg('addAnimationByPrefix', function(obj:String, name:String, prefix:String, framerate:Float = 24, loop:Bool = true)
		{
			var spr:Null<FlxSprite> = sprites.get(obj);
			if (spr == null)
				return;
			spr.animation.addByPrefix(name, prefix, framerate, loop);
			if (spr.animation.curAnim == null)
				spr.animation.play(name, true);
		});
		reg('addAnimationByIndices', function(obj:String, name:String, prefix:String, indices:String, framerate:Float = 24, loop:Bool = false)
		{
			var spr:Null<FlxSprite> = sprites.get(obj);
			if (spr == null)
				return;
			var list:Array<Int> = [];
			for (part in indices.split(','))
			{
				var value:Null<Int> = Std.parseInt(part.trim());
				if (value != null)
					list.push(value);
			}
			spr.animation.addByIndices(name, prefix, list, '', framerate, loop);
			if (spr.animation.curAnim == null)
				spr.animation.play(name, true);
		});
		reg('addAnimation', function(obj:String, name:String, frames:Array<Dynamic>, framerate:Float = 24, loop:Bool = true)
		{
			var spr:Null<FlxSprite> = sprites.get(obj);
			if (spr == null)
				return;
			var list:Array<Int> = [];
			for (frame in frames)
				list.push(Std.int(frame));
			spr.animation.add(name, list, framerate, loop);
			if (spr.animation.curAnim == null)
				spr.animation.play(name, true);
		});
		reg('objectPlayAnimation', function(obj:String, name:String, forced:Bool = false, ?startFrame:Int = 0)
		{
			var spr:Null<FlxSprite> = sprites.get(obj);
			if (spr != null && spr.animation.exists(name))
				spr.animation.play(name, forced, false, startFrame);
		});
		reg('addLuaSprite', function(tag:String, ?inFront:Bool = false)
		{
			var spr:Null<FlxSprite> = sprites.get(tag);
			if (spr == null)
				return;
			back.remove(spr);
			front.remove(spr);
			removeEntry(spr);
			entries.push({name: tag, sprite: spr});
			if (inFront)
				front.push(spr);
			else
				back.push(spr);
		});
		reg('removeLuaSprite', function(tag:String, destroy:Bool = true)
		{
			var spr:Null<FlxSprite> = sprites.get(tag);
			if (spr == null)
				return;
			back.remove(spr);
			front.remove(spr);
			removeEntry(spr);
			if (destroy)
			{
				spr.destroy();
				sprites.remove(tag);
			}
		});
		reg('luaSpriteExists', function(tag:String) return sprites.exists(tag));
		reg('checkFileExists', function(filename:String, ?absolute:Bool = false)
		{
			if (absolute)
				return NativeFileSystem.exists(filename);
			return NativeFileSystem.exists(Paths.getPath(filename, TEXT));
		});
		reg('playAnim', function(obj:String, name:String, ?forced:Bool = false, ?reverse:Bool = false, ?startFrame:Int = 0)
		{
			var spr:Null<FlxSprite> = sprites.get(obj);
			if (spr == null || !spr.animation.exists(name))
				return false;
			spr.animation.play(name, forced, reverse, startFrame);
			return true;
		});
		reg('debugPrint', function(?text:Dynamic = '', ?color:String = 'WHITE')
		{
			info.push('print: ' + Std.string(text));
		});
		reg('scaleObject', function(obj:String, x:Float, y:Float, updateHitbox:Bool = true)
		{
			var spr:Null<FlxSprite> = sprites.get(obj);
			if (spr == null)
				return;
			spr.scale.set(x, y);
			if (updateHitbox)
				spr.updateHitbox();
		});
		reg('setGraphicSize', function(obj:String, x:Float, y:Float = 0, updateHitbox:Bool = true)
		{
			var spr:Null<FlxSprite> = sprites.get(obj);
			if (spr == null)
				return;
			spr.setGraphicSize(x, y);
			if (updateHitbox)
				spr.updateHitbox();
		});
		reg('updateHitbox', function(obj:String)
		{
			var spr:Null<FlxSprite> = sprites.get(obj);
			if (spr != null)
				spr.updateHitbox();
		});
		reg('setScrollFactor', function(obj:String, scrollX:Float, scrollY:Float)
		{
			var spr:Null<FlxSprite> = sprites.get(obj);
			if (spr != null)
				spr.scrollFactor.set(scrollX, scrollY);
		});
		reg('screenCenter', function(obj:String, pos:String = 'xy')
		{
			var spr:Null<FlxSprite> = sprites.get(obj);
			if (spr == null)
				return;
			switch (pos.trim().toLowerCase())
			{
				case 'x':
					spr.screenCenter(X);
				case 'y':
					spr.screenCenter(Y);
				default:
					spr.screenCenter(XY);
			}
		});
		reg('setProperty', function(variable:String, value:Dynamic)
		{
			var resolved = resolvePath(variable);
			if (resolved == null || !resolved.owned || resolved.field == '')
				return;
			Reflect.setProperty(resolved.target, resolved.field, value);
		});
		reg('getProperty', function(variable:String):Dynamic
		{
			var resolved = resolvePath(variable);
			if (resolved == null)
				return null;
			if (resolved.field == '')
				return null;
			return Reflect.getProperty(resolved.target, resolved.field);
		});
		reg('getPropertyFromClass', function(className:String, variable:String):Dynamic
		{
			if (className == 'flixel.FlxG')
			{
				if (variable == 'width')
					return FlxG.width;
				if (variable == 'height')
					return FlxG.height;
			}
			return null;
		});
		reg('getRandomInt', function(min:Int, max:Int = 0) return FlxG.random.int(min, max));
		reg('getRandomFloat', function(min:Float, max:Float = 1) return FlxG.random.float(min, max));
		reg('getObjectOrder', function(obj:String) return 0);

		if (LuaL.dostring(state, code) != Lua.LUA_OK)
		{
			errors.push('Lua: ' + Lua.tostring(state, -1));
			Lua.pop(state, 1);
			return;
		}

		for (func in ['onCreate', 'onCreatePost'])
		{
			Lua.getglobal(state, func);
			if (Lua.type(state, -1) != Lua.LUA_TFUNCTION)
			{
				Lua.pop(state, 1);
				continue;
			}
			if (Lua.pcall(state, 0, 0, 0) != Lua.LUA_OK)
			{
				errors.push('Lua $func: ' + Lua.tostring(state, -1));
				Lua.pop(state, 1);
			}
		}
	}
	#end

	#if HSCRIPT_ALLOWED
	function runHScript(code:String):Void
	{
		var camerasBefore:Array<FlxCamera> = FlxG.cameras.list.copy();
		var membersBefore:Array<flixel.FlxBasic> = host.members.copy();
		var script:Null<HScript> = null;

		try
		{
			script = new HScript(null, code + '\n');
			for (func in ['onCreate', 'onCreatePost'])
			{
				@:privateAccess if (script.exists(func))
					script.call(func, []);
			}
		}
		catch (e:Dynamic)
		{
			errors.push('HScript: $e');
		}

		for (cam in FlxG.cameras.list.copy())
			if (!camerasBefore.contains(cam))
				FlxG.cameras.remove(cam, false);

		for (member in host.members.copy())
		{
			if (member == null || membersBefore.contains(member))
				continue;
			host.remove(member, true);
			if (Std.isOfType(member, FlxSprite))
			{
				var spr:FlxSprite = cast member;
				spr.cameras = [FlxG.camera];
				front.push(spr);
				entries.push({name: 'hx sprite ' + (entries.length + 1), sprite: spr});
			}
		}

		if (script != null)
			script.destroy();
	}
	#end
}
