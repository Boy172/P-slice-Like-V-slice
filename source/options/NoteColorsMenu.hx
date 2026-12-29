package options;

import backend.NoteColors;
import lime.system.Clipboard;
import lime.ui.KeyCode;
import lime.ui.KeyModifier;
import mikolka.vslice.components.FunkinBackButton;
import objects.Note;
import objects.StrumNote;
import openfl.display.BitmapData;

typedef NoteColorPreset =
{
	name:String,
	colors:Array<FlxColor>,
	?seconds:Array<FlxColor>,
	?style:Int
}

class NoteColorsMenu extends MusicBeatSubstate
{
	static inline var WHEEL_RADIUS:Int = 155;
	static inline var WHEEL_X:Float = 885;
	static inline var WHEEL_Y:Float = 290;
	static inline var BAR_X:Float = 1090;
	static inline var BAR_WIDTH:Int = 36;
	static inline var STRUM_Y:Float = 190;
	static inline var NOTE_START_Y:Float = 390;
	static inline var NOTE_TRAVEL:Float = 1.3;

	static final PALETTE:Array<FlxColor> = [
		0xFFF9393F, 0xFFFF5C5C, 0xFFFF8A1E, 0xFFFFB347, 0xFFFFE135, 0xFFFFF27A, 0xFFC6FF3B, 0xFF9BFF3B,
		0xFF12FA05, 0xFF2EE8A0, 0xFF1EE8C8, 0xFF00FFFF, 0xFF8AE3FF, 0xFF3BA7FF, 0xFF2E4BFF, 0xFF1542B7,
		0xFF5B2DFF, 0xFF8A3BFF, 0xFFB86BFF, 0xFFC24B99, 0xFFFF5CCB, 0xFFFF8AA8, 0xFFFF2E88, 0xFF8B1E3F,
		0xFFFFFFFF, 0xFFD8D8D8, 0xFFA8A8A8, 0xFF7A7A7A, 0xFF4A4A4A, 0xFF1E1E1E, 0xFF8B5A2B, 0xFFD2A26B
	];

	var menuCamera:FlxCamera;
	var presets:Array<NoteColorPreset>;
	var strums:Array<StrumNote> = [];
	var notes:Array<Note> = [];
	var noteTimers:Array<Float> = [];
	var swatchesA:Array<FlxSprite> = [];
	var swatchesB:Array<FlxSprite> = [];
	var styleLabels:Array<FlxText> = [];
	var paletteSwatches:Array<FlxSprite> = [];

	var selector:FlxSprite;
	var wheelCursor:FlxSprite;
	var bar:FlxSprite;
	var barCursor:FlxSprite;
	var paletteCursor:FlxSprite;
	var hexText:FlxText;
	var infoText:FlxText;

	var styleButton:FlxSprite;
	var styleButtonText:FlxText;
	var slotButton:FlxSprite;
	var slotButtonText:FlxText;
	var applyAllButton:FlxSprite;
	var resetButton:FlxSprite;
	var resetAllButton:FlxSprite;
	var presetButton:FlxSprite;
	var lastButtonText:FlxText;

	var presetIndex:Int = -1;
	var selected:Int = 0;
	var editingSecond:Bool = false;
	var hue:Float = 0;
	var saturation:Float = 1;
	var brightness:Float = 1;
	var dragging:String = '';
	var flashTime:Float = 0;
	var typing:Bool = false;
	var typed:String = '';
	var typeFinish:Int = 0;
	var leaving:Bool = false;

