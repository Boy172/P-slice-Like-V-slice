import objects.Note;
import states.PlayState;

// Activa el shader RGB solo en notas y strums con la skin EXE.
class TSForceRgb extends TSBase
{
    static var SKIN:String = 'UI/game/notes/EXE_Notes';
    var songSkin:String = null;

    function normalize(path:String):String
    {
        if (path == null || path == '') return '';
        var result:String = StringTools.replace(path.toLowerCase(), '\\', '/');
        var at:Int = result.indexOf('images/');
        if (at >= 0) result = result.substr(at + 7);
        if (StringTools.endsWith(result, '.png') || StringTools.endsWith(result, '.xml'))
            result = result.substr(0, result.length - 4);
        return result;
    }

    function usesSkin(texture:String, key:String):Bool
    {
        var skin:String = normalize(SKIN);
        var tex:String = normalize(texture);
        if (tex != '') return tex == skin;
        var loaded:String = normalize(key);
        if (loaded != '') return loaded == skin;
        if (songSkin == null) songSkin = normalize(PlayState.SONG.arrowSkin);
        return songSkin == skin;
    }

    function forceNote(note:Note):Void
    {
        if (note == null || note.rgbShader == null) return;
        var key:String = null;
        if (note.frames != null && note.frames.parent != null) key = note.frames.parent.key;
        if (usesSkin(note.texture, key)) note.rgbShader.enabled = true;
    }

    function forceAll():Void
    {
        for (note in game.unspawnNotes) forceNote(note);
        for (note in game.notes.members) forceNote(note);
        for (strum in game.strumLineNotes.members)
        {
            if (strum == null) continue;
            var key:String = null;
            if (strum.frames != null && strum.frames.parent != null) key = strum.frames.parent.key;
            if (usesSkin(strum.texture, key)) strum.useRGBShader = true;
        }
    }

    public function onCreatePost():Void forceAll();
    public function onSongStart():Void forceAll();
    public function onSpawnNote(note:Note):Void forceNote(note);
}
