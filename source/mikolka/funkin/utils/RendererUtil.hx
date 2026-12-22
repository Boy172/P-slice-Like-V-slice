package mikolka.funkin.utils;

#if lime_bgfx
import lime.graphics.bgfx.BGFXRendererType;
#end

class RendererUtil
{
	public static inline final AUTO:String = 'Auto';

	#if lime_bgfx
	static final BLACKLISTED:Array<BGFXRendererType> = [
		#if mac BGFXRendererType.VULKAN, #end
		BGFXRendererType.DIRECT3D12,
		BGFXRendererType.WEBGPU
	];

	static function nameOf(value:BGFXRendererType):String
	{
		return switch (value)
		{
			case DIRECT3D11:
				'Direct3D11';
			case METAL:
				'Metal';
			case OPENGLES:
				'OpenGLES';
			case OPENGL:
				'OpenGL';
			case VULKAN:
				'Vulkan';
			case COUNT:
				'Auto';
			default:
				'N/A';
		};
	}

	static function typeOf(value:String):BGFXRendererType
	{
		return switch (value)
		{
			case 'Direct3D11':
				DIRECT3D11;
			case 'Metal':
				METAL;
			case 'OpenGLES':
				OPENGLES;
			case 'OpenGL':
				OPENGL;
			case 'Vulkan':
				VULKAN;
			default:
				COUNT;
		};
	}
	#end

	public static function getAvailableNames():Array<String>
	{
		var names:Array<String> = [AUTO];
		#if (lime_bgfx && lime_cffi && !macro)
		try
		{
			@:privateAccess
			var supported:Array<BGFXRendererType> = lime._internal.backend.native.NativeCFFI.lime_bgfx_get_supported_renderers();
			for (type in supported)
			{
				if (BLACKLISTED.contains(type))
					continue;
				var name:String = nameOf(type);
				if (name != 'N/A' && !names.contains(name))
					names.push(name);
			}
		}
		catch (e:Dynamic) {}
		#end
		return names;
	}

	public static function currentName():String
	{
		#if lime_bgfx
		try
		{
			return nameOf(lime.graphics.bgfx.BGFX.getRendererType());
		}
		catch (e:Dynamic) {}
		#end
		return 'OpenGL';
	}

	#if sys
	static function storagePath():String
	{
		return haxe.io.Path.addTrailingSlash(lime.system.System.applicationStorageDirectory) + 'renderer.txt';
	}
	#end

	public static function readStored():String
	{
		#if sys
		try
		{
			var path:String = storagePath();
			if (sys.FileSystem.exists(path))
			{
				var value:String = std.StringTools.trim(sys.io.File.getContent(path));
				if (value.length > 0)
					return value;
			}
		}
		catch (e:Dynamic) {}
		#end
		return AUTO;
	}

	public static function store(name:String):Void
	{
		#if sys
		try
		{
			var path:String = storagePath();
			var folder:String = haxe.io.Path.directory(path);
			if (!sys.FileSystem.exists(folder))
				sys.FileSystem.createDirectory(folder);
			sys.io.File.saveContent(path, name);
		}
		catch (e:Dynamic) {}
		#end
	}

	public static function applyRenderer():Void
	{
		#if lime_bgfx
		try
		{
			var hint:String = lime.system.System.getHint('LIME_BGFX_RENDERER');
			if (hint != null && hint.length > 0)
				return;

			var stored:String = readStored();
			if (typeOf(stored) != BGFXRendererType.COUNT)
			{
				lime.system.System.setHint('LIME_BGFX_RENDERER', stored.toLowerCase());
				return;
			}

			#if android
			var isMediaTek:Bool = false;
			if (extension.androidtools.os.Build.VERSION.SDK_INT >= extension.androidtools.os.Build.VERSION_CODES.S)
				isMediaTek = extension.androidtools.os.Build.SOC_MANUFACTURER.toLowerCase().startsWith('mediatek');
			else
				isMediaTek = extension.androidtools.os.Build.HARDWARE.toLowerCase().startsWith('mt');

			if (isMediaTek)
				lime.system.System.setHint('LIME_BGFX_RENDERER', 'opengles');
			#end
		}
		catch (e:Dynamic) {}
		#end
	}
}
