package backend;

import openfl.utils.AssetCache;
import flixel.util.FlxStringUtil;
import flixel.system.FlxAssets;
import openfl.media.Sound;
import openfl.Assets;
import haxe.io.Path;
import openfl.display.BitmapData;
import openfl.system.System;
import flixel.graphics.FlxGraphic;
import flixel.FlxState;

typedef ImageLine =
{
	size:Int,
	text:String
};

@:access(openfl.display.BitmapData)
class CacheSystem
{
	public static var currentTrackedAssets:Map<String, FlxGraphic> = [];

	public static var currentTrackedSounds:Map<String, Sound> = [];

	public static var localTrackedAssets:Array<String> = [];
	static var localTrackedLookup:Map<String, Bool> = new Map();

	public static function trackLocalAsset(key:String):Void
	{
		if (key == null || localTrackedLookup.exists(key))
			return;

		localTrackedLookup.set(key, true);
		localTrackedAssets.push(key);
	}

	public static function untrackLocalAsset(key:String):Void
	{
		if (key == null)
			return;

		localTrackedLookup.remove(key);
		while (localTrackedAssets.remove(key)) {}
	}

	public static function resetLocalTrackedAssets():Void
	{
		localTrackedAssets = [];
		localTrackedLookup = new Map();
	}

	static inline function isLocalAssetTracked(key:String):Bool
	{
		return localTrackedLookup.exists(key);
	}

	public static var dumpExclusions:Array<String> = ['music/freakyMenu.${Paths.SOUND_EXT}'];

	public static function excludeAsset(key:String)
	{
		if (!dumpExclusions.contains(key))
			dumpExclusions.push(key);
	}

	static var assetFiles:Map<String, String> = [];
	static var fileKeys:Map<String, String> = [];

	static function isGraphicShared(graphic:FlxGraphic):Bool
	{
		for (other in currentTrackedAssets)
			if (other == graphic)
				return true;
		return false;
	}

	static function releaseKey(key:String):Void
	{
		var graphic:FlxGraphic = currentTrackedAssets.get(key);
		// Do not drop the cache reference while a sprite still uses this graphic.
		// It will be considered again after the state releases it.
		if (graphic != null && !graphic.isDestroyed && graphic.useCount > 0)
		{
			trackLocalAsset(key);
			return;
		}

		currentTrackedAssets.remove(key);
		var file:String = assetFiles.get(key);
		if (file != null)
		{
			assetFiles.remove(key);
			if (fileKeys.get(file) == key)
				fileKeys.remove(file);
		}
		if (graphic != null && !isGraphicShared(graphic))
			destroyGraphic(graphic);
	}

	public static function releaseSongAudio():Void
	{
		var released:Array<String> = [];
		for (key in currentTrackedSounds.keys())
			if (key.indexOf('songs/') >= 0 && !dumpExclusions.contains(key))
				released.push(key);

		for (key in released)
		{
			Assets.cache.clear(key);
			currentTrackedSounds.remove(key);
			untrackLocalAsset(key);
		}
	}

	public static function onStateCreated(state:FlxState):Void
	{
		if (state is states.PlayState || state is states.LoadingState)
			return;
		try
		{
			releaseSongAudio();
		}
		catch (e:Dynamic)
		{
			trace('releaseSongAudio failed: $e');
		}
	}

	public static function clearUnusedMemory()
	{
		for (key in localTrackedAssets)
			localTrackedLookup.set(key, true);

		// Iterate snapshots because releaseKey removes entries from the maps.
		var textureKeys:Array<String> = [];
		for (key in currentTrackedAssets.keys())
			textureKeys.push(key);

		var releasedAnything:Bool = false;
		for (key in textureKeys)
		{
			if (!isLocalAssetTracked(key) && !dumpExclusions.contains(key))
			{
				releaseKey(key);
				if (!currentTrackedAssets.exists(key))
					releasedAnything = true;
			}
		}

		var soundKeys:Array<String> = [];
		for (key in currentTrackedSounds.keys())
			soundKeys.push(key);

		for (key in soundKeys)
		{
			var asset:Sound = currentTrackedSounds.get(key);
			if (!isLocalAssetTracked(key) && !dumpExclusions.contains(key) && asset != null)
			{
				Assets.cache.clear(key);
				currentTrackedSounds.remove(key);
				releasedAnything = true;
			}
		}
		#if cpp
		// A full GC is expensive. Run it only when this pass actually released assets.
		if (releasedAnything)
			cpp.vm.Gc.run(true);
		#end
	}

