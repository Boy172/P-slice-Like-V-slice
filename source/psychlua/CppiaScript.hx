package psychlua;

#if CPPIA_ALLOWED
import cpp.cppia.Module;
import flixel.FlxBasic;
import states.PlayState;
import sys.FileSystem;
import sys.io.File;

@:cppFileCode('#include <signal.h>\n#include <pthread.h>')
class CppiaScript
{
	static final MAX_ERRORS:Int = 5;
	static var loading:Array<CppiaScript> = null;
	static var modules:Map<String, Module> = [];
	static var stamps:Map<String, String> = [];

	public var origin:String;
	public var closed:Bool = false;
	public var game(get, never):PlayState;

	var callbackCache:Map<String, Dynamic> = [];
	var errorCounts:Map<String, Int> = [];

	public function new()
	{
		if (loading != null)
			loading.push(this);
	}

	function get_game():PlayState
		return PlayState.instance;

	public function add(object:FlxBasic):FlxBasic
		return game.add(object);

	public function insert(position:Int, object:FlxBasic):FlxBasic
		return game.insert(position, object);

	public function remove(object:FlxBasic):FlxBasic
		return game.remove(object, true);

	public function addBehindGF(object:FlxBasic):FlxBasic
		return game.insert(game.members.indexOf(game.gfGroup), object);

	public function addBehindDad(object:FlxBasic):FlxBasic
		return game.insert(game.members.indexOf(game.dadGroup), object);

	public function addBehindBF(object:FlxBasic):FlxBasic
		return game.insert(game.members.indexOf(game.boyfriendGroup), object);

	public function close():Void
		closed = true;

	public function getCallback(name:String):Dynamic
	{
		if (!callbackCache.exists(name))
			callbackCache.set(name, Reflect.field(this, name));
		return callbackCache.get(name);
	}

	public function registerError(name:String):Bool
	{
		final count:Int = (errorCounts.exists(name) ? errorCounts.get(name) : 0) + 1;
		errorCounts.set(name, count);
		if (count < MAX_ERRORS)
			return false;
		callbackCache.set(name, null);
		return true;
	}

	static function restoreCrashSignal():Void
	{
		untyped __cpp__('{ sigset_t signals; sigemptyset(&signals); sigaddset(&signals, SIGSEGV); pthread_sigmask(SIG_UNBLOCK, &signals, 0); }');
	}

	public function invoke(callback:Dynamic, args:Array<Dynamic>):Dynamic
	{
		final count:Int = untyped __cpp__("{0}->__ArgCount()", callback);
		if (args == null)
			args = [];
		try
		{
			return Reflect.callMethod(this, callback, count >= 0 && args.length > count ? args.slice(0, count) : args);
		}
		catch (e:Dynamic)
		{
			restoreCrashSignal();
			if (Std.string(e) == 'hxSehException')
				throw 'Null Object Reference';
			throw e;
		}
	}

	public static function load(path:String):Array<CppiaScript>
	{
		final info = FileSystem.stat(path);
		final stamp:String = info.mtime.getTime() + ':' + info.size;
		var module:Module = modules.get(path);
		if (module == null || stamps.get(path) != stamp)
		{
			module = Module.fromData(File.getBytes(path).getData());
			module.boot();
			modules.set(path, module);
			stamps.set(path, stamp);
		}

		final created:Array<CppiaScript> = [];
		loading = created;
		try
		{
			module.run();
		}
		catch (e:Dynamic)
		{
			loading = null;
			restoreCrashSignal();
			throw e;
		}
		loading = null;

		for (script in created)
			script.origin = path;
		return created;
	}
}
#end