	override function create():Void
	{
		super.create();

		#if DISCORD_ALLOWED
		DiscordClient.changePresence('Note Colors Menu', null);
		#end

		Note.globalRgbShaders = [];
		NoteColors.apply();
		presets = buildPresets();

		menuCamera = new FlxCamera();
		menuCamera.bgColor = 0x0;
		FlxG.cameras.add(menuCamera, false);
		menuCamera.scroll.x = -(FlxG.width - 1280) / 2;
		cameras = [menuCamera];

		add(OptionsState.createBackground());
		var dim:FlxSprite = new FlxSprite().makeGraphic(FlxG.width, FlxG.height, 0x59000000);
		dim.scrollFactor.set();
		add(dim);

		var title:FlxText = makeText(0, 30, 1280, 'NOTE COLORS', 44);
		title.alignment = CENTER;
		add(title);

		add(new FlxSprite(40, 96).makeGraphic(600, 520, 0x99000000));
		add(new FlxSprite(670, 96).makeGraphic(570, 520, 0x99000000));

		selector = new FlxSprite().makeGraphic(124, 330, FlxColor.WHITE);
		selector.alpha = 0.16;
		add(selector);

		infoText = makeText(40, 104, 600, '', 22);
		infoText.alignment = CENTER;
		infoText.color = 0xFFFFE08A;
		add(infoText);

		buildPreview();

		var wheel:FlxSprite = new FlxSprite(WHEEL_X - WHEEL_RADIUS, WHEEL_Y - WHEEL_RADIUS).loadGraphic(buildWheel());
		wheel.antialiasing = true;
		add(wheel);

		wheelCursor = new FlxSprite().loadGraphic(buildRing(24));
		wheelCursor.antialiasing = true;
		add(wheelCursor);

		bar = new FlxSprite(BAR_X, WHEEL_Y - WHEEL_RADIUS).loadGraphic(buildBar());
		add(bar);

		barCursor = new FlxSprite().makeGraphic(BAR_WIDTH + 12, 6, FlxColor.WHITE);
		add(barCursor);

		hexText = makeText(670, WHEEL_Y + WHEEL_RADIUS + 12, 570, '', 30);
		hexText.alignment = CENTER;
		add(hexText);

		paletteCursor = new FlxSprite().makeGraphic(36, 36, FlxColor.WHITE);
		paletteCursor.alpha = 0;
		add(paletteCursor);

		var paletteX:Float = 670 + (570 - (16 * 34 - 4)) / 2;
		for (i in 0...PALETTE.length)
		{
			var swatch:FlxSprite = new FlxSprite(paletteX + (i % 16) * 34, 528 + Std.int(i / 16) * 36).makeGraphic(30, 30, FlxColor.WHITE);
			swatch.color = PALETTE[i];
			add(swatch);
			paletteSwatches.push(swatch);
		}

		styleButton = makeButton(60, 506, '');
		styleButtonText = lastButtonText;
		slotButton = makeButton(250, 506, '');
		slotButtonText = lastButtonText;
		applyAllButton = makeButton(440, 506, 'APPLY ALL');
		resetButton = makeButton(60, 560, 'RESET');
		resetAllButton = makeButton(250, 560, 'RESET ALL');
		presetButton = makeButton(440, 560, 'PRESETS');

		var hint:FlxText = makeText(0, 632, 1280, '', 18);
		hint.alignment = CENTER;
		hint.text = controls.mobileC ? 'Tap an arrow, drag the circle and bar, tap a color. Tap the code to type it.' : 'LEFT/RIGHT arrow  UP/DOWN brightness  E style  X color A/B  C palette  P preset\nH type code  CTRL+C/CTRL+V copy and paste  F apply to all  R reset';
		add(hint);

		var backButton:FunkinBackButton = new FunkinBackButton(0, 0, goBack, 1.0);
		backButton.allowPadStyle = false;
		backButton.scale.set(0.42, 0.42);
		backButton.updateHitbox();
		add(backButton);

		FlxG.mouse.visible = !controls.mobileC;
		select(0);
	}

