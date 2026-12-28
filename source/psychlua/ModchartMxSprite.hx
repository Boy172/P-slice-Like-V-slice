package psychlua;

#if flxanimate
class ModchartMxSprite extends objects.MxAtlas
{
	public var animOffsets:Map<String, Array<Float>> = new Map<String, Array<Float>>();
	public var animShifts:Map<String, Array<Float>> = new Map<String, Array<Float>>();

	public function new(?x:Float = 0, ?y:Float = 0)
	{
		super(x, y);
		antialiasing = ClientPrefs.data.antialiasing;
	}

	public function playAnim(name:String, forced:Bool = false, ?reverse:Bool = false, ?startFrame:Int = 0)
	{
		anim.play(name, forced, reverse, startFrame);

		var daOffset = animOffsets.get(name);
		var shift = animShifts.get(name);
		if (daOffset == null && shift == null)
			return;

		var offsetX:Float = daOffset != null ? daOffset[0] : 0;
		var offsetY:Float = daOffset != null ? daOffset[1] : 0;
		if (shift != null)
		{
			offsetX -= shift[0] * scale.x;
			offsetY -= shift[1] * scale.y;
		}
		offset.set(offsetX, offsetY);
	}

	public function addOffset(name:String, x:Float, y:Float)
	{
		animOffsets.set(name, [x, y]);
	}
}
#end
