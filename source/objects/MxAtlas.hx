package objects;

#if flxanimate
import animate.FlxAnimateAssets;
import animate.FlxAnimateFrames;
import haxe.io.Path;

using StringTools;

class MxAtlas extends animate.FlxAnimate implements IAtlas
{
	static var assetsHooked:Bool = false;

	public static function isRequired(key:String):Bool
	{
		var animFile:String = Paths.getPath('images/$key/Animation.json', TEXT);
		if (!NativeFileSystem.exists(animFile))
			return false;

		var dir:String = Path.directory(animFile);
		if (NativeFileSystem.exists('$dir/metadata.json')
			|| !NativeFileSystem.exists('$dir/spritemap1.json')
			|| NativeFileSystem.exists('$dir/spritemap2.json'))
			return true;

		var text:String = NativeFileSystem.getContent(animFile);
		return text != null && (text.indexOf('"MX"') != -1 || text.indexOf('"Matrix"') != -1);
	}

	public static function create(key:String):IAtlas
	{
		if (isRequired(key))
			return new MxAtlas();
		return new LegacyAtlas();
	}

	public static function loadInto(atlas:IAtlas, key:String):Void
	{
		if (atlas is MxAtlas)
			(cast atlas : MxAtlas).loadFromFolder(key);
		else
			Paths.loadAnimateAtlas((cast atlas : LegacyAtlas), key);
	}

	public function new(x:Float = 0, y:Float = 0)
	{
		super(x, y);
	}

	public function loadFromFolder(key:String):Bool
	{
		hookAssets();

		var animFile:String = Paths.getPath('images/$key/Animation.json', TEXT);
		if (!NativeFileSystem.exists(animFile))
		{
			trace('$animFile is missing!!');
			return false;
		}

		var dir:String = Path.directory(animFile);
		var spritemaps:Array<SpritemapInput> = [];
		for (i in 0...100)
		{
			var name:String = i == 0 ? 'spritemap' : 'spritemap$i';
			if (!NativeFileSystem.exists('$dir/$name.json'))
			{
				if (i > 1)
					break;
				continue;
			}

			var graphic = Paths.image('$key/$name');
			if (graphic == null)
			{
				trace('Missing spritemap image $key/$name');
				continue;
			}
			spritemaps.push({source: graphic, json: readText('$dir/$name.json')});
		}

		if (spritemaps.length == 0)
		{
			trace('No spritemaps found in $dir');
			return false;
		}

		var metadata:String = NativeFileSystem.exists('$dir/metadata.json') ? readText('$dir/metadata.json') : null;
		var symbols:Array<String> = metadata != null ? listSymbols('$dir/LIBRARY') : null;
		var collection:FlxAnimateFrames = null;

		@:privateAccess
		{
			collection = FlxAnimateFrames._fromAnimateInput(readText(animFile), spritemaps, metadata, dir, metadata == null, symbols, null);
			FlxAnimateFrames._cachedAtlases.remove(dir);
		}

		if (collection == null)
		{
			trace('Could not build atlas $key');
			return false;
		}

		collection.parent.persist = true;
		collection.parent.destroyOnNoUse = false;
		frames = collection;
		return true;
	}

	static function readText(path:String):String
		return NativeFileSystem.getContent(path).replace(String.fromCharCode(0xFEFF), '');

	static function hookAssets():Void
	{
		if (assetsHooked)
			return;
		assetsHooked = true;

		var fallback = FlxAnimateAssets.getText;
		FlxAnimateAssets.getText = function(path:String):Null<String>
		{
			return NativeFileSystem.exists(path) ? NativeFileSystem.getContent(path) : fallback(path);
		};
	}

	static function listSymbols(dir:String):Array<String>
	{
		var found:Array<String> = [];
		var prefix:String = '$dir/';

		if (!dir.startsWith('mods') && NativeFileSystem.openFlAssets != null)
		{
			for (path in NativeFileSystem.openFlAssets)
				if (path.startsWith(prefix) && path.endsWith('.json'))
					found.push(path.substring(prefix.length, path.length - 5));
		}

		#if sys
		if (found.length == 0)
		{
			var real:String = NativeFileSystem.getPathLike(dir);
			if (real != null && sys.FileSystem.isDirectory(real))
				scanSymbols(real, '', found);
		}
		#end

		return found;
	}

	#if sys
	static function scanSymbols(root:String, sub:String, found:Array<String>):Void
	{
		for (entry in sys.FileSystem.readDirectory(sub == '' ? root : '$root/$sub'))
		{
			var relative:String = sub == '' ? entry : '$sub/$entry';
			if (sys.FileSystem.isDirectory('$root/$relative'))
				scanSymbols(root, relative, found);
			else if (relative.endsWith('.json'))
				found.push(relative.substr(0, relative.length - 5));
		}
	}
	#end

	public function asSprite():FlxSprite
		return this;

	public function addAtlasAnim(name:String, prefix:String, indices:Array<Int>, fps:Float, loop:Bool, flipX:Bool, flipY:Bool):Void
	{
		if (library == null)
			return;

		var useIndices:Bool = indices != null && indices.length > 0;

		if (anim.findFrameLabelIndices(prefix).length > 0)
		{
			if (useIndices)
				anim.addByFrameLabelIndices(name, prefix, indices, fps, loop, flipX, flipY);
			else
				anim.addByFrameLabel(name, prefix, fps, loop, flipX, flipY);
			return;
		}

		var symbol:String = findSymbol(prefix);
		if (symbol == null)
			trace('Atlas animation not found: $prefix');
		else if (useIndices)
			anim.addBySymbolIndices(name, symbol, indices, fps, loop, flipX, flipY);
		else
			anim.addBySymbol(name, symbol, fps, loop, flipX, flipY);
	}

	function findSymbol(prefix:String):String
	{
		var exact:Bool = prefix.endsWith('\\');
		if (exact)
			prefix = prefix.substr(0, prefix.length - 1);

		if (library.existsSymbol(prefix))
			return prefix;
		if (exact)
			return null;

		var best:String = null;
		@:privateAccess
		for (key in library.dictionary.keys())
		{
			if ((key.startsWith(prefix) || key.split('/').pop().startsWith(prefix)) && (best == null || key.length < best.length))
				best = key;
		}
		return best;
	}

	public function removeAtlasAnim(name:String):Void
		anim.remove(name);

	public function playAtlasAnim(name:String, force:Bool, reversed:Bool, frame:Int):Void
		anim.play(name, force, reversed, frame);

	public function pauseAtlasAnim():Void
		anim.pause();

	public function resumeAtlasAnim():Void
		anim.resume();

	public function finishAtlasAnim():Void
	{
		if (!isAtlasAnimNull())
			anim.curAnim.finish();
	}

	public function isAtlasAnimNull():Bool
		return library == null || anim.curAnim == null;

	public function isAtlasAnimFinished():Bool
		return !isAtlasAnimNull() && anim.curAnim.finished;

	public function isAtlasAnimPaused():Bool
		return !isAtlasAnimNull() && anim.curAnim.paused;

	public function getAtlasFrame():Int
		return isAtlasAnimNull() ? 0 : anim.curAnim.curFrame;

	public function setAtlasFrame(value:Int):Void
	{
		if (!isAtlasAnimNull())
			anim.curAnim.curFrame = value;
	}

	public function getAtlasLength():Int
		return isAtlasAnimNull() ? 0 : anim.curAnim.numFrames;
}
#end