	function buildPresets():Array<NoteColorPreset>
	{
		return [
			{name: 'Default', colors: [0xFFC24B99, 0xFF00FFFF, 0xFF12FA05, 0xFFF9393F]},
			{name: 'Pastel', colors: [0xFFE6A0FF, 0xFFA0E8FF, 0xFFA8FFA0, 0xFFFFA0A8]},
			{name: 'Neon', colors: [0xFFFF00FF, 0xFF00E5FF, 0xFF39FF14, 0xFFFF073A]},
			{name: 'Ocean', colors: [0xFF3B5BFF, 0xFF1EC8E8, 0xFF2EE8A0, 0xFF6B8BFF]},
			{name: 'Sunset', colors: [0xFFFF5C8A, 0xFFFF8A1E, 0xFFFFD23B, 0xFFFF3B3B]},
			{name: 'Forest', colors: [0xFF6B8E23, 0xFF2E8B57, 0xFF9ACD32, 0xFF8B5A2B]},
			{name: 'Candy', colors: [0xFFFF5CCB, 0xFF8AE3FF, 0xFFFFF27A, 0xFFFF8AA8]},
			{name: 'Mono', colors: [0xFFBBBBBB, 0xFFDDDDDD, 0xFF999999, 0xFFFFFFFF]},
			{name: 'Inverted', colors: [0xFF3DB466, 0xFFFF0000, 0xFFED05FA, 0xFF06C6C0]},
			{name: 'Gold', colors: [0xFFFFC83B, 0xFFFFE135, 0xFFFFB347, 0xFFFFD86B]},
			{name: 'Vaporwave', colors: [0xFFFF71CE, 0xFF01CDFE, 0xFF05FFA1, 0xFFB967FF], seconds: [0xFF01CDFE, 0xFFB967FF, 0xFFFF71CE, 0xFF05FFA1], style: NoteColors.MIX},
			{name: 'Fire', colors: [0xFFFF3B3B, 0xFFFF5C1E, 0xFFFF8A1E, 0xFFFFB347], seconds: [0xFFFFE135, 0xFFFFE135, 0xFFFFF27A, 0xFFFF3B3B], style: NoteColors.MIX},
			{name: 'Ice', colors: [0xFF8AE3FF, 0xFFD8F6FF, 0xFF3BA7FF, 0xFF1EE8C8], seconds: [0xFF2E4BFF, 0xFF3BA7FF, 0xFFFFFFFF, 0xFF8AE3FF], style: NoteColors.MIX},
			{name: 'Toxic', colors: [0xFF9BFF3B, 0xFF12FA05, 0xFFC6FF3B, 0xFF2EE8A0], seconds: [0xFF8A3BFF, 0xFF5B2DFF, 0xFF12FA05, 0xFFB86BFF], style: NoteColors.PULSE},
			{name: 'Heartbeat', colors: [0xFFFF2E88, 0xFFFF5C8A, 0xFFF9393F, 0xFFFF8AA8], seconds: [0xFF8B1E3F, 0xFFFFFFFF, 0xFF8B1E3F, 0xFFFFFFFF], style: NoteColors.PULSE},
			{name: 'Aurora', colors: [0xFF2EE8A0, 0xFF1EE8C8, 0xFF8A3BFF, 0xFF3BA7FF], seconds: [0xFF8A3BFF, 0xFF2EE8A0, 0xFF3BA7FF, 0xFFFF5CCB], style: NoteColors.SHIFT},
			{name: 'Rainbow', colors: [0xFFF9393F, 0xFFFFE135, 0xFF12FA05, 0xFF2E4BFF], style: NoteColors.RAINBOW},
			{name: 'Balanced', colors: evenHues(0.72, 0.17)},
			{name: 'Soft', colors: evenHues(0.86, 0.09)},
			{name: 'Deep', colors: evenHues(0.52, 0.19)},
			{name: 'Glow', colors: evenHues(0.8, 0.2), seconds: evenHues(0.97, 0.05), style: NoteColors.MIX},
			{name: 'Sunrise', colors: gradient(0xFF8A3BFF, 0xFFFFB347)},
			{name: 'Lagoon', colors: gradient(0xFF1542B7, 0xFF2EE8A0)}
		];
	}

	function evenHues(lightness:Float, chroma:Float):Array<FlxColor>
		return [for (hue in [340.0, 205.0, 145.0, 25.0]) NoteColors.fromLch(lightness, chroma, hue)];

	function gradient(from:FlxColor, to:FlxColor):Array<FlxColor>
		return [for (i in 0...4) NoteColors.interpolate(from, to, i / 3)];

	function makeText(x:Float, y:Float, width:Float, text:String, size:Int):FlxText
	{
		var result:FlxText = new FlxText(x, y, width, text, size);
		result.setFormat(Paths.font('vcr.ttf'), size, FlxColor.WHITE, LEFT, FlxTextBorderStyle.OUTLINE, FlxColor.BLACK);
		result.borderSize = 2;
		return result;
	}

