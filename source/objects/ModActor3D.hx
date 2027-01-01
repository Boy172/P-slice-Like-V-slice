package objects;

#if AWAY3D_ALLOWED
import away3d.animators.SpriteSheetAnimationSet;
import away3d.animators.SpriteSheetAnimator;
import away3d.animators.data.SpriteSheetAnimationFrame;
import away3d.containers.ObjectContainer3D;
import away3d.entities.Mesh;
import away3d.materials.TextureMaterial;
import away3d.primitives.CubeGeometry;
import away3d.textures.BitmapTexture;
import openfl.display.BitmapData;

@:keep
class ModActor3D extends ObjectContainer3D
{
	public var character:Character;
	public var faceCamera:Bool = true;

	var bitmap:BitmapData;
	var texture:ModBitmapTexture;
	var material:TextureMaterial;
	var geometry:CubeGeometry;
	var mesh:Mesh;
	var animator:SpriteSheetAnimator;
	var uv:SpriteSheetAnimationFrame = new SpriteSheetAnimationFrame();
	var lastFrame:flixel.graphics.frames.FlxFrame = null;

	public function new(character:Character)
	{
		super();
		this.character = character;

		if (character.isAnimateAtlas)
			throw character.curCharacter + ': el personaje 3D debe usar spritesheet con XML, no Animate atlas';

		var path:String = Paths.getPath('images/' + character.imageFile.split(',')[0].trim() + '.png', IMAGE);
		bitmap = NativeFileSystem.getBitmap(path);
		if (bitmap == null)
			throw 'no se pudo cargar ' + path;

		texture = new ModBitmapTexture(bitmap, false);
		material = new TextureMaterial(texture, !character.noAntialiasing && ClientPrefs.data.antialiasing, false, false);
		material.alphaBlending = true;
		material.alphaThreshold = 0.2;
		material.alphaPremultiplied = true;

		geometry = new CubeGeometry(bitmap.width, bitmap.height, 1, 1, 1, 1, false);
		mesh = new Mesh(geometry, material);
		mesh.scaleX = mesh.scaleY = mesh.scaleZ = character.jsonScale;
		addChild(mesh);

		animator = new SpriteSheetAnimator(new SpriteSheetAnimationSet());
		mesh.animator = animator;

		character.alpha = 0;
		character.visible = false;
		character.cameras = [];
		character.dance();
		sync();
	}

	public function sync():Void
	{
		if (character == null || character.frame == null || character.frame == lastFrame)
			return;
		lastFrame = character.frame;

		var rect = lastFrame.frame;
		uv.offsetU = rect.x / bitmap.width;
		uv.offsetV = rect.y / bitmap.height;
		uv.scaleU = rect.width / bitmap.width;
		uv.scaleV = rect.height / bitmap.height;
		@:privateAccess animator._frame = uv;
		geometry.width = rect.width;
		geometry.height = rect.height;
	}

	override public function dispose():Void
	{
		character = null;
		lastFrame = null;
		if (mesh != null)
		{
			removeChild(mesh);
			mesh.dispose();
			mesh = null;
		}
		if (geometry != null)
		{
			geometry.dispose();
			geometry = null;
		}
		if (material != null)
		{
			material.dispose();
			material = null;
		}
		if (texture != null)
		{
			texture.dispose();
			texture = null;
		}
		bitmap = null;
		super.dispose();
	}
}

class ModBitmapTexture extends BitmapTexture
{
	override private function set_bitmapData(value:BitmapData):BitmapData
	{
		if (value == _bitmapData)
			return null;
		invalidateContent();
		setSize(value.width, value.height);
		_bitmapData = value;
		if (_generateMipmaps)
			getMipMapHolder();
		return value;
	}
}
#end