	#if debug
	public static function cacheStatus():String
	{
		var str = new StringBuf();
		str.add('-- Cache dump start --');
		str.add("\n");
		str.add('( openfl caches are ${openfl.utils.Assets.cache.enabled})');
		str.add("\n");
		var totalMemory = 0;

		str.add("-- Managed bitmaps --");
		str.add("\n");
		var entries:Array<ImageLine> = [];
		@:privateAccess
		for (key => texture in FlxG.bitmap._cache)
		{
			var inStored = currentTrackedAssets.exists(key) ? "S" : "-";
			var inLocal = isLocalAssetTracked(key) ? "L" : "-";
			var memory = texture?.bitmap?.image?.data?.byteLength ?? 0;
			entries.push({
				size: memory,
				text: '[ $inStored $inLocal ](${FlxStringUtil.formatBytes(memory)}) $key'
			});
			totalMemory += memory;
		}
		entries.sort((x, y) -> cast y.size - x.size);
		for (entry in entries)
		{
			str.add(entry.text);
			str.add("\n");
		}
		str.add('Total: ${FlxStringUtil.formatBytes(totalMemory)}');
		str.add("\n");

		str.add("-- Managed sounds --");
		str.add("\n");
		totalMemory = 0;
		@:privateAccess
		for (key => snd in currentTrackedSounds)
		{
			var inLocal = isLocalAssetTracked(key) ? "L" : "-";
			var memory = snd.bytesLoaded;
			str.add('[ $inLocal ](${FlxStringUtil.formatBytes(memory)}}/${FlxStringUtil.formatBytes(snd.bytesTotal)}) $key');
			str.add("\n");
			totalMemory += memory;
		}
		str.add('Total: ${FlxStringUtil.formatBytes(totalMemory)}');
		str.add("\n");

		str.add("-- OPENFL sounds --");
		str.add("\n");
		totalMemory = 0;
		@:privateAccess
		for (key => snd in currentTrackedSounds)
		{
			var memory = snd.__buffer.data.length;
			str.add(' (${FlxStringUtil.formatBytes(memory)}) $key');
			str.add("\n");
			totalMemory += memory;
		}
		str.add('Total: ${FlxStringUtil.formatBytes(totalMemory)}');
		str.add("\n");

		str.add("-- END --");
		return str.toString();
	}
	#end

	@:access(flixel.system.frontEnds.BitmapFrontEnd._cache)
	public static function clearStoredMemory()
	{
		// Removing a graphic mutates FlxG.bitmap._cache, so walk a stable key list.
		var bitmapKeys:Array<String> = [];
		for (key in FlxG.bitmap._cache.keys())
			bitmapKeys.push(key);

		for (key in bitmapKeys)
		{
			if (!currentTrackedAssets.exists(key) && !dumpExclusions.contains(key))
			{
				var graphic:FlxGraphic = FlxG.bitmap.get(key);
				if (graphic != null && isGraphicShared(graphic))
					continue;

				destroyGraphic(graphic);
			}
		}

		resetLocalTrackedAssets();
		#if !html5 openfl.Assets.cache.clear("songs"); #end
	}

	public static function loadBitmap(key:String, ?parentFolder:String = null, ?allowGPU:Bool = true):FlxGraphic
	{
		if (currentTrackedAssets.exists(key))
		{
			var cached:FlxGraphic = currentTrackedAssets.get(key);
			if (cached != null && !cached.isDestroyed && cached.bitmap != null)
			{
				trackLocalAsset(key);
				return cached;
			}
			currentTrackedAssets.remove(key);
			var oldFile:String = assetFiles.get(key);
			if (oldFile != null)
			{
				assetFiles.remove(key);
				if (fileKeys.get(oldFile) == key)
					fileKeys.remove(oldFile);
			}
		}

		var file:String = resolveTexturePath(key, parentFolder);
		var sibling:String = fileKeys.get(file);
		if (sibling != null && sibling != key && currentTrackedAssets.exists(sibling))
		{
			var shared:FlxGraphic = currentTrackedAssets.get(sibling);
			if (shared != null && !shared.isDestroyed && shared.bitmap != null)
			{
				currentTrackedAssets.set(key, shared);
				assetFiles.set(key, file);
				trackLocalAsset(key);
				trackLocalAsset(sibling);
				return shared;
			}
		}

		var bitmap = __loadBitmap(file);
		return cacheBitmap(key, bitmap, allowGPU, file);
	}

	public static function cacheBitmap(key:String, bitmap:BitmapData, ?allowGPU:Bool = true, ?file:String = null):FlxGraphic
	{
		if (bitmap == null)
			return null;
		if (allowGPU && ClientPrefs.data.cacheOnGPU && bitmap?.image != null)
		{
			bitmap.lock();
			if (bitmap.__texture == null)
			{
				bitmap.image.premultiplied = true;
				bitmap.getTexture(FlxG.stage.context3D);
			}
			#if ATSC_SUPPORT
			if (!Std.isOfType(bitmap.__texture, openfl.display3D.textures.ASTCTexture))
			{
			#end

				bitmap.getSurface();
				bitmap.disposeImage();
				bitmap.image.data = null;
				bitmap.image = null;
				bitmap.readable = true;

			#if ATSC_SUPPORT
			}
			#end
		}

		var graph:FlxGraphic = FlxGraphic.fromBitmapData(bitmap, false, key);
		graph.persist = true;
		graph.destroyOnNoUse = false;

		currentTrackedAssets.set(key, graph);
		if (file != null)
		{
			assetFiles.set(key, file);
			fileKeys.set(file, key);
		}
		trackLocalAsset(key);
		return graph;
	}