	function makeButton(x:Float, y:Float, label:String):FlxSprite
	{
		var button:FlxSprite = new FlxSprite(x, y).makeGraphic(180, 44, 0xFF2B2B40);
		add(button);
		var text:FlxText = makeText(x, y + 9, 180, label, 24);
		text.alignment = CENTER;
		add(text);
		lastButtonText = text;
		return button;
	}

	function buildPreview():Void
	{
		for (i in 0...4)
		{
			var centerX:Float = columnCenter(i);

			var strum:StrumNote = new StrumNote(0, 0, i, 0);
			strum.scrollFactor.set(1, 1);
			strum.x = centerX - strum.width / 2;
			strum.y = STRUM_Y - strum.height / 2;
			add(strum);
			strums.push(strum);

			var note:Note = new Note(0, i, null, false, true);
			note.scrollFactor.set(1, 1);
			note.x = centerX - note.width / 2;
			note.y = NOTE_START_Y - note.height / 2;
			note.active = false;
			add(note);
			notes.push(note);
			noteTimers.push(i * NOTE_TRAVEL / 4);

			var swatchA:FlxSprite = new FlxSprite(centerX - 44, 460).makeGraphic(44, 28, FlxColor.WHITE);
			add(swatchA);
			swatchesA.push(swatchA);
			var swatchB:FlxSprite = new FlxSprite(centerX, 460).makeGraphic(44, 28, FlxColor.WHITE);
			add(swatchB);
			swatchesB.push(swatchB);
			var label:FlxText = makeText(centerX - 62, 434, 124, '', 16);
			label.alignment = CENTER;
			add(label);
			styleLabels.push(label);
		}
	}

	function columnCenter(index:Int):Float
		return 150 + index * 135;

	function buildWheel():BitmapData
	{
		var size:Int = WHEEL_RADIUS * 2;
		var bitmap:BitmapData = new BitmapData(size, size, true, 0);
		bitmap.lock();
		for (py in 0...size)
		{
			for (px in 0...size)
			{
				var dx:Float = px + 0.5 - WHEEL_RADIUS;
				var dy:Float = py + 0.5 - WHEEL_RADIUS;
				var distance:Float = Math.sqrt(dx * dx + dy * dy);
				if (distance > WHEEL_RADIUS)
					continue;
				var angle:Float = (Math.atan2(dy, dx) * 180 / Math.PI + 360) % 360;
				var color:FlxColor = FlxColor.fromHSB(angle, Math.min(1, distance / WHEEL_RADIUS), 1);
				color.alphaFloat = Math.max(0, Math.min(1, WHEEL_RADIUS - distance));
				bitmap.setPixel32(px, py, color);
			}
		}
		bitmap.unlock();
		return bitmap;
	}

	function buildRing(size:Int):BitmapData
	{
		var bitmap:BitmapData = new BitmapData(size, size, true, 0);
		var radius:Float = size / 2;
		for (py in 0...size)
		{
			for (px in 0...size)
			{
				var dx:Float = px + 0.5 - radius;
				var dy:Float = py + 0.5 - radius;
				var distance:Float = Math.sqrt(dx * dx + dy * dy);
				if (distance <= radius && distance >= radius - 3)
					bitmap.setPixel32(px, py, FlxColor.WHITE);
				else if (distance < radius - 3 && distance >= radius - 5)
					bitmap.setPixel32(px, py, FlxColor.BLACK);
			}
		}
		return bitmap;
	}

	function buildBar():BitmapData
	{
		var height:Int = WHEEL_RADIUS * 2;
		var bitmap:BitmapData = new BitmapData(BAR_WIDTH, height, true, 0);
		bitmap.lock();
		for (py in 0...height)
		{
			var level:Int = Math.round(255 * (1 - py / (height - 1)));
			var color:FlxColor = FlxColor.fromRGB(level, level, level);
			for (px in 0...BAR_WIDTH)
				bitmap.setPixel32(px, py, color);
		}
		bitmap.unlock();
		return bitmap;
	}

