package backend;

import haxe.Json;
import backend.Song;
import states.editors.content.VSlice;
import mikolka.funkin.custom.FreeplayMeta.FreeplayMetaJSON;

typedef VSliceFiles =
{
	var metadata:String;
	var chart:String;
}

class VSliceSong
{
	public static function find(song:String, ?variation:String):VSliceFiles
	{
		var id:String = Paths.formatToSongPath(song);
		var suffix:String = variation != null ? '-$variation' : '';
		for (folder in [id, 'songs/$id'])
		{
			var metadata:String = Paths.json('$folder/$id-metadata$suffix');
			var chart:String = Paths.json('$folder/$id-chart$suffix');
			if (NativeFileSystem.exists(metadata) && NativeFileSystem.exists(chart))
				return {metadata: metadata, chart: chart};
		}
		if (variation == null && id.endsWith('-erect'))
			return find(id.substr(0, id.length - '-erect'.length), 'erect');
		return null;
	}

	static function metadataPath(song:String, ?variation:String):String
	{
		var id:String = Paths.formatToSongPath(song);
		var suffix:String = variation != null ? '-$variation' : '';
		for (folder in [id, 'songs/$id'])
		{
			var path:String = Paths.json('$folder/$id-metadata$suffix');
			if (NativeFileSystem.exists(path))
				return path;
		}
		if (variation == null && id.endsWith('-erect'))
			return metadataPath(id.substr(0, id.length - '-erect'.length), 'erect');
		return null;
	}

	public static function applyVocals(song:SwagSong, folder:String):SwagSong
	{
		var path:String = song != null ? metadataPath(folder) : null;
		if (path == null)
			return song;

		var characters:Dynamic = read(path)?.playData?.characters;
		if (characters != null)
		{
			if (song.playerVocals == null)
				song.playerVocals = vocalsName(characters.playerVocals, null);
			if (song.opponentVocals == null)
				song.opponentVocals = vocalsName(characters.opponentVocals, null);
		}
		return song;
	}

	static function read(path:String):Dynamic
	{
		try
		{
			return Json.parse(NativeFileSystem.getContent(path));
		}
		catch (e:haxe.Exception)
		{
			trace('Invalid V-Slice file "$path": ${e.message}');
			return null;
		}
	}

	static function allFiles(song:String):Array<VSliceFiles>
	{
		var base:VSliceFiles = find(song);
		if (base == null)
			return [];

		var list:Array<VSliceFiles> = [base];
		var metadata:Dynamic = read(base.metadata);
		var names:Array<String> = metadata?.playData?.songVariations;
		if (names != null)
			for (name in names)
			{
				var files:VSliceFiles = find(song, name);
				if (files != null)
					list.push(files);
			}
		return list;
	}

	public static function difficulties(song:String):Array<String>
	{
		var list:Array<String> = [];
		for (files in allFiles(song))
		{
			var metadata:Dynamic = read(files.metadata);
			var names:Array<String> = metadata?.playData?.difficulties;
			if (names == null)
				continue;
			for (name in names)
				if (!list.contains(name.toLowerCase()))
					list.push(name.toLowerCase());
		}
		return list;
	}

	static function difficultyName(input:String, folder:String):String
	{
		if (input == folder)
			return Paths.formatToSongPath(Difficulty.getDefault());
		if (input.startsWith('$folder-'))
			return input.substr(folder.length + 1);
		return null;
	}

	static function match(song:String, difficulty:String):{files:VSliceFiles, metadata:Dynamic, name:String}
	{
		for (files in allFiles(song))
		{
			var metadata:Dynamic = read(files.metadata);
			var names:Array<String> = metadata?.playData?.difficulties;
			if (names == null)
				continue;
			for (name in names)
				if (Paths.formatToSongPath(name) == difficulty)
					return {files: files, metadata: metadata, name: name};
		}
		return null;
	}

	public static function exists(input:String, folder:String):Bool
	{
		var difficulty:String = difficultyName(input, folder);
		return difficulty != null && match(folder, difficulty) != null;
	}

