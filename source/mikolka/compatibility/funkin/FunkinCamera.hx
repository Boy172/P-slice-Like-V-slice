package mikolka.compatibility.funkin;

import backend.PsychCamera;
import flixel.graphics.FlxGraphic;
import flixel.graphics.tile.FlxDrawQuadsItem;
import flixel.graphics.tile.FlxDrawTrianglesItem;
import flixel.system.FlxAssets.FlxShader;
import openfl.display.BlendMode;
import openfl.display3D.Context3DBlendTarget;

class FunkinCamera extends PsychCamera
{
  public var id:String;

  var _blendTargetCache:Null<Context3DBlendTarget> = null;

  public function new(id:String = 'unknown', x:Float = 0, y:Float = 0, width:Int = 0, height:Int = 0, zoom:Float = 0)
  {
    super(x, y, width, height, zoom);

    this.id = id;
  }

  override function startQuadBatch(graphic:FlxGraphic, colored:Bool, hasColorOffsets:Bool = false, ?blend:BlendMode, smooth:Bool = false,
      ?shader:FlxShader, ?blendTarget:Context3DBlendTarget)
  {
    return super.startQuadBatch(graphic, colored, hasColorOffsets, blend, smooth, shader, getBlendTarget(blendTarget, blend));
  }

  override function startTrianglesBatch(graphic:FlxGraphic, smoothing:Bool = false, isColored:Bool = false, ?blend:BlendMode, ?hasColorOffsets:Bool,
      ?shader:FlxShader, ?blendTarget:Context3DBlendTarget):FlxDrawTrianglesItem
  {
    return super.startTrianglesBatch(graphic, smoothing, isColored, blend, hasColorOffsets, shader, getBlendTarget(blendTarget, blend));
  }

  function getBlendTarget(blendTarget:Null<Context3DBlendTarget>, ?blend:BlendMode):Context3DBlendTarget
  {
    if (blendTarget != null) return blendTarget;
    if (!canvas.cacheAsBitmap || blend == null || blend == NORMAL) return Context3DBlendTarget.BlendRenderTarget;

    if (_blendTargetCache == null) _blendTargetCache = Context3DBlendTarget.BlendMergedTarget(viewportRect);

    return _blendTargetCache;
  }
}