	function editedColor():FlxColor
		return editingSecond ? NoteColors.getSecond(selected) : NoteColors.get(selected);

	function setEditedColor(color:FlxColor):Void
	{
		if (editingSecond)
			NoteColors.setSecond(selected, color);
		else
			NoteColors.set(selected, color);
	}

	function select(index:Int):Void
	{
		selected = (index + 4) % 4;
		if (!NoteColors.usesSecond(NoteColors.getStyle(selected)))
			editingSecond = false;
		selector.x = columnCenter(selected) - selector.width / 2;
		selector.y = 132;
		loadEditedColor();
		for (i in 0...4)
			if (i != selected)
				strums[i].playAnim('static', true);
		refreshView();
	}

	function loadEditedColor():Void
	{
		var color:FlxColor = editedColor();
		hue = color.hue;
		saturation = color.saturation;
		brightness = color.brightness;
	}

	function applyColor():Void
	{
		setEditedColor(FlxColor.fromHSB(hue, saturation, brightness));
		refreshView();
	}

	function refreshView():Void
	{
		bar.color = FlxColor.fromHSB(hue, saturation, 1);
		var angle:Float = hue * Math.PI / 180;
		wheelCursor.x = WHEEL_X + Math.cos(angle) * saturation * WHEEL_RADIUS - wheelCursor.width / 2;
		wheelCursor.y = WHEEL_Y + Math.sin(angle) * saturation * WHEEL_RADIUS - wheelCursor.height / 2;
		barCursor.x = BAR_X - 6;
		barCursor.y = bar.y + (1 - brightness) * (WHEEL_RADIUS * 2 - 1) - barCursor.height / 2;

		var style:Int = NoteColors.getStyle(selected);
		var second:Bool = NoteColors.usesSecond(style);
		var color:FlxColor = editedColor();

		if (!typing && flashTime <= 0)
			hexText.text = (second ? (editingSecond ? 'B  ' : 'A  ') : '') + '#' + color.toHexString(false, false) + (NoteColors.isCustom(selected) ? '' : '  (DEFAULT)');

		styleButtonText.text = 'STYLE: ' + NoteColors.STYLE_NAMES[style];
		slotButtonText.text = second && editingSecond ? 'EDIT: B' : 'EDIT: A';
		slotButton.alpha = slotButtonText.alpha = second ? 1 : 0.4;

		if (!typing)
			infoText.text = ['LEFT', 'DOWN', 'UP', 'RIGHT'][selected] + ' - ' + describeStyle(style);

		var paletteIndex:Int = -1;
		for (i in 0...PALETTE.length)
			if ((PALETTE[i] & 0xFFFFFF) == (color & 0xFFFFFF))
				paletteIndex = i;
		if (paletteIndex >= 0)
		{
			paletteCursor.alpha = 1;
			paletteCursor.x = paletteSwatches[paletteIndex].x - 3;
			paletteCursor.y = paletteSwatches[paletteIndex].y - 3;
		}
		else
			paletteCursor.alpha = 0;

		for (i in 0...4)
		{
			var columnStyle:Int = NoteColors.getStyle(i);
			swatchesA[i].color = NoteColors.get(i);
			swatchesB[i].color = NoteColors.usesSecond(columnStyle) ? NoteColors.getSecond(i) : NoteColors.get(i);
			swatchesA[i].alpha = swatchesB[i].alpha = i == selected ? 1 : 0.75;
			styleLabels[i].text = NoteColors.STYLE_NAMES[columnStyle];
			styleLabels[i].color = i == selected ? 0xFFFFE08A : FlxColor.WHITE;
			if (!Note.rgbActive())
				notes[i].shader = NoteColors.recolorShader(i);
		}
	}

	function describeStyle(style:Int):String
	{
		return switch (style)
		{
			case NoteColors.MIX: 'MIX: A in the shade, B in the light';
			case NoteColors.PULSE: 'PULSE: beats between A and B';
			case NoteColors.RAINBOW: 'RAINBOW: cycles every color';
			case NoteColors.SHIFT: 'SHIFT: slides from A to B and back';
			default: 'SOLID: one color';
		}
	}

