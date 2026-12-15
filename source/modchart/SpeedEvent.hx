package modchart;

@:structInit class SpeedEvent
{
	public var position:Float = 0;
	public var startTime:Float = 0;
	public var songTime:Float = 0;
	@:optional public var startSpeed:Null<Float> = 1;
	public var speed:Float = 1;
}
