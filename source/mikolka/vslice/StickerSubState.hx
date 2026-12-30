package mikolka.vslice;

import mikolka.compatibility.ModsHelper;
import mikolka.vslice.components.crash.UserErrorSubstate;
import mikolka.compatibility.VsliceOptions;
import mikolka.funkin.utils.HapticUtil;
import flixel.FlxCamera;

import flixel.FlxSprite;
import haxe.Json;
import lime.utils.Assets;
import flixel.group.FlxGroup.FlxTypedGroup;
import flixel.util.FlxTimer;
import flixel.FlxG;
import flixel.math.FlxMath;
import flixel.util.FlxSort;
import flixel.addons.transition.FlxTransitionableState;
import openfl.display.BitmapData;
import openfl.geom.Matrix;
import openfl.display.Sprite;
import openfl.display.Bitmap;
import flixel.FlxState;

using Lambda;
using mikolka.funkin.IteratorTools;

class StickerSubState extends MusicBeatSubstate
{
  public static var STICKER_SET = "stickers-set-1";
  public static var STICKER_PACK = "all";
  public var grpStickers:FlxTypedGroup<StickerSprite>;
  public static var transitionSprite:StickerTransitionSprite = null;
  var claimed:Bool = false;

  public var dipshit:Sprite;

  var targetState:StickerSubState->FlxState;

  var soundSelections:Array<String> = [];
  var soundSelection:String = "";
  var sounds:Array<String> = [];

  public function new(?oldStickers:Array<StickerSprite>, ?targetState:StickerSubState->FlxState):Void
  {
    super();

    this.targetState = (targetState == null) ? ((sticker) -> new MainMenuState()) : targetState;

    var assetsInList = openfl.utils.Assets.list();
    var soundRoot:String = 'assets/shared/sounds/stickersounds/';

    for (a in assetsInList)
    {
      if (!a.startsWith(soundRoot)) continue;
      var folder:String = a.substr(soundRoot.length).split('/')[0];
      if (!soundSelections.contains(folder)) soundSelections.push(folder);
    }

    soundSelection = FlxG.random.getObject(soundSelections);

    for (a in assetsInList)
    {
      if (!a.startsWith(soundRoot + soundSelection + '/')) continue;
      var name:String = a.replace('assets/shared/sounds/', '');
      sounds.push(name.substring(0, name.lastIndexOf('.')));
    }

    if (transitionSprite == null) transitionSprite = new StickerTransitionSprite();

    grpStickers = new FlxTypedGroup<StickerSprite>();
    if (oldStickers != null)
    {
      for (sticker in oldStickers)
      {
        grpStickers.add(sticker);
      }

      degenStickers();
    }
    else
      regenStickers();
  }

  public function degenStickers():Void
  {
    claimed = true;

    if (grpStickers.members == null || grpStickers.members.length == 0)
    {
      switchingState = false;
      close();
      return;
    }

    transitionSprite.insert();
    transitionSprite.setupStickers(grpStickers);

    for (ind => sticker in grpStickers.members)
    {
      new FlxTimer().start(sticker.timing, _ -> {
        sticker.visible = false;
        popSound();

        if (grpStickers == null || ind == grpStickers.members.length - 1)
        {
          switchingState = false;
          FlxTransitionableState.skipNextTransIn = false;
          close();
        }
      });
    }
  }