	function flash(text:String):Void
	{
		flashTime = 1.6;
		hexText.text = text;
	}

	function goBack():Void
	{
		if (leaving)
			return;
		leaving = true;
		stopTyping(false);
		ClientPrefs.saveSettings();
		FlxG.mouse.visible = false;
		close();
	}

	override function update(elapsed:Float):Void
	{
		super.update(elapsed);
		if (leaving)
			return;

		NoteColors.update(elapsed);
		animatePreview(elapsed);

		if (flashTime > 0)
		{
			flashTime -= elapsed;
			if (flashTime <= 0)
				refreshView();
		}

		if (typing)
		{
			updateTyping();
			return;
		}

		if (controls.BACK)
		{
			FlxG.sound.play(Paths.sound('cancelMenu'));
			goBack();
			return;
		}

		if (controls.UI_LEFT_P)
			changeSelection(-1);
		if (controls.UI_RIGHT_P)
			changeSelection(1);
		if (controls.UI_UP || controls.UI_DOWN)
		{
			brightness = FlxMath.bound(brightness + (controls.UI_UP ? 1 : -1) * elapsed * 0.8, 0, 1);
			applyColor();
		}

		if (FlxG.keys.pressed.CONTROL && FlxG.keys.justPressed.C)
			copyHex();
		else if (FlxG.keys.pressed.CONTROL && FlxG.keys.justPressed.V)
			pasteHex();
		else
		{
			if (FlxG.keys.justPressed.R)
				resetSelected();
			if (FlxG.keys.justPressed.P)
				applyNextPreset();
			if (FlxG.keys.justPressed.C)
				applyPaletteStep();
			if (FlxG.keys.justPressed.E)
				cycleStyle(FlxG.keys.pressed.SHIFT ? -1 : 1);
			if (FlxG.keys.justPressed.X || FlxG.keys.justPressed.TAB)
				toggleSlot();
			if (FlxG.keys.justPressed.F)
				applyToAll();
			if (FlxG.keys.justPressed.H)
			{
				startTyping();
				return;
			}
		}

		handlePointer();
	}

	function animatePreview(elapsed:Float):Void
	{
		for (i in 0...4)
		{
			var note:Note = notes[i];
			noteTimers[i] += elapsed;
			if (noteTimers[i] >= NOTE_TRAVEL)
			{
				noteTimers[i] -= NOTE_TRAVEL;
				strums[i].playAnim('confirm', true);
				strums[i].resetAnim = 0.18;
			}
			var progress:Float = noteTimers[i] / NOTE_TRAVEL;
			note.y = FlxMath.lerp(NOTE_START_Y, STRUM_Y, progress) - note.height / 2;
			note.alpha = progress > 0.97 ? 0 : Math.min(1, progress * 5);
		}
	}

	function changeSelection(change:Int):Void
	{
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		select(selected + change);
	}