	public static function loadSound(file:String, ?beepOnNull:Bool = true, requestName:String = ""):Sound
	{
		if (!currentTrackedSounds.exists(file))
		{
			var isTrackingSound = false;
			var sound = NativeFileSystem.getSound(file);
			if (sound != null)
			{
				currentTrackedSounds.set(file, sound);
				isTrackingSound = true;
			}
			else if (beepOnNull && !isTrackingSound)
			{
				trace('SOUND NOT FOUND: $requestName');
				return FlxAssets.getSound('flixel/sounds/beep');
			}
		}
		trackLocalAsset(file);
		return currentTrackedSounds.get(file);
	}

	public static function freeGraphicsFromMemory()
	{
		var protectedGfx:Array<FlxGraphic> = [];
		function checkForGraphics(spr:Dynamic)
		{
			try
			{
				var grp:Array<Dynamic> = Reflect.getProperty(spr, 'members');
				if (grp != null)
				{
					for (member in grp)
					{
						checkForGraphics(member);
					}
					return;
				}
			}

			try
			{
				var gfx:FlxGraphic = Reflect.getProperty(spr, 'graphic');
				if (gfx != null)
				{
					protectedGfx.push(gfx);
				}
			}
		}

		for (member in FlxG.state.members)
			checkForGraphics(member);

		if (FlxG.state.subState != null)
			for (member in FlxG.state.subState.members)
				checkForGraphics(member);

		// releaseKey changes currentTrackedAssets; avoid mutating its live iterator.
		var trackedKeys:Array<String> = [];
		for (key in currentTrackedAssets.keys())
			trackedKeys.push(key);

		for (key in trackedKeys)
		{
			if (!dumpExclusions.contains(key))
			{
				var graphic:FlxGraphic = currentTrackedAssets.get(key);
				if (!protectedGfx.contains(graphic))
				{
					releaseKey(key);
				}
			}
		}
	}

	private inline static function destroyGraphic(graphic:FlxGraphic)
	{
		if (graphic == null || graphic.isDestroyed || graphic.useCount > 0)
			return;
		if (graphic.bitmap != null && graphic.bitmap.__texture != null)
		graphic.bitmap.__texture.dispose();
		FlxG.bitmap.remove(graphic);
	}

	private inline static function resolveTexturePath(key:String, ?parentFolder:String = null):String
	{
		return getTexturePath(Path.withoutExtension(key), parentFolder);
	}

	private inline static function __loadBitmap(file:String):BitmapData
	{
		var bitmap = NativeFileSystem.getBitmap(file);
		if (bitmap == null)
		{
			trace('Bitmap not found: $file');
		}

		return bitmap;
	}

	private static function getTexturePath(file:String, ?parentfolder:String):String
	{
		function astcGetSharedPath(path:String)
		{
			#if ATSC_SUPPORT
			if (Native.isASTCSupported())
			{
				var assetPath = Paths.getSharedPath('$path.astc');
				if (NativeFileSystem.exists(assetPath))
					return assetPath;
			}
			#end
			return Paths.getSharedPath('$path.png');
		}

		function astcGetFolderPath(file:String, folder:String)
		{
			#if ATSC_SUPPORT
			if (Native.isASTCSupported())
			{
				var assetPath = Paths.getFolderPath('$file.astc', folder);
				if (NativeFileSystem.exists(assetPath))
					return assetPath;
			}
			#end
			return Paths.getFolderPath('$file.png', folder);
		}
		#if MODS_ALLOWED
		
		function astcModFolders(path:String)
		{
			#if ATSC_SUPPORT
			if (Native.isASTCSupported())
			{
				var assetPath = Paths.modFolders('$path.astc');
				if (NativeFileSystem.exists(assetPath))
					return assetPath;
			}
			#end
			return Paths.modFolders('$path.png');
		}

		var customFile:String = file;
		if (parentfolder != null)
			customFile = '$parentfolder/$file';

		if (Paths.currentLevel != null && Paths.currentLevel != 'shared')
		{
			var levelPath = astcModFolders('${Paths.currentLevel}/$customFile');
			if (NativeFileSystem.exists(levelPath))
				return levelPath;
		}

		var modded:String = astcModFolders(customFile);
		if (NativeFileSystem.exists(modded))
			return modded;
		#end
		if (parentfolder == "mobile")
			return astcGetSharedPath('mobile/$file');

		if (parentfolder != null)
			return astcGetFolderPath(file, parentfolder);

		if (Paths.currentLevel != null && Paths.currentLevel != 'shared')
		{
			var levelPath = astcGetFolderPath(file, Paths.currentLevel);
			if (NativeFileSystem.exists(levelPath))
				return levelPath;
		}
		return astcGetSharedPath(file);
	}
}
