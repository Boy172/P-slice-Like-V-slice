package states.editors.boxes;

import mikolka.funkin.custom.NativeFileSystem;
import states.editors.content.StageScriptPreview;
#if HSCRIPT_ALLOWED
import psychlua.HScript;
import crowplexus.hscript.Expr.Error as IrisError;
import crowplexus.hscript.Printer;
#end

class StageEditorScriptSubstate extends MusicBeatSubstate
{
	static final LINE_HEIGHT:Int = 16;
	static final HEADER_HEIGHT:Int = 56;
	static final FOOTER_HEIGHT:Int = 96;
	static final GUTTER:Int = 44;

	var camHUD:FlxCamera = cast(FlxG.state, StageEditorState).camHUD;

	var stageName:String = '';
	var extension:String = 'hx';
	var lines:Array<String> = [''];
	var newline:String = '\n';
	var selected:Int = 0;
	var scroll:Int = 0;
	var dirty:Bool = false;
	var existingPath:Null<String> = null;

	var bg:FlxSprite;
	var highlight:FlxSprite;
	var titleTxt:FlxText;
	var statusTxt:FlxText;
	var lineTexts:Array<FlxText> = [];
	var numberTexts:Array<FlxText> = [];
	var fileDropDown:PsychUIDropDownMenu;
	var lineInput:PsychUIInputText;
	var lineLabel:FlxText;
	var updatingInput:Bool = false;

	var areaX:Float = 10;
	var areaY:Float = HEADER_HEIGHT;
	var areaW:Float = 0;
	var areaH:Float = 0;
	var visibleLines:Int = 0;

	var dragging:Bool = false;
	var dragMoved:Bool = false;
	var dragStartY:Float = 0;
	var dragStartScroll:Int = 0;

	public function new()
	{
		super();

		areaW = FlxG.width - 20;
		areaH = FlxG.height - HEADER_HEIGHT - FOOTER_HEIGHT;
		visibleLines = Std.int(areaH / LINE_HEIGHT);

		bg = new FlxSprite().makeGraphic(1, 1, 0xF0101018);
		bg.setGraphicSize(FlxG.width, FlxG.height);
		bg.updateHitbox();
		bg.scrollFactor.set();
		bg.cameras = [camHUD];
		add(bg);

		var area:FlxSprite = new FlxSprite(areaX, areaY).makeGraphic(1, 1, 0xFF1B1B26);
		area.setGraphicSize(areaW, areaH);
		area.updateHitbox();
		area.scrollFactor.set();
		area.cameras = [camHUD];
		add(area);

		highlight = new FlxSprite(areaX, areaY).makeGraphic(1, 1, 0xFF3A5FA8);
		highlight.setGraphicSize(areaW, LINE_HEIGHT);
		highlight.updateHitbox();
		highlight.scrollFactor.set();
		highlight.cameras = [camHUD];
		add(highlight);

		for (i in 0...visibleLines)
		{
			var number:FlxText = new FlxText(areaX + 2, areaY + i * LINE_HEIGHT, GUTTER - 6, '', 11);
			number.color = 0xFF8A8AA0;
			number.alignment = RIGHT;
			number.wordWrap = false;
			number.scrollFactor.set();
			number.cameras = [camHUD];
			add(number);
			numberTexts.push(number);

			var text:FlxText = new FlxText(areaX + GUTTER, areaY + i * LINE_HEIGHT, areaW - GUTTER - 4, '', 11);
			text.wordWrap = false;
			text.scrollFactor.set();
			text.cameras = [camHUD];
			add(text);
			lineTexts.push(text);
		}

		titleTxt = new FlxText(10, 8, 300, '', 14);
		titleTxt.scrollFactor.set();
		titleTxt.cameras = [camHUD];
		add(titleTxt);

		statusTxt = new FlxText(10, 32, FlxG.width - 20, '', 12);
		statusTxt.scrollFactor.set();
		statusTxt.cameras = [camHUD];
		add(statusTxt);

		lineLabel = new FlxText(10, FlxG.height - FOOTER_HEIGHT + 6, 200, 'Line:', 12);
		lineLabel.scrollFactor.set();
		lineLabel.cameras = [camHUD];
		add(lineLabel);

		lineInput = new PsychUIInputText(10, FlxG.height - FOOTER_HEIGHT + 24, Std.int(FlxG.width - 20), '', 10);
		lineInput.scrollFactor.set();
		lineInput.cameras = [camHUD];
		lineInput.onChange = function(old:String, cur:String)
		{
			if (updatingInput || selected < 0 || selected >= lines.length)
				return;
			if (lines[selected] != cur)
			{
				lines[selected] = cur;
				dirty = true;
				refreshView();
			}
		};
		lineInput.onPressEnter = function(e:openfl.events.KeyboardEvent)
		{
			insertLine(selected + 1, '');
			PsychUIInputText.focusOn = lineInput;
		};
		add(lineInput);

		var rowY:Float = FlxG.height - FOOTER_HEIGHT + 54;
		var rowX:Float = 10;
		var addButton = function(label:String, wid:Int, cb:Void->Void)
		{
			var button:PsychUIButton = new PsychUIButton(rowX, rowY, label, cb, wid, 28);
			button.scrollFactor.set();
			button.cameras = [camHUD];
			add(button);
			rowX += wid + 6;
		};

		addButton('Insert Above', 90, function() insertLine(selected, ''));
		addButton('Insert Below', 90, function() insertLine(selected + 1, ''));
		addButton('Duplicate', 74, function() insertLine(selected + 1, lines[selected]));
		addButton('Delete', 60, deleteLine);
		addButton('Indent +', 66, function() changeIndent(1));
		addButton('Indent -', 66, function() changeIndent(-1));
		addButton('Up', 40, function() scrollBy(-visibleLines + 1));
		addButton('Down', 44, function() scrollBy(visibleLines - 1));

		var topX:Float = FlxG.width - 10;
		var addTop = function(label:String, wid:Int, cb:Void->Void)
		{
			topX -= wid;
			var button:PsychUIButton = new PsychUIButton(topX, 8, label, cb, wid, 28);
			button.scrollFactor.set();
			button.cameras = [camHUD];
			add(button);
			topX -= 6;
		};

		addTop('Close', 60, closeEditor);
		addTop('Check', 60, checkSyntax);
		addTop('Reload', 64, function() loadScript());
		addTop('Save', 60, saveScript);
		addTop('Preview', 72, previewScript);

		fileDropDown = new PsychUIDropDownMenu(320, 8, ['hx', 'lua'], function(index:Int, label:String)
		{
			if (label == extension)
				return;
			extension = label;
			loadScript();
		}, 70);
		fileDropDown.scrollFactor.set();
		fileDropDown.cameras = [camHUD];
		add(fileDropDown);

		openCallback = function()
		{
			PsychUIInputText.focusOn = null;
			loadScript();
		};
	}

