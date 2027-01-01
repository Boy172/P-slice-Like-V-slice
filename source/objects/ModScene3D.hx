package objects;

#if AWAY3D_ALLOWED
import away3d.cameras.Camera3D;
import away3d.cameras.lenses.PerspectiveLens;
import away3d.containers.ObjectContainer3D;
import away3d.containers.Scene3D;
import away3d.containers.View3D;
import away3d.events.Asset3DEvent;
import away3d.events.LoaderEvent;
import away3d.library.Asset3DLibrary;
import away3d.loaders.misc.AssetLoaderToken;
import away3d.loaders.parsers.AWDParser;
import away3d.loaders.parsers.Max3DSParser;
import away3d.loaders.parsers.MD2Parser;
import away3d.loaders.parsers.OBJParser;
import away3d.loaders.parsers.ParserBase;
import openfl.geom.Vector3D;
import openfl.utils.ByteArray;
#end
import substates.GameOverSubstate;

@:keep
class ModScene3D
{
	public static var supported:Bool = #if AWAY3D_ALLOWED true #else false #end;

	public var ready(default, null):Bool = false;
	public var failed(default, null):Bool = false;
	public var active(default, null):Bool = false;

	public var cameraName:String = 'MainCamera';
	public var cameraFar:Float = 10000;
	public var offsetX:Float = 0;
	public var offsetY:Float = 0;
	public var zoomOffset:Float = 0;
	public var rotationOffset:Float = 0;
	public var followSpeed:Float = 2.4;
	public var hideGameCamera:Bool = true;

	#if AWAY3D_ALLOWED
	public var view(default, null):View3D;
	public var scene(default, null):Scene3D;
	public var camera(default, null):Camera3D;

	var tokens:Array<AssetLoaderToken> = [];
	var root:Vector3D = new Vector3D();
	var actors:Array<ModActor3D> = [];
	var pending:Int = 0;
	var warmup:Int = 0;
	#end

	public function new()
	{
		#if AWAY3D_ALLOWED
		scene = new Scene3D();
		view = new View3D(scene, null, null, false);
		view.visible = false;
		FlxG.stage.addChildAt(view, 0);
		camera = view.camera;
		cast(camera.lens, PerspectiveLens).far = cameraFar;
		FlxG.signals.postUpdate.add(step);
		FlxG.signals.preStateSwitch.addOnce(destroy);
		#else
		failed = true;
		#end
	}

	public function load(key:String):Bool
	{
		#if AWAY3D_ALLOWED
		if (view == null || failed)
			return false;
		try
		{
			var path:String = Paths.getPath(key, BINARY);
			var bytes:ByteArray = openfl.Assets.exists(path) ? openfl.Assets.getBytes(path) : null;
			#if sys
			if (bytes == null && sys.FileSystem.exists(path))
				bytes = ByteArray.fromBytes(sys.io.File.getBytes(path));
			#end
			if (bytes == null)
				throw 'no existe ' + path;

			var lower:String = key.toLowerCase();
			var parser:ParserBase = null;
			if (lower.endsWith('.awd'))
				parser = new AWDParser();
			else if (lower.endsWith('.obj'))
				parser = new OBJParser();
			else if (lower.endsWith('.3ds'))
				parser = new Max3DSParser();
			else if (lower.endsWith('.md2'))
				parser = new MD2Parser();
			else
				throw 'formato 3D no soportado: ' + key;

			Asset3DLibrary.addEventListener(Asset3DEvent.ASSET_COMPLETE, onAsset);
			var token:AssetLoaderToken = Asset3DLibrary.loadData(bytes, null, null, parser);
			token.addEventListener(LoaderEvent.RESOURCE_COMPLETE, onLoaded);
			tokens.push(token);
			pending++;
			ready = false;
			return true;
		}
		catch (e:Dynamic)
		{
			trace('ModScene3D: ' + e);
			failed = true;
		}
		#end
		return false;
	}

	public function addCharacter(character:Character, x:Float = 0, y:Float = 0, z:Float = 0):Dynamic
	{
		#if AWAY3D_ALLOWED
		if (scene == null || character == null)
			return null;
		try
		{
			var actor:ModActor3D = new ModActor3D(character);
			actor.x = x;
			actor.y = y;
			actor.z = z;
			scene.addChild(actor);
			actors.push(actor);
			return actor;
		}
		catch (e:Dynamic)
		{
			trace('ModScene3D: ' + e);
		}
		#end
		return null;
	}