	public static function load(input:String, folder:String):SwagSong
	{
		var difficulty:String = difficultyName(input, folder);
		if (difficulty == null)
			return null;

		var found = match(folder, difficulty);
		if (found == null)
			return null;

		var chart:Dynamic = read(found.files.chart);
		if (chart == null || chart.notes == null)
			return null;

		var metadata:Dynamic = found.metadata;
		var timeChanges:Array<Dynamic> = metadata.timeChanges;
		if (timeChanges == null || timeChanges.length < 1)
			throw 'V-Slice metadata without timeChanges: ${found.files.metadata}';

		if (metadata.playData.characters == null)
			metadata.playData.characters = {player: 'bf', girlfriend: 'gf', opponent: 'dad'};
		if (chart.events == null)
			chart.events = [];
		if (chart.scrollSpeed == null)
			chart.scrollSpeed = {};
		if (!Reflect.hasField(chart.scrollSpeed, found.name) && !Reflect.hasField(chart.scrollSpeed, 'default'))
			Reflect.setField(chart.scrollSpeed, 'default', 1);

		var pack = VSlice.convertToPsych(chart, metadata);
		var result:SwagSong = pack.difficulties.get(found.name);
		if (result == null)
			return null;

		if (pack.events != null)
			result.events = pack.events.events;
		if (result.song == null || Paths.formatToSongPath(result.song) != folder)
			result.song = folder;
		var characters:Dynamic = metadata.playData.characters;
		result.playerVocals = vocalsName(characters.playerVocals, characters.player);
		result.opponentVocals = vocalsName(characters.opponentVocals, characters.opponent);
		return result;
	}

	static function vocalsName(list:Array<String>, character:String):String
	{
		return list != null && list.length > 0 ? list[0] : character;
	}

	public static function bpm(song:String):Float
	{
		var path:String = metadataPath(song);
		if (path == null)
			return 0;

		var metadata:Dynamic = read(path);
		var changes:Array<Dynamic> = metadata?.timeChanges;
		return changes != null && changes.length > 0 ? changes[0].bpm : 0;
	}

	public static function freeplayMeta(song:String):FreeplayMetaJSON
	{
		var id:String = Paths.formatToSongPath(song);
		var path:String = metadataPath(id);
		if (path == null && id.endsWith('-erect'))
			path = metadataPath(id.substr(0, id.length - '-erect'.length));
		if (path == null)
			return null;

		var metadata:Dynamic = read(path);
		if (metadata == null)
			return null;

		var meta:FreeplayMetaJSON = new FreeplayMetaJSON();
		if (metadata.artist != null)
			meta.artist = metadata.artist;
		if (metadata.charter != null)
			meta.charter = metadata.charter;
		meta.allowErectVariants = id.endsWith('-erect') || find(id, 'erect') != null
			|| NativeFileSystem.exists(Paths.getPath('data/$id-erect'));

		var playData:Dynamic = metadata.playData;
		if (playData == null)
			return meta;
		if (playData.album != null)
			meta.albumId = playData.album;
		meta.songRating = rating(playData.ratings);

		var start:Null<Float> = playData.previewStart;
		var end:Null<Float> = playData.previewEnd;
		if (start != null && end != null && end > start)
		{
			var length:Float = songLength(id);
			if (start < length)
			{
				meta.freeplayPrevStart = start / 1000;
				meta.freeplayPrevEnd = Math.min(end, length) / 1000;
				meta.freeplaySongLength = length / 1000;
			}
		}
		return meta;
	}

	static function rating(ratings:Dynamic):Int
	{
		if (ratings == null)
			return -1;

		var keys:Array<String> = ['hard', 'erect'].concat(Reflect.fields(ratings));
		for (key in keys)
			if (Reflect.hasField(ratings, key))
				return Std.int(Reflect.field(ratings, key));
		return -1;
	}

	static function songLength(id:String):Float
	{
		var files:VSliceFiles = find(id);
		if (files != null)
			return vsliceLength(files.chart);

		for (name in ['$id-hard', id, '$id-easy'])
		{
			var path:String = Paths.json('$id/$name');
			if (NativeFileSystem.exists(path))
				return psychLength(path);
		}
		return 0;
	}

	static function psychLength(path:String):Float
	{
		var chart:Dynamic = read(path);
		if (chart?.song?.notes != null)
			chart = chart.song;

		var last:Float = 0;
		var sections:Array<Dynamic> = chart?.notes;
		if (sections != null)
			for (section in sections)
			{
				var notes:Array<Array<Dynamic>> = section.sectionNotes;
				if (notes != null)
					for (note in notes)
					{
						var time:Float = note[0];
						var hold:Null<Float> = note[2];
						if (hold != null)
							time += hold;
						if (time > last)
							last = time;
					}
			}
		return last > 0 ? last + 2000 : 0;
	}

	static function vsliceLength(path:String):Float
	{
		var chart:Dynamic = read(path);
		var last:Float = 0;
		if (chart != null && chart.notes != null)
			for (difficulty in Reflect.fields(chart.notes))
			{
				var notes:Array<Dynamic> = Reflect.field(chart.notes, difficulty);
				for (note in notes)
				{
					var time:Float = note.t;
					var hold:Null<Float> = note.l;
					if (hold != null)
						time += hold;
					if (time > last)
						last = time;
				}
			}
		return last > 0 ? last + 2000 : 0;
	}
}
