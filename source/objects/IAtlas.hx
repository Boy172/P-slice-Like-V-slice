package objects;

#if flxanimate
interface IAtlas extends flixel.util.FlxDestroyUtil.IFlxDestroyable
{
	function asSprite():FlxSprite;
	function addAtlasAnim(name:String, prefix:String, indices:Array<Int>, fps:Float, loop:Bool, flipX:Bool, flipY:Bool):Void;
	function removeAtlasAnim(name:String):Void;
	function playAtlasAnim(name:String, force:Bool, reversed:Bool, frame:Int):Void;
	function pauseAtlasAnim():Void;
	function resumeAtlasAnim():Void;
	function finishAtlasAnim():Void;
	function isAtlasAnimNull():Bool;
	function isAtlasAnimFinished():Bool;
	function isAtlasAnimPaused():Bool;
	function getAtlasFrame():Int;
	function setAtlasFrame(value:Int):Void;
	function getAtlasLength():Int;
}
#end
