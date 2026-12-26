package mikolka.vslice.ui.title;

import mikolka.compatibility.VsliceOptions;
import flixel.group.FlxGroup;
import mikolka.funkin.AtlasText;

class IntroSubstate extends MusicBeatSubstate
{
	var textGroup:FlxGroup = new FlxGroup();
	var blackScreen:FlxSprite;
	var ngSpr:FlxSprite;

    var curWacky:Array<String> = [];
    public function new() {
        super();
        curWacky = FlxG.random.getObject(getIntroTextShit()); 
    }
    override function create() {
        super.create();
        blackScreen = new FlxSprite().makeGraphic(1, 1, FlxColor.BLACK);
		blackScreen.scale.set(FlxG.width, FlxG.height);
		blackScreen.updateHitbox();

		ngSpr = new FlxSprite(0, FlxG.height * 0.52);

		if (FlxG.random.bool(1))
		{
			ngSpr.loadGraphic(Paths.image('newgrounds_logo_classic'));
		}
		else if (FlxG.random.bool(30))
		{
			ngSpr.loadGraphic(Paths.image('newgrounds_logo_animated'), true, 600);
			ngSpr.animation.add('idle', [0, 1], 4);
			ngSpr.animation.play('idle');
			ngSpr.setGraphicSize(Std.int(ngSpr.width * 0.55));
			ngSpr.y += 25;
		}
		else
		{
			ngSpr.loadGraphic(Paths.image('newgrounds_logo'));
			ngSpr.setGraphicSize(Std.int(ngSpr.width * 0.8));
		}
		ngSpr.updateHitbox();
		ngSpr.screenCenter(X);
		ngSpr.antialiasing = VsliceOptions.ANTIALIASING;
		ngSpr.visible = false;

		add(blackScreen);
		add(ngSpr);
		add(textGroup);
    }

	private var introBeat:Int = 0;

	override function beatHit()
	{
		super.beatHit();
		while (introBeat < curBeat)
		{
			introBeat++;
			switch (introBeat)
			{
				case 1:
					createCoolText(['The', 'Funkin Crew Inc']);
				case 3:
					addMoreText('presents');
				case 4:
					deleteCoolText();
				case 5:
					createCoolText(['In association', 'with']);
				case 7:
					addMoreText('newgrounds');
					ngSpr.visible = true;
				case 8:
					deleteCoolText();
					ngSpr.visible = false;
				case 9:
					createCoolText([curWacky[0]]);
				case 11:
					addMoreText(curWacky[1]);
				case 12:
					deleteCoolText();
				case 13:
					addMoreText('Friday');
				case 14:
					addMoreText(curWacky[0] == 'trending' ? 'Nigth' : 'Night');
				case 15:
					addMoreText('Funkin');
			}
		}
	}

	function createCoolText(textArray:Array<String>)
	{
		for (i in 0...textArray.length)
			addLine(textArray[i], (i * 60) + 200);
	}

	function addMoreText(text:String)
	{
		#if !LEGACY_PSYCH
		HapticUtil.vibrate();
		#end
		addLine(text, (textGroup.length * 60) + 200);
	}

	function addLine(text:String, y:Float)
	{
		if (text == null)
			return;

		var line:AtlasText = new AtlasText(0, 0, text.trim(), AtlasFont.BOLD);
		line.screenCenter(X);
		line.y += y;
		textGroup.add(line);
	}

	function deleteCoolText()
	{
		while (textGroup.members.length > 0)
			textGroup.remove(textGroup.members[0], true).destroy();
	}

	function getIntroTextShit():Array<Array<String>>
	{
		#if (MODS_ALLOWED && !LEGACY_PSYCH)
		var firstArray:Array<String> = Mods.mergeAllTextsNamed('data/introText.txt');
		#else
		var fullText:String = NativeFileSystem.getContent(Paths.txt('introText'));
		var firstArray:Array<String> = fullText.split('\n');
		#end
		var swagGoodArray:Array<Array<String>> = [];

		for (i in firstArray.filter(line -> line.trim() != ''))
		{
			swagGoodArray.push(i.split('--'));
		}

		return swagGoodArray;
	}
}
