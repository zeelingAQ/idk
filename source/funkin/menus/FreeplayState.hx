package funkin.menus;

import funkin.backend.assets.AssetSource;
import funkin.backend.chart.Chart;
import funkin.backend.chart.ChartData.ChartMetaData;
import funkin.backend.scripting.ModState;
import funkin.backend.utils.NativeAPI.ConsoleColor;

/**
 * 原版选歌界面已移除（该模组使用的是 HQFreeplay）。
 * 这个类现在只做一件事：立刻把流程交给 HQFreeplay。
 * FreeplaySonglist（选歌数据）仍然保留，HQFreeplay / HQCredits 都在用它。
 */
class FreeplayState extends MusicBeatState
{
	public function new() {
		super();
	}

	override function create() {
		super.create();
		FlxG.switchState(new ModState("HQFreeplay"));
	}
}

class FreeplaySonglist {
	public var songs:Array<ChartMetaData> = [];

	public function new() {}

	public function getSongsFromSource(source:funkin.backend.assets.AssetSource, useTxt:Bool = true) {
		var songsFound:Array<String> = null;
		if (useTxt) {
			var oldPath = Paths.txt('freeplaySonglist');
			var newPath = Paths.txt('config/freeplaySonglist');
			if (Paths.assetsTree.existsSpecific(newPath, "TEXT", source)) songsFound = CoolUtil.coolTextFile(newPath);
			else if (Paths.assetsTree.existsSpecific(oldPath, "TEXT", source)) {
				Logs.warn("data/freeplaySonglist.txt is deprecated and will be removed in the future. Please move the file to data/config/", DARKYELLOW, "FreeplaySonglist");
				songsFound = CoolUtil.coolTextFile(oldPath);
			}
		}
		if (songsFound == null) songsFound = Paths.getFolderDirectories("songs", false, source);
		if (songsFound.length > 0) {
			for (s in songsFound) songs.push(Chart.loadChartMeta(s, source == AssetSource.MODS));
			return false;
		}
		return true;
	}

	public static function get(useTxt:Bool = true) {
		var songList = new FreeplaySonglist();

		switch(Flags.SONGS_LIST_MOD_MODE) {
			case 'prepend':
				songList.getSongsFromSource(AssetSource.MODS, useTxt);
				songList.getSongsFromSource(AssetSource.SOURCE, useTxt);
			case 'append':
				songList.getSongsFromSource(AssetSource.SOURCE, useTxt);
				songList.getSongsFromSource(AssetSource.MODS, useTxt);
			default /*case 'override'*/:
				if (songList.getSongsFromSource(AssetSource.MODS, useTxt))
					songList.getSongsFromSource(AssetSource.SOURCE, useTxt);
		}

		return songList;
	}
}