  function regenStickers():Void
  {
    transitionSprite.insert();

    if (grpStickers.members.length > 0)
    {
      grpStickers.clear();
    }

    trace("Collecting stickers...");
    trace("Current mod: "+ModsHelper.getActiveMod());
    var stickers:StickerInfo = null;

      #if sys
      #if !LEGACY_PSYCH
      var modStickerDir = Paths.getPath('images/transitionSwag/$STICKER_SET',TEXT,null,true);
      #else
      var modStickerDir = Paths.getPath('images/transitionSwag/$STICKER_SET',TEXT,null);
      #end
      if(!NativeFileSystem.exists(modStickerDir)){
        UserErrorSubstate.makeMessage("Missing sticker_set",'Couldn\'t find sticker set "$STICKER_SET"\n\nin $modStickerDir');
        
      }
      else if(!NativeFileSystem.exists('$modStickerDir/stickers.json')){
        UserErrorSubstate.makeMessage("Missing manifest",'Sticker set $STICKER_SET doesn\'t contain a "stickers.json" file\n\nin $modStickerDir/stickers.json');
      }
      else{

        try{
          var infoObj = new StickerInfo(STICKER_SET);
          stickers = infoObj;
          if(infoObj.getPack(STICKER_PACK) == null) UserErrorSubstate.makeMessage('Missing pack','Sticker set ${infoObj.name} doesn\'t contain "$STICKER_PACK" pack.\n\nAll available stickers will be loaded instead.');
        }
        catch(x){
          UserErrorSubstate.makeMessage('Couldn\'t make $STICKER_PACK','In "$modStickerDir":\n\n${x.message}');
        }

      }
      #else
      var infoObj = new StickerInfo(STICKER_SET);
          stickers = infoObj;
      #end

    var stickerNames:Array<String> = [];
    if (stickers != null)
    {
      var stickerPack:Array<String> = stickers.getPack(STICKER_PACK);
      if (stickerPack == null) stickerPack = stickers.stickers.keys().array();
      for (x in stickerPack) stickerNames = stickerNames.concat(stickers.getStickers(x));
    }

    function makeSticker():StickerSprite
    {
      if (stickers == null) return new StickerSprite(0, 0, null, "justBf");
      return new StickerSprite(0, 0, STICKER_SET, FlxG.random.getObject(stickerNames));
    }

    var xPos:Float = -100;
    var yPos:Float = -100;
    while (xPos <= FlxG.width)
    {
      var sticky:StickerSprite = makeSticker();
      sticky.visible = false;

      sticky.x = xPos;
      sticky.y = yPos;
      xPos += sticky.frameWidth * 0.5;

      if (xPos >= FlxG.width)
      {
        if (yPos <= FlxG.height)
        {
          xPos = -100;
          yPos += FlxG.random.float(70, 120);
        }
      }

      sticky.angle = FlxG.random.int(-60, 70);
      grpStickers.add(sticky);
    }

    FlxG.random.shuffle(grpStickers.members);

    var lastSticker:StickerSprite = makeSticker();
    lastSticker.visible = false;
    lastSticker.updateHitbox();
    lastSticker.angle = 0;
    lastSticker.screenCenter();
    grpStickers.add(lastSticker);
    transitionSprite.setupStickers(grpStickers);

    for (ind => sticker in grpStickers.members)
    {
      sticker.timing = FlxMath.remapToRange(ind, 0, grpStickers.members.length, 0, 0.9);

      new FlxTimer().start(sticker.timing, _ -> {
        if (grpStickers == null) return;

        sticker.visible = true;
        popSound();

        var frameTimer:Int = FlxG.random.int(0, 2);

        if (ind == grpStickers.members.length - 1) frameTimer = 2;

        new FlxTimer().start((1 / 24) * frameTimer, _ -> {
          if (sticker == null) return;

          sticker.scale.x = sticker.scale.y = FlxG.random.float(0.97, 1.02);

          if (ind == grpStickers.members.length - 1)
          {
            switchingState = true;

            FlxTransitionableState.skipNextTransIn = true;
            FlxTransitionableState.skipNextTransOut = true;

            FlxG.signals.postStateSwitch.addOnce(() -> {
              new FlxTimer().start(1.5, _ -> {
                if (!claimed) transitionSprite.clear(grpStickers);
              });
            });
             if(subState != null){
              transitionSprite.clear(grpStickers);
              subStateClosed.addOnce(s -> {
                FlxG.switchState(mikolka.vslice.scripting.StateRegistry.resolve(targetState(this)));
              });
             }
             else FlxG.switchState(mikolka.vslice.scripting.StateRegistry.resolve(targetState(this)));
          }
        });
      });
    }

    grpStickers.sort((ord, a, b) -> {
      return FlxSort.byValues(ord, a.timing, b.timing);
    });

    STICKER_SET = "stickers-set-1";
    STICKER_PACK = "all";
    #if !LEGACY_PSYCH
    Mods.loadTopMod();
    #else
    WeekData.loadTheFirstEnabledMod();
    #end
  }

  function popSound():Void
  {
    if (sounds.length > 0)
    {
      var daSound:String = FlxG.random.getObject(sounds);
      #if !LEGACY_PSYCH
      FlxG.sound.play(Paths.sound(daSound)).persist = true;
      #else
      FlxG.sound.play(Paths.sound(daSound, "shared")).persist = true;
      #end
    }
    HapticUtil.vibrate(0, 0.01, Constants.MIN_VIBRATION_AMPLITUDE * 0.5);
  }