	function cycleStyle(change:Int):Void
	{
		var count:Int = NoteColors.STYLE_NAMES.length;
		var next:Int = (NoteColors.getStyle(selected) + change + count) % count;
		NoteColors.setStyle(selected, next);
		if (!NoteColors.usesSecond(next))
			editingSecond = false;
		loadEditedColor();
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.5);
		refreshView();
	}

	function toggleSlot():Void
	{
		if (!NoteColors.usesSecond(NoteColors.getStyle(selected)))
		{
			FlxG.sound.play(Paths.sound('cancelMenu'), 0.4);
			return;
		}
		editingSecond = !editingSecond;
		loadEditedColor();
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		refreshView();
	}

	function applyToAll():Void
	{
		for (i in 0...4)
			if (i != selected)
				NoteColors.copyTo(selected, i);
		FlxG.sound.play(Paths.sound('confirmMenu'), 0.5);
		refreshView();
		flash('APPLIED TO ALL ARROWS');
	}

	function resetSelected():Void
	{
		NoteColors.reset(selected);
		editingSecond = false;
		flashTime = 0;
		FlxG.sound.play(Paths.sound('cancelMenu'), 0.6);
		select(selected);
	}

	function resetAll():Void
	{
		for (i in 0...4)
			NoteColors.reset(i);
		editingSecond = false;
		flashTime = 0;
		FlxG.sound.play(Paths.sound('cancelMenu'), 0.6);
		select(selected);
	}

	function applyPaletteColor(color:FlxColor):Void
	{
		setEditedColor(color);
		flashTime = 0;
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.4);
		loadEditedColor();
		refreshView();
	}

	function applyPaletteStep():Void
	{
		var current:FlxColor = editedColor();
		var index:Int = -1;
		for (i in 0...PALETTE.length)
			if ((PALETTE[i] & 0xFFFFFF) == (current & 0xFFFFFF))
				index = i;
		applyPaletteColor(PALETTE[(index + 1) % PALETTE.length]);
	}

	function applyNextPreset():Void
	{
		presetIndex = (presetIndex + 1) % presets.length;
		var preset:NoteColorPreset = presets[presetIndex];
		for (i in 0...4)
		{
			NoteColors.set(i, preset.colors[i]);
			if (preset.seconds != null)
				NoteColors.setSecond(i, preset.seconds[i]);
			NoteColors.setStyle(i, preset.style != null ? preset.style : NoteColors.SOLID);
		}
		editingSecond = false;
		flashTime = 0;
		FlxG.sound.play(Paths.sound('confirmMenu'), 0.5);
		select(selected);
		flash('PRESET: ' + preset.name.toUpperCase() + '  (${presetIndex + 1}/${presets.length})');
	}

	function copyHex():Void
	{
		var code:String = '#' + editedColor().toHexString(false, false);
		Clipboard.text = code;
		FlxG.sound.play(Paths.sound('scrollMenu'), 0.5);
		flash('COPIED ' + code);
	}

	function pasteHex():Void
	{
		if (!applyHex(Clipboard.text))
			flash('NOT A COLOR CODE');
	}

	function applyHex(text:String):Bool
	{
		if (text == null)
			return false;
		var clean:String = ~/0x|#|\s/g.replace(text, '').toUpperCase();
		if (clean.length == 3)
			clean = [for (i in 0...3) clean.charAt(i) + clean.charAt(i)].join('');
		if (clean.length == 8)
			clean = clean.substr(2);
		if (!~/^[0-9A-F]{6}$/.match(clean))
			return false;
		applyPaletteColor(FlxColor.fromInt(Std.parseInt('0x' + clean) | 0xFF000000));
		return true;
	}

	function startTyping():Void
	{
		if (typing)
			return;
		typing = true;
		typed = '';
		typeFinish = 0;
		flashTime = 0;
		ClientPrefs.toggleVolumeKeys(false);
		FlxG.stage.window.onTextInput.add(onType);
		FlxG.stage.window.onKeyDown.add(onTypeKey);
		FlxG.stage.window.textInputEnabled = true;
		showTyped();
	}

	function stopTyping(apply:Bool):Void
	{
		if (!typing)
			return;
		typing = false;
		FlxG.stage.window.textInputEnabled = false;
		FlxG.stage.window.onTextInput.remove(onType);
		FlxG.stage.window.onKeyDown.remove(onTypeKey);
		ClientPrefs.toggleVolumeKeys(true);
		if (leaving)
			return;
		refreshView();
		if (apply && typed.length > 0 && !applyHex(typed))
			flash('NOT A COLOR CODE');
	}

	function showTyped():Void
	{
		infoText.text = 'TYPE THE COLOR CODE: #' + typed + '_';
		hexText.text = '#' + typed + '_';
	}

	function onType(text:String):Void
	{
		for (i in 0...text.length)
		{
			var char:String = text.charAt(i).toUpperCase();
			if (typed.length < 6 && '0123456789ABCDEF'.indexOf(char) >= 0)
				typed += char;
		}
	}

	function onTypeKey(key:KeyCode, modifier:KeyModifier):Void
	{
		if (key == BACKSPACE)
			typed = typed.substr(0, typed.length - 1);
		else if (key == RETURN || key == NUMPAD_ENTER)
			typeFinish = 1;
		else if (key == ESCAPE)
			typeFinish = -1;
	}

	function updateTyping():Void
	{
		showTyped();
		if (typed.length >= 6 || typeFinish == 1)
			stopTyping(true);
		else if (typeFinish == -1)
			stopTyping(false);
		else if (FlxG.mouse.justPressed)
			stopTyping(true);
	}

	function handlePointer():Void
	{
		var point = FlxG.mouse.getWorldPosition(menuCamera);
		var px:Float = point.x;
		var py:Float = point.y;
		point.put();

		if (FlxG.mouse.justPressed)
		{
			if (inside(resetButton, px, py))
				press(resetButton, resetSelected);
			else if (inside(resetAllButton, px, py))
				press(resetAllButton, resetAll);
			else if (inside(presetButton, px, py))
				press(presetButton, applyNextPreset);
			else if (inside(styleButton, px, py))
				press(styleButton, cycleStyle.bind(1));
			else if (inside(slotButton, px, py))
				press(slotButton, toggleSlot);
			else if (inside(applyAllButton, px, py))
				press(applyAllButton, applyToAll);
			else if (inside(hexText, px, py))
				startTyping();
			else if (!pickPalette(px, py) && !pickColumn(px, py))
			{
				var dx:Float = px - WHEEL_X;
				var dy:Float = py - WHEEL_Y;
				if (Math.sqrt(dx * dx + dy * dy) <= WHEEL_RADIUS + 12)
					dragging = 'wheel';
				else if (px >= BAR_X - 16 && px <= BAR_X + BAR_WIDTH + 16 && py >= bar.y - 12 && py <= bar.y + bar.height + 12)
					dragging = 'bar';
			}
		}

		if (dragging != '' && FlxG.mouse.pressed)
		{
			if (dragging == 'wheel')
			{
				var dx:Float = px - WHEEL_X;
				var dy:Float = py - WHEEL_Y;
				hue = (Math.atan2(dy, dx) * 180 / Math.PI + 360) % 360;
				saturation = Math.min(1, Math.sqrt(dx * dx + dy * dy) / WHEEL_RADIUS);
				if (brightness < 0.05)
					brightness = 1;
			}
			else
				brightness = FlxMath.bound(1 - (py - bar.y) / bar.height, 0, 1);
			flashTime = 0;
			applyColor();
		}

		if (!FlxG.mouse.pressed)
			dragging = '';
	}

	function press(button:FlxSprite, action:Void->Void):Void
	{
		FlxTween.cancelTweensOf(button.scale);
		button.scale.set(0.92, 0.92);
		FlxTween.tween(button.scale, {x: 1, y: 1}, 0.2, {ease: FlxEase.backOut});
		action();
	}

	function pickPalette(px:Float, py:Float):Bool
	{
		for (i in 0...paletteSwatches.length)
		{
			if (inside(paletteSwatches[i], px, py))
			{
				applyPaletteColor(PALETTE[i]);
				return true;
			}
		}
		return false;
	}

	function pickColumn(px:Float, py:Float):Bool
	{
		for (i in 0...4)
		{
			if (i == selected && inside(swatchesB[i], px, py) && NoteColors.usesSecond(NoteColors.getStyle(i)))
			{
				if (!editingSecond)
					toggleSlot();
				return true;
			}
			if (i == selected && inside(swatchesA[i], px, py))
			{
				if (editingSecond)
					toggleSlot();
				return true;
			}
			if (Math.abs(px - columnCenter(i)) < 62 && py > 130 && py < 500)
			{
				if (i != selected)
					changeSelection(i - selected);
				return true;
			}
		}
		return false;
	}

	function inside(sprite:FlxSprite, px:Float, py:Float):Bool
		return px >= sprite.x && px <= sprite.x + sprite.width && py >= sprite.y && py <= sprite.y + sprite.height;

	override function destroy():Void
	{
		leaving = true;
		stopTyping(false);
		Note.globalRgbShaders = [];
		super.destroy();
		if (menuCamera != null && FlxG.cameras.list.contains(menuCamera))
			FlxG.cameras.remove(menuCamera);
		menuCamera = null;
	}
}
