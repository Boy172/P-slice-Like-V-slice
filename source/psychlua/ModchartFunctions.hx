package psychlua;

import modchart.ModManager;
import modchart.events.CallbackEvent;

class ModchartFunctions
{
	static inline function manager():ModManager
	{
		return PlayState.instance != null ? PlayState.instance.modManager : null;
	}

	static function fail(name:String, msg:String):Void
	{
		FunkinLua.luaTrace(name + ': ' + msg, false, false, FlxColor.RED);
	}

	static function validPlayer(player:Null<Int>):Int
	{
		return player == null ? -1 : player;
	}

	public static function implement(funk:FunkinLua)
	{
		var lua = funk.lua;

		Lua_helper.add_callback(lua, 'modchartEnable', function(?enabled:Bool = true) {
			var mm = manager();
			if (mm == null) return false;
			mm.enabled = enabled;
			return true;
		});

		Lua_helper.add_callback(lua, 'modchartEnabled', function() {
			var mm = manager();
			return mm != null && mm.enabled;
		});

		Lua_helper.add_callback(lua, 'modifierExists', function(name:String) {
			var mm = manager();
			return mm != null && mm.register.exists(name);
		});

		Lua_helper.add_callback(lua, 'getModifierNames', function() {
			var mm = manager();
			var names:Array<String> = [];
			if (mm != null) for (name in mm.register.keys()) names.push(name);
			names.sort((a, b) -> a < b ? -1 : (a > b ? 1 : 0));
			return names;
		});

		Lua_helper.add_callback(lua, 'getModifierValue', function(name:String, ?player:Int = 0):Float {
			var mm = manager();
			if (mm == null || !mm.register.exists(name))
			{
				fail('getModifierValue', 'modifier "' + name + '" does not exist');
				return 0;
			}
			return mm.getValue(name, player);
		});

		Lua_helper.add_callback(lua, 'getModifierPercent', function(name:String, ?player:Int = 0):Float {
			var mm = manager();
			if (mm == null || !mm.register.exists(name))
			{
				fail('getModifierPercent', 'modifier "' + name + '" does not exist');
				return 0;
			}
			return mm.getPercent(name, player);
		});

		Lua_helper.add_callback(lua, 'setModifierValue', function(name:String, value:Float, ?player:Int) {
			var mm = manager();
			if (mm == null || !mm.register.exists(name))
			{
				fail('setModifierValue', 'modifier "' + name + '" does not exist');
				return false;
			}
			mm.setValue(name, value, validPlayer(player));
			return true;
		});

		Lua_helper.add_callback(lua, 'setModifierPercent', function(name:String, percent:Float, ?player:Int) {
			var mm = manager();
			if (mm == null || !mm.register.exists(name))
			{
				fail('setModifierPercent', 'modifier "' + name + '" does not exist');
				return false;
			}
			mm.setPercent(name, percent, validPlayer(player));
			return true;
		});

		Lua_helper.add_callback(lua, 'resetModifiers', function(?player:Int) {
			var mm = manager();
			if (mm == null) return false;
			var p = validPlayer(player);
			for (name in mm.register.keys()) mm.setValue(name, 0, p);
			return true;
		});

		Lua_helper.add_callback(lua, 'queueEase', function(step:Float, endStep:Float, name:String, target:Float, ?style:String = 'linear', ?player:Int, ?startValue:Float) {
			var mm = manager();
			if (mm == null || !mm.register.exists(name))
			{
				fail('queueEase', 'modifier "' + name + '" does not exist');
				return false;
			}
			mm.queueEase(step, endStep, name, target, style == null ? 'linear' : style, validPlayer(player), startValue);
			return true;
		});

		Lua_helper.add_callback(lua, 'queueEasePercent', function(step:Float, endStep:Float, name:String, percent:Float, ?style:String = 'linear', ?player:Int, ?startPercent:Float) {
			var mm = manager();
			if (mm == null || !mm.register.exists(name))
			{
				fail('queueEasePercent', 'modifier "' + name + '" does not exist');
				return false;
			}
			mm.queueEase(step, endStep, name, percent * 0.01, style == null ? 'linear' : style, validPlayer(player), startPercent == null ? null : startPercent * 0.01);
			return true;
		});

		Lua_helper.add_callback(lua, 'queueSet', function(step:Float, name:String, value:Float, ?player:Int) {
			var mm = manager();
			if (mm == null || !mm.register.exists(name))
			{
				fail('queueSet', 'modifier "' + name + '" does not exist');
				return false;
			}
			mm.queueSet(step, name, value, validPlayer(player));
			return true;
		});

		Lua_helper.add_callback(lua, 'queueSetPercent', function(step:Float, name:String, percent:Float, ?player:Int) {
			var mm = manager();
			if (mm == null || !mm.register.exists(name))
			{
				fail('queueSetPercent', 'modifier "' + name + '" does not exist');
				return false;
			}
			mm.queueSet(step, name, percent * 0.01, validPlayer(player));
			return true;
		});

		Lua_helper.add_callback(lua, 'queueFunction', function(step:Float, funcName:String) {
			var mm = manager();
			if (mm == null) return false;
			mm.queueFuncOnce(step, function(event:CallbackEvent, curStep:Float) {
				funk.call(funcName, [curStep]);
			});
			return true;
		});

		Lua_helper.add_callback(lua, 'queueFunctionRange', function(step:Float, endStep:Float, funcName:String) {
			var mm = manager();
			if (mm == null) return false;
			mm.queueFunc(step, endStep, function(event:CallbackEvent, curStep:Float) {
				funk.call(funcName, [curStep]);
			});
			return true;
		});
	}
}
