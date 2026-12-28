package psychlua;

import openfl.utils.Assets;
import objects.MxAtlas;

#if (LUA_ALLOWED && flxanimate)
class FlxAnimateFunctions
{
	public static function implement(funk:FunkinLua)
	{
		var lua:State = funk.lua;
		Lua_helper.add_callback(lua, "makeFlxAnimateSprite", function(tag:String, ?x:Float = 0, ?y:Float = 0, ?loadFolder:String = null) {
			tag = tag.replace('.', '');
			var lastSprite = MusicBeatState.getVariables().get(tag);
			if(lastSprite != null)
			{
				lastSprite.kill();
				PlayState.instance.remove(lastSprite);
				lastSprite.destroy();
			}

			var mySprite:FlxSprite;
			if(loadFolder != null && MxAtlas.isRequired(loadFolder))
			{
				var mxSprite:ModchartMxSprite = new ModchartMxSprite(x, y);
				mxSprite.loadFromFolder(loadFolder);
				mySprite = mxSprite;
			}
			else
			{
				var oldSprite:ModchartAnimateSprite = new ModchartAnimateSprite(x, y);
				if(loadFolder != null) Paths.loadAnimateAtlas(oldSprite, loadFolder);
				mySprite = oldSprite;
			}
			MusicBeatState.getVariables().set(tag, mySprite);
			mySprite.active = true;
		});

		Lua_helper.add_callback(lua, "loadAnimateAtlas", function(tag:String, folderOrImg:String, ?spriteJson:String = null, ?animationJson:String = null) {
			var spr:Dynamic = MusicBeatState.getVariables().get(tag);
			if(spr == null) return;

			var byFolder:Bool = spriteJson == null && animationJson == null;
			if(byFolder && Std.isOfType(spr, ModchartMxSprite))
				(cast spr : ModchartMxSprite).loadFromFolder(folderOrImg);
			else if(byFolder && Std.isOfType(spr, ModchartAnimateSprite) && MxAtlas.isRequired(folderOrImg))
				replaceWithMx(tag, cast spr).loadFromFolder(folderOrImg);
			else if(!Std.isOfType(spr, ModchartMxSprite))
				Paths.loadAnimateAtlas(cast spr, folderOrImg, spriteJson, animationJson);
		});
		
		Lua_helper.add_callback(lua, "addAnimationBySymbol", function(tag:String, name:String, symbol:String, ?framerate:Float = 24, ?loop:Bool = false, ?matX:Float = 0, ?matY:Float = 0)
		{
			var target:Dynamic = MusicBeatState.getVariables().get(tag);
			if(target == null) return false;
			if(Std.isOfType(target, ModchartMxSprite))
				return addMxAnimation(cast target, name, symbol, null, framerate, loop, matX, matY);

			var obj:FlxAnimate = cast target;
			obj.anim.addBySymbol(name, symbol, framerate, loop, matX, matY);
			if(obj.anim.curSymbol == null)
			{
				var obj2:ModchartAnimateSprite = cast (obj, ModchartAnimateSprite);
				if(obj2 != null) obj2.playAnim(name, true); //is ModchartAnimateSprite
				else obj.anim.play(name, true);
			}
			return true;
		});

		Lua_helper.add_callback(lua, "addAnimationBySymbolIndices", function(tag:String, name:String, symbol:String, ?indices:Any = null, ?framerate:Float = 24, ?loop:Bool = false, ?matX:Float = 0, ?matY:Float = 0)
		{
			var target:Dynamic = MusicBeatState.getVariables().get(tag);
			if(target == null) return false;

			if(indices == null)
				indices = [0];
			else if(Std.isOfType(indices, String))
			{
				var strIndices:Array<String> = cast (indices, String).trim().split(',');
				var myIndices:Array<Int> = [];
				for (i in 0...strIndices.length) {
					myIndices.push(Std.parseInt(strIndices[i]));
				}
				indices = myIndices;
			}

			if(Std.isOfType(target, ModchartMxSprite))
				return addMxAnimation(cast target, name, symbol, cast indices, framerate, loop, matX, matY);

			var obj:FlxAnimate = cast target;
			obj.anim.addBySymbolIndices(name, symbol, indices, framerate, loop, matX, matY);
			if(obj.anim.curSymbol == null)
			{
				var obj2:ModchartAnimateSprite = cast (obj, ModchartAnimateSprite);
				if(obj2 != null) obj2.playAnim(name, true); //is ModchartAnimateSprite
				else obj.anim.play(name, true);
			}
			return true;
		});
	}

	static function addMxAnimation(obj:ModchartMxSprite, name:String, symbol:String, indices:Array<Int>, framerate:Float, loop:Bool, matX:Float, matY:Float):Bool
	{
		obj.addAtlasAnim(name, symbol, indices, framerate, loop, false, false);
		if(matX != 0 || matY != 0) obj.animShifts.set(name, [matX, matY]);
		if(obj.anim.curAnim == null) obj.playAnim(name, true);
		return true;
	}

	static function replaceWithMx(tag:String, old:ModchartAnimateSprite):ModchartMxSprite
	{
		var sprite:ModchartMxSprite = new ModchartMxSprite(old.x, old.y);
		sprite.scale.copyFrom(old.scale);
		sprite.scrollFactor.copyFrom(old.scrollFactor);
		sprite.offset.copyFrom(old.offset);
		sprite.alpha = old.alpha;
		sprite.visible = old.visible;
		sprite.color = old.color;
		sprite.angle = old.angle;
		sprite.flipX = old.flipX;
		sprite.flipY = old.flipY;
		sprite.antialiasing = old.antialiasing;
		sprite.animOffsets = old.animOffsets;
		@:privateAccess
		{
			if(old._cameras != null) sprite.cameras = old._cameras;
		}

		var instance = LuaUtils.getTargetInstance();
		if(instance.members.indexOf(old) >= 0) instance.replace(old, sprite);
		old.destroy();
		MusicBeatState.getVariables().set(tag, sprite);
		return sprite;
	}
}
#end