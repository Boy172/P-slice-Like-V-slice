import flixel.FlxG;
import flixel.FlxSprite;
import flixel.text.FlxText;
import flixel.util.FlxColor;
import psychlua.CppiaScript;

class Script extends CppiaScript
{
	var label:FlxText;
	var hits:Int = 0;

	static function main()
		new Script();

	public function onCreatePost()
	{
		var spinner:Spinner = new Spinner(40, 320);
		spinner.cameras = [game.camHUD];
		add(spinner);

		label = new FlxText(0, 160, FlxG.width, "Mod cppia cargado", 32);
		label.alignment = CENTER;
		label.cameras = [game.camHUD];
		add(label);
	}

	public function onBeatHit()
		label.color = label.color == FlxColor.YELLOW ? FlxColor.WHITE : FlxColor.YELLOW;

	public function goodNoteHit(note:Dynamic)
		label.text = "Golpes: " + (++hits);
}

class Spinner extends FlxSprite
{
	public function new(x:Float, y:Float)
	{
		super(x, y);
		makeGraphic(80, 80, FlxColor.CYAN);
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);
		angle += 120 * elapsed;
	}
}