  override public function update(elapsed:Float):Void
  {
    super.update(elapsed);
    transitionSprite.update(elapsed);
  }

  var switchingState:Bool = false;

  override public function close():Void
  {
    if (switchingState) return;
    transitionSprite.clear(grpStickers);
    super.close();
  }

  override public function destroy():Void
  {
    if (switchingState) return;
    transitionSprite.clear(grpStickers);
    super.destroy();
    if (grpStickers != null)
    {
      grpStickers.destroy();
      grpStickers = null;
    }
  }
}

@:access(flixel.FlxCamera)
class StickerTransitionSprite extends openfl.display.Sprite
{
  public var stickersCamera:FlxCamera;
  public var grpStickers:FlxTypedGroup<StickerSprite>;

  public function new():Void
  {
    super();
    visible = false;
    stickersCamera = new FlxCamera();
    stickersCamera.bgColor = 0x00000000;
    addChild(stickersCamera.flashSprite);
    FlxG.signals.gameResized.add((_, _) -> this.onResize());
    scrollRect = new openfl.geom.Rectangle();
    onResize();
  }

  public function update(elapsed:Float):Void
  {
    stickersCamera.visible = visible;
    if (!visible || grpStickers == null) return;

    grpStickers.update(elapsed);
    stickersCamera.update(elapsed);
    stickersCamera.clearDrawStack();
    stickersCamera.canvas.graphics.clear();
    grpStickers.draw();
    stickersCamera.render();
  }

  public function insert():Void
  {
    FlxG.addChildBelowMouse(this, 1);
    visible = true;
    onResize();
  }

  public function clear(?owner:FlxTypedGroup<StickerSprite>):Void
  {
    if (owner != null && grpStickers != null && grpStickers != owner) return;
    FlxG.removeChild(this);
    visible = false;
    grpStickers = null;
    stickersCamera.clearDrawStack();
    stickersCamera.canvas.graphics.clear();
  }

  public function onResize():Void
  {
    x = y = 0;
    scaleX = 1;
    scaleY = 1;

    __scrollRect.setTo(0, 0, FlxG.camera._scrollRect.scrollRect.width, FlxG.camera._scrollRect.scrollRect.height);

    stickersCamera.onResize();
    stickersCamera._scrollRect.scrollRect = scrollRect;
  }

  public function setupStickers(group:FlxTypedGroup<StickerSprite>):Void
  {
    grpStickers = group;
    grpStickers.camera = stickersCamera;
  }
}

class StickerSprite extends FlxSprite
{
  public var timing:Float = 0;
  var stickerPath:String;
  public function loadSticker() {
    loadGraphic(Paths.image(stickerPath));
    updateHitbox();
    scrollFactor.set();
  }

  public function new(x:Float, y:Float, stickerSet:String, stickerName:String):Void
  {
    super(x, y);
    stickerPath = stickerSet == null ? stickerName : 'transitionSwag/$stickerSet/$stickerName';
    antialiasing = VsliceOptions.ANTIALIASING;
    loadSticker();
    
  }
}

class StickerInfo
{
  public var name:String;
  public var artist:String;
  public var modDir:String;
  public var stickers:Map<String, Array<String>>;
  public var stickerPacks:Map<String, Array<String>>;

  public function new(stickerSet:String):Void
  {
    var json = Json.parse(Paths.getTextFromFile('images/transitionSwag/${StickerSubState.STICKER_SET}/stickers.json'));

    var jsonInfo:StickerShit = cast json;

    this.name = jsonInfo.name;
    this.artist = jsonInfo.artist;

    stickerPacks = new Map<String, Array<String>>();

    for (field in Reflect.fields(json.stickerPacks))
    {
      var stickerFunny = json.stickerPacks;
      var stickerStuff = Reflect.field(stickerFunny, field);

      stickerPacks.set(field, cast stickerStuff);
    }

    stickers = new Map<String, Array<String>>();

    for (field in Reflect.fields(json.stickers))
    {
      var stickerFunny = json.stickers;
      var stickerStuff = Reflect.field(stickerFunny, field);

      stickers.set(field, cast stickerStuff);
    }
  }

  public function getStickers(stickerName:String):Array<String>
  {
    return this.stickers[stickerName];
  }

  public function getPack(packName:String):Array<String>
  {
    return this.stickerPacks[packName];
  }
}

typedef StickerShit =
{
  name:String,
  artist:String,
  stickers:Map<String, Array<String>>,
  stickerPacks:Map<String, Array<String>>
}