	public function setStage(name:String, ?ext:String):Void
	{
		stageName = name;
		if (ext != null)
			extension = ext;
		fileDropDown.selectedLabel = extension;
	}

	function scriptKey():String return 'stages/$stageName.$extension';

	function resolveExisting():Null<String>
	{
		var key:String = scriptKey();
		var path:String = Paths.modFolders(key);
		if (NativeFileSystem.exists(path))
			return path;
		path = Paths.getSharedPath(key);
		if (NativeFileSystem.exists(path))
			return path;
		return null;
	}

	function loadScript():Void
	{
		existingPath = resolveExisting();
		var content:String = '';
		if (existingPath != null)
		{
			var raw:Null<String> = NativeFileSystem.getContent(existingPath);
			if (raw != null)
				content = raw;
		}

		newline = content.indexOf('\r\n') >= 0 ? '\r\n' : '\n';
		lines = content.replace('\r\n', '\n').replace('\r', '\n').split('\n');
		if (lines.length < 1)
			lines = [''];

		selected = 0;
		scroll = 0;
		dirty = false;
		fileDropDown.selectedLabel = extension;

		titleTxt.text = scriptKey();
		var preview:Null<StageScriptPreview> = cast(FlxG.state, StageEditorState).scriptPreview;
		var previewInfo:String = (preview != null && preview.info.length > 0) ? '  [Preview: ' + preview.info.join(' | ') + ']' : '';
		setStatus((existingPath != null ? 'Loaded: $existingPath' : 'File not found, a new one will be created on save') + previewInfo);
		syncInput();
		refreshView();
	}

	function setStatus(message:String, isError:Bool = false):Void
	{
		statusTxt.text = message;
		statusTxt.color = isError ? FlxColor.RED : FlxColor.WHITE;
	}

	function syncInput():Void
	{
		updatingInput = true;
		lineInput.text = lines[selected] != null ? lines[selected] : '';
		updatingInput = false;
		lineLabel.text = 'Line ${selected + 1} / ${lines.length}' + (dirty ? '  (unsaved)' : '');
	}

	function refreshView():Void
	{
		var maxScroll:Int = Std.int(Math.max(0, lines.length - visibleLines));
		if (scroll > maxScroll)
			scroll = maxScroll;
		if (scroll < 0)
			scroll = 0;

		for (i in 0...visibleLines)
		{
			var index:Int = scroll + i;
			if (index < lines.length)
			{
				numberTexts[i].text = Std.string(index + 1);
				lineTexts[i].text = lines[index].replace('\t', '    ');
				numberTexts[i].visible = lineTexts[i].visible = true;
			}
			else
			{
				numberTexts[i].visible = lineTexts[i].visible = false;
			}
		}

		var row:Int = selected - scroll;
		highlight.visible = row >= 0 && row < visibleLines;
		highlight.y = areaY + row * LINE_HEIGHT;
		lineLabel.text = 'Line ${selected + 1} / ${lines.length}' + (dirty ? '  (unsaved)' : '');
	}

	function scrollBy(amount:Int):Void
	{
		scroll += amount;
		refreshView();
	}

	function selectLine(index:Int):Void
	{
		if (index < 0)
			index = 0;
		if (index >= lines.length)
			index = lines.length - 1;
		selected = index;
		if (selected < scroll)
			scroll = selected;
		else if (selected >= scroll + visibleLines)
			scroll = selected - visibleLines + 1;
		syncInput();
		refreshView();
	}

