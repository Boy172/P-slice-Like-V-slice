import objects.Character;
import objects.Note;
import psychlua.LuaUtils;

// El oponente canta pero no golpea las notas: pasan de largo.
class TSOpponentMiss extends TSBase
{
    static var SING:Array<String> = ['singLEFT', 'singDOWN', 'singUP', 'singRIGHT'];

    public function onCountdownStarted():Void
    {
        for (strum in game.opponentStrums.members)
            if (strum != null) strum.sustainReduce = false;
    }

    public function opponentNoteHitPre(note:Note):Dynamic
    {
        if (game.songName != 'tutorial') game.camZooming = true;
        var direction:Int = note.noteData < 0 ? -note.noteData : note.noteData;
        if (direction > 3) direction = 3;

        if (note.noteType == 'Hey!' && game.dad.hasAnimation('hey'))
        {
            game.dad.playAnim('hey', true);
            game.dad.specialAnim = true;
            game.dad.heyTimer = 0.6;
        }
        else if (!note.noAnimation)
        {
            var char:Character = note.gfNote ? game.gf : game.dad;
            if (char != null)
            {
                var anim:String = SING[direction] + (note.animSuffix == null ? '' : note.animSuffix);
                var canPlay:Bool = true;
                if (note.isSustainNote)
                {
                    var hold:String = anim + '-hold';
                    if (char.hasAnimation(hold)) anim = hold;
                    var current:String = char.getAnimationName();
                    if (current == hold || current == hold + '-loop') canPlay = false;
                }
                if (canPlay) char.playAnim(anim, true);
                char.holdTimer = 0;
            }
        }

        if (game.opponentVocals.length <= 0) game.vocals.volume = 1;
        note.hitByOpponent = true;
        var args:Array<Dynamic> = [game.notes.members.indexOf(note), direction, note.noteType, note.isSustainNote];
        game.callOnLuas('opponentNoteHit', args);
        return LuaUtils.Function_Stop;
    }
}
