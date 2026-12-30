import objects.Note;
import objects.StrumNote;

typedef TSStrumShift =
{
    var strum:StrumNote;
    var shift:Float;
    var last:Float;
}

// Strums y notas un poco mas pequenas (antes strums_mas_pequenas.lua).
class TSStrums extends TSBase
{
    static var SIZE:Float = 0.92;
    static var FOLLOW_TIME:Float = 4.0;

    var tracked:Array<TSStrumShift> = [];
    var followLeft:Float = 0;

    function shrink(strums:Array<StrumNote>):Void
    {
        for (strum in strums)
        {
            if (strum == null) continue;
            var y:Float = strum.y;
            var cx:Float = strum.x + strum.width / 2;
            var h:Float = strum.height;
            scaleSprite(strum, strum.scale.x * SIZE, strum.scale.y * SIZE, true);
            strum.x = cx - strum.width / 2;
            var shift:Float = (h - strum.height) / 2;
            strum.y = y + shift;
            tracked.push({strum: strum, shift: shift, last: y + shift});
        }
    }

    public function onCountdownStarted():Void
    {
        shrink(game.playerStrums.members);
        shrink(game.opponentStrums.members);
        followLeft = FOLLOW_TIME;
    }

    public function onUpdatePost(elapsed:Float):Void
    {
        if (followLeft <= 0) return;
        followLeft -= elapsed;
        for (item in tracked)
        {
            var current:Float = item.strum.y;
            if (Math.abs(current - item.last) > 0.001)
            {
                var next:Float = current + item.shift;
                item.strum.y = next;
                item.last = next;
            }
        }
    }

    public function onSpawnNote(note:Note):Void
    {
        var sx:Float = note.scale.x;
        var sy:Float = note.scale.y;
        if (note.isSustainNote)
        {
            note.offsetX = note.offsetX * SIZE;
            scaleSprite(note, sx * SIZE, sy, true);
        }
        else scaleSprite(note, sx * SIZE, sy * SIZE, true);
    }
}