	function insertLine(index:Int, content:String):Void
	{
		if (index < 0)
			index = 0;
		if (index > lines.length)
			index = lines.length;
		lines.insert(index, content);
		dirty = true;
		selectLine(index);
	}

	function deleteLine():Void
	{
		if (lines.length <= 1)
		{
			lines = [''];
		}
		else
		{
			lines.splice(selected, 1);
		}
		dirty = true;
		selectLine(selected);
	}

	function changeIndent(direction:Int):Void
	{
		var line:String = lines[selected];
		if (direction > 0)
			line = '\t' + line;
		else if (line.startsWith('\t'))
			line = line.substr(1);
		else if (line.startsWith('    '))
			line = line.substr(4);
		else
			return;
		lines[selected] = line;
		dirty = true;
		syncInput();
		refreshView();
	}

	function buildContent():String
	{
		return lines.join(newline);
	}

	function checkSyntax():Void
	{
		#if HSCRIPT_ALLOWED
		if (extension != 'hx')
		{
			setStatus('Syntax check is only available for .hx scripts');
			return;
		}

		var script:Null<HScript> = null;
		try
		{
			script = new HScript(null, buildContent() + '\n', null, true);
			script.parse(true);
			setStatus('Syntax OK');
		}
		catch (e:IrisError)
		{
			setStatus(Printer.errorToString(e, false), true);
		}
		catch (e:Dynamic)
		{
			setStatus('Check failed: $e', true);
		}
		if (script != null)
			script.destroy();
		#else
		setStatus('HScript is not enabled in this build', true);
		#end
	}

	function targetPath():String
	{
		var key:String = scriptKey();
		if (existingPath != null && existingPath.startsWith('mods/'))
			return existingPath;
		if (Mods.currentModDirectory != null && Mods.currentModDirectory.length > 0)
			return Paths.mods(Mods.currentModDirectory + '/' + key);
		return Paths.mods(key);
	}

	function makeDirectories(path:String):Void
	{
		#if sys
		var parts:Array<String> = path.split('/');
		parts.pop();
		var current:String = '';
		for (part in parts)
		{
			current = current == '' ? part : '$current/$part';
			if (part != '' && !sys.FileSystem.exists(current))
				sys.FileSystem.createDirectory(current);
		}
		#end
	}

	function saveScript():Void
	{
		var content:String = buildContent();
		var path:String = targetPath();
		#if sys
		try
		{
			makeDirectories(path);
			sys.io.File.saveContent(path, content);
			existingPath = path;
			dirty = false;
			setStatus('Saved: $path');
			refreshView();
			return;
		}
		catch (e:Dynamic)
		{
			setStatus('Could not write $path ($e)', true);
		}
		#end
		#if mobile
		StorageUtil.saveContent('$stageName.$extension', content);
		dirty = false;
		setStatus('Saved in saves/$stageName.$extension');
		refreshView();
		#end
	}

	function previewScript():Void
	{
		var editor:StageEditorState = cast FlxG.state;
		var content:String = buildContent();
		if (extension == 'lua')
			editor.refreshScriptPreview(content, null);
		else
			editor.refreshScriptPreview(null, content);

		setStatus('Preview: ' + editor.scriptPreview.info.join(' | '), editor.scriptPreview.errors.length > 0);
	}

	function closeEditor():Void
	{
		PsychUIInputText.focusOn = null;
		close();
	}

	function pointerInArea():Bool
	{
		return FlxG.mouse.x >= areaX && FlxG.mouse.x <= areaX + areaW && FlxG.mouse.y >= areaY && FlxG.mouse.y <= areaY + areaH;
	}

	override function update(elapsed:Float)
	{
		super.update(elapsed);

		var dropDownOpen:Bool = PsychUIInputText.focusOn != null && Std.isOfType(PsychUIInputText.focusOn, PsychUIDropDownMenu);

		if (FlxG.mouse.wheel != 0 && !dropDownOpen)
			scrollBy(-FlxG.mouse.wheel * 3);

		if (!dropDownOpen)
		{
			if (FlxG.mouse.justPressed && pointerInArea())
			{
				dragging = true;
				dragMoved = false;
				dragStartY = FlxG.mouse.y;
				dragStartScroll = scroll;
			}

			if (dragging && FlxG.mouse.pressed)
			{
				var delta:Float = FlxG.mouse.y - dragStartY;
				if (Math.abs(delta) > 10)
					dragMoved = true;
				if (dragMoved)
				{
					scroll = dragStartScroll - Math.round(delta / LINE_HEIGHT);
					refreshView();
				}
			}

			if (dragging && FlxG.mouse.justReleased)
			{
				dragging = false;
				if (!dragMoved && pointerInArea())
					selectLine(scroll + Std.int((FlxG.mouse.y - areaY) / LINE_HEIGHT));
			}
		}
		else
		{
			dragging = false;
		}

		if (PsychUIInputText.focusOn == null && (FlxG.keys.justPressed.ESCAPE #if android || FlxG.android.justReleased.BACK #end))
			closeEditor();
	}
}
