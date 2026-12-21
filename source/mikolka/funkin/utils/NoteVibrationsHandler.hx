package mikolka.funkin.utils;

import mikolka.funkin.utils.HapticUtil.HapticsMode;

class NoteVibrationsHandler
{
	public var noteStatuses:Array<NoteStatus>;

	public function new()
	{
		noteStatuses = [NoteStatus.idle, NoteStatus.idle, NoteStatus.idle, NoteStatus.idle];
	}

	public function setStatus(noteData:Int, status:NoteStatus):Void
	{
		if (noteStatuses == null || noteData < 0 || noteData >= noteStatuses.length)
			return;
		noteStatuses[noteData] = status;
	}

	public function reset():Void
	{
		if (noteStatuses == null)
			return;
		for (i in 0...noteStatuses.length)
			noteStatuses[i] = NoteStatus.idle;
	}

	public function tryNoteVibration():Void
	{
		if (noteStatuses == null || !HapticUtil.hapticsAvailable)
			return;

		var stackingAmplitude:Float = 0;

		for (currentNoteStatus in noteStatuses)
		{
			if (currentNoteStatus != NoteStatus.confirm)
				continue;

			stackingAmplitude += Constants.MAX_VIBRATION_AMPLITUDE / 4;
		}

		if (stackingAmplitude > Constants.MAX_VIBRATION_AMPLITUDE)
			stackingAmplitude = Constants.MAX_VIBRATION_AMPLITUDE;

		if (stackingAmplitude > 0)
			HapticUtil.vibrate(0, 0.01, stackingAmplitude * 2.5, 1, [HapticsMode.ALL, HapticsMode.NOTES_ONLY]);
	}

	public function tryHoldNoteVibration(holdNoteEnded:Bool = false):Void
	{
		if (noteStatuses == null || !HapticUtil.hapticsAvailable)
			return;

		var stackingAmplitude:Float = 0;

		for (currentNoteStatus in noteStatuses)
		{
			if (currentNoteStatus != NoteStatus.holdConfirm)
				continue;

			var amplitudeDivider:Float = holdNoteEnded ? 4 : 10;
			stackingAmplitude += Constants.MAX_VIBRATION_AMPLITUDE / amplitudeDivider;
		}

		if (stackingAmplitude > Constants.MAX_VIBRATION_AMPLITUDE)
			stackingAmplitude = Constants.MAX_VIBRATION_AMPLITUDE;

		if (stackingAmplitude > 0)
			HapticUtil.vibrate(0, 0.01, stackingAmplitude * 2.5, 1, [HapticsMode.ALL, HapticsMode.NOTES_ONLY]);
	}
}

enum abstract NoteStatus(Int) from Int to Int
{
	public var idle = 0;
	public var pressed = 1;
	public var confirm = 2;
	public var holdConfirm = 3;
}