	public function add(object:Dynamic):Dynamic
	{
		#if AWAY3D_ALLOWED
		if (scene != null && object != null)
			scene.addChild(cast(object, ObjectContainer3D));
		#end
		return object;
	}

	public function remove(object:Dynamic):Void
	{
		#if AWAY3D_ALLOWED
		if (scene != null && object != null)
			scene.removeChild(cast(object, ObjectContainer3D));
		#end
	}

	public function setCamera(x:Float, y:Float, z:Float, rotationX:Float = 0, rotationY:Float = 0):Void
	{
		#if AWAY3D_ALLOWED
		if (camera == null)
			return;
		camera.x = x;
		camera.y = y;
		camera.z = z;
		camera.rotationX = rotationX;
		camera.rotationY = rotationY;
		root.setTo(x, y, z);
		#end
	}

	public function setActive(value:Bool):Void
	{
		#if AWAY3D_ALLOWED
		if (view == null)
			return;
		value = value && !failed;
		if (hideGameCamera && value != active && FlxG.camera != null)
			FlxG.camera.visible = !value;
		active = value;
		view.visible = value;
		#end
	}

	public function render():Void
	{
		#if AWAY3D_ALLOWED
		if (view == null || failed || pending > 0 || (!active && warmup <= 0))
			return;
		if (warmup > 0)
			warmup--;

		for (actor in actors)
		{
			if (actor.faceCamera)
				actor.rotationY = view.camera.rotationY;
			actor.sync();
		}

		view.x = FlxG.game.x;
		view.y = FlxG.game.y;
		view.width = FlxG.scaleMode.gameSize.x;
		view.height = FlxG.scaleMode.gameSize.y;

		try
		{
			view.render();
		}
		catch (e:Dynamic)
		{
			trace('ModScene3D render: ' + e);
			setActive(false);
			failed = true;
		}
		#end
	}

	#if AWAY3D_ALLOWED
	function step():Void
	{
		if (view == null || failed)
			return;

		if (active && Std.isOfType(FlxG.state.subState, GameOverSubstate))
			setActive(false);

		if (camera != null && pending <= 0)
		{
			var keep:Float = Math.exp(-followSpeed * FlxG.elapsed);
			camera.x = root.x + offsetX + (camera.x - root.x - offsetX) * keep;
			camera.y = root.y + offsetY + (camera.y - root.y - offsetY) * keep;
			camera.z = root.z + zoomOffset;
			camera.rotationY = rotationOffset + (camera.rotationY - rotationOffset) * keep;
		}

		render();
	}

	function onAsset(event:Asset3DEvent):Void
	{
		var asset:Dynamic = event.asset;
		if (asset == null || view == null)
			return;

		switch (Std.string(event.asset.assetType))
		{
			case 'container' | 'mesh':
				scene.addChild(cast(asset, ObjectContainer3D));
			case 'camera':
				var found:Camera3D = cast asset;
				if (found.name == cameraName)
				{
					camera = found;
					cast(camera.lens, PerspectiveLens).far = cameraFar;
					view.camera = camera;
					root.setTo(camera.x, camera.y, camera.z);
				}
		}
	}

	function onLoaded(_):Void
	{
		if (pending > 0)
			pending--;
		if (pending == 0)
		{
			ready = true;
			warmup = 3;
		}
	}
	#end

	public function destroy():Void
	{
		#if AWAY3D_ALLOWED
		if (view == null)
			return;

		FlxG.signals.postUpdate.remove(step);
		FlxG.signals.preStateSwitch.remove(destroy);

		for (token in tokens)
			token.removeEventListener(LoaderEvent.RESOURCE_COMPLETE, onLoaded);
		tokens.resize(0);
		Asset3DLibrary.removeEventListener(Asset3DEvent.ASSET_COMPLETE, onAsset);

		for (actor in actors)
			actor.dispose();
		actors.resize(0);

		try
		{
			Asset3DLibrary.stopLoad();
			Asset3DLibrary.removeAllAssets(true);
			if (view.parent != null)
				view.parent.removeChild(view);
			view.dispose();
		}
		catch (e:Dynamic)
		{
			trace('ModScene3D destroy: ' + e);
		}

		view = null;
		scene = null;
		camera = null;
		active = false;
		ready = false;
		#end
	}
}
