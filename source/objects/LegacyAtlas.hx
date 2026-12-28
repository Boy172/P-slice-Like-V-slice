package objects;

#if flxanimate
class LegacyAtlas extends flxanimate.PsychFlxAnimate implements IAtlas
{
	public function new(x:Float = 0, y:Float = 0)
	{
		super(x, y);
		showPivot = false;
	}

	public function asSprite():FlxSprite
		return this;

	public function addAtlasAnim(name:String, prefix:String, indices:Array<Int>, fps:Float, loop:Bool, flipX:Bool, flipY:Bool):Void
	{
		if (indices != null && indices.length > 0)
			anim.addBySymbolIndices(name, prefix, indices, fps, loop);
		else if (anim.symbolDictionary.exists(prefix))
			anim.addBySymbol(name, prefix, fps, loop);
		else
			anim.addByFrameLabel(name, prefix, fps, loop);
	}

	public function removeAtlasAnim(name:String):Void
	{
		@:privateAccess anim.animsMap.remove(name);
	}

	public function playAtlasAnim(name:String, force:Bool, reversed:Bool, frame:Int):Void
		anim.play(name, force, reversed, frame);

	public function pauseAtlasAnim():Void
		pauseAnimation();

	public function resumeAtlasAnim():Void
		resumeAnimation();

	public function finishAtlasAnim():Void
		anim.curFrame = anim.length - 1;

	public function isAtlasAnimNull():Bool
		return anim.curInstance == null || anim.curSymbol == null;

	public function isAtlasAnimFinished():Bool
		return anim.finished;

	public function isAtlasAnimPaused():Bool
		return anim.isPlaying;

	public function getAtlasFrame():Int
		return anim.curFrame;

	public function setAtlasFrame(value:Int):Void
		anim.curFrame = value;

	public function getAtlasLength():Int
		return anim.length;
}
#end
